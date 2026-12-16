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
          # https://github.com/kubernetes/kubernetes/pull/141858: skip unsupported DRA health streams.
          draHealthPatch =
            let
              # renovate: github-pr-patch=kubernetes/kubernetes/pull/141858
              head = "4c7c2a5a52b35bfbb3fed772c9002855df99d5eb";
              base = "bf628307442eb90f0c503e6c8f9525bce1f14aa6";
            in
            prev.fetchpatch {
              url = "https://github.com/kubernetes/kubernetes/compare/${base}...${head}.diff";
              excludes = [ "*_test.go" ];
              hash = "sha256-2WPQ/OxBWX6FZjyMTyehJ4On+/qJruuPZB9CIj0uLI0=";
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

          kubernetes=vendor/k8s.io/kubernetes
          dra="$kubernetes/pkg/kubelet/cm/dra"
          if grep -Fq 'func pickHealthService(' "$dra/plugin/dra_plugin_manager.go"; then
            echo "warning: bundled kubelet already negotiates DRA health support; remove the K3s patch for PR #141858" >&2
          else
            chmod u+w "$dra" "$dra/plugin" "$dra/manager.go" "$dra/plugin/"{dra_plugin,dra_plugin_manager}.go
            patch -d "$kubernetes" -p1 < ${draHealthPatch}
          fi
        '';
    };
  };
}
