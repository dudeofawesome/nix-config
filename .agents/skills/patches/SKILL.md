---
name: 'patches'
description: 'Guidance for creating patches and overrides'
---

Patches and overrides should look to include an expiry condition when they are intended to be temporary (like a bug fix that hasn't been upstreamed)

<!-- TODO: talk about looking for upstream work to lean on (unmerged PRs) -->

- link to upstream PR
- ensure renovate will keep patch up-to-date
- nix should warn when the patch should be expired

<!-- TODO: replace this link with a copy of the doc in references/ -->

https://jezenthomas.com/2026/07/nix-overrides-that-expire-themselves/
