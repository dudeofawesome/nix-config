final: prev: {
  k3s = prev.k3s.override {
    # Kubelet and cAdvisor are compiled into the embedded agent, before the CLI is built.
    overrideBundleAttrs = old: {
      preBuild =
        let
          # https://github.com/google/cadvisor/pull/3961 targets lib/fs; K3s vendors v0.56.2 at fs/.
          bcachefsPatch =
            let
              # renovate: github-pr-patch=google/cadvisor/pull/3961
              head = "77ffda12f57bac237d5d71920414bec1147843a5";
              base = "c57813afc32715351dff34ab76a6164bcb0e5c9d";
            in
            prev.fetchpatch {
              url = "https://github.com/google/cadvisor/compare/${base}...${head}.diff";
              includes = [ "lib/fs/vfs/plugin.go" ];
              hash = "sha256-zaJf/30RbLcGPdbByOqobzvR4RhH4YPg7bLWh24NZwQ=";
            }; # renovate: end-pr-patch
        in
        (old.preBuild or "")
        + ''
          cadvisor=vendor/github.com/google/cadvisor
          if [ -f "$cadvisor/lib/fs/vfs/plugin.go" ]; then
            cadvisor="$cadvisor/lib"
          fi
          if grep -Fq '"bcachefs"' "$cadvisor/fs/vfs/plugin.go"; then
            echo "warning: bundled cAdvisor already supports bcachefs; remove the K3s override for PR #3961" >&2
          else
            chmod u+w "$cadvisor/fs/vfs" "$cadvisor/fs/vfs/plugin.go"
            patch -d "$cadvisor" -p2 < ${bcachefsPatch}
          fi
        '';
    };
  };
}
