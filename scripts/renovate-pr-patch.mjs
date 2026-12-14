import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

// Build the same filtered fetchpatch as the consuming package, with native tools.
function buildPatch(file) {
  return spawnSync(
    'nix',
    [
      'build',
      '--no-link',
      '--impure',
      '--expr',
      `
      let pkgs = (builtins.getFlake (toString ./.)).inputs.nixpkgs-linux-stable.legacyPackages.\${builtins.currentSystem};
      in pkgs.callPackage (builtins.toPath (builtins.getEnv "PATCH_FILE")) {}
    `,
    ],
    { encoding: 'utf8', env: { ...process.env, PATCH_FILE: file } },
  );
}

export async function updatePatch({ depName, packageFile, newDigest }) {
  const pr = /^([\w.-]+\/[\w.-]+)\/pull\/(\d+)$/.exec(depName);
  const moduleFile = /^modules\/(?:[\w-]+\/)*[\w.-]+\.nix$/.test(packageFile);
  if (
    !pr ||
    !(moduleFile || /^overlays\/patches\/[\w-]+\.nix$/.test(packageFile)) ||
    !/^[a-f0-9]{40}$/.test(newDigest)
  ) {
    throw new Error('Invalid PR patch update');
  }
  const original = readFileSync(packageFile, 'utf8');
  const marker = `# renovate: github-pr-patch=${depName}\n`;
  const start = original.indexOf(marker);
  if (start < 0 || original.indexOf(marker, start + 1) !== -1) {
    throw new Error('Expected one matching PR patch annotation');
  }
  const end = original.indexOf('# renovate: end-pr-patch', start);
  const inline = end !== -1;
  const section = inline ? original.slice(start, end) : original;
  if (
    (moduleFile && !inline) ||
    (inline &&
      section.indexOf('# renovate: github-pr-patch=', marker.length) !== -1) ||
    !section.includes(`head = "${newDigest}";`)
  ) {
    throw new Error('Patch does not match the requested PR and head');
  }
  const response = await fetch(
    `https://api.github.com/repos/${pr[1]}/pulls/${pr[2]}`,
  );
  if (!response.ok)
    throw new Error(`GitHub PR lookup failed: ${response.status}`);
  const { base, head } = await response.json();
  if (head.sha !== newDigest || !/^[a-f0-9]{40}$/.test(base.sha)) {
    throw new Error(
      'PR changed during the update; retry with the current head',
    );
  }
  const baseField = /^(\s*base = )"[a-f0-9]{40}";$/m;
  const hashField = /^(\s*hash = )"sha256-[A-Za-z0-9+/]{43}=";$/m;
  if (!baseField.test(section) || !hashField.test(section)) {
    throw new Error('Expected a pinned patch base and SRI hash');
  }
  const updated = section.replace(baseField, `$1"${base.sha}";`);
  const dir = mkdtempSync(join(tmpdir(), 'renovate-pr-patch-'));
  const file = join(dir, 'patch.nix');
  // Inline patches may use the module's pkgs or the overlay's prev package set.
  const asFunction = (body) =>
    inline ? `{ pkgs }: let prev = pkgs; patch = let\n${body}\nin patch` : body;
  try {
    // Supply a known incorrect SRI hash to obtain the normalized output hash.
    writeFileSync(
      file,
      asFunction(updated.replace(hashField, `$1"sha256-${'A'.repeat(43)}=";`)),
    );
    const probe = buildPatch(file);
    const digest = probe.stderr?.match(
      /^\s*got:\s+(sha256-[A-Za-z0-9+/]{43}=)\s*$/m,
    )?.[1];
    if (
      !digest ||
      !probe.stderr.includes('hash mismatch in fixed-output derivation')
    ) {
      throw new Error(
        probe.error?.message ??
          probe.stderr ??
          'Expected a fetchpatch hash mismatch',
      );
    }
    const result = updated.replace(hashField, `$1"${digest}";`);
    writeFileSync(file, asFunction(result));
    const check = buildPatch(file);
    if (check.status !== 0)
      throw new Error(check.error?.message ?? check.stderr);
    writeFileSync(
      packageFile,
      inline ? original.slice(0, start) + result + original.slice(end) : result,
    );
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}
