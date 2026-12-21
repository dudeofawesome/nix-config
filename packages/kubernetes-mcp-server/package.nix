{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  ...
}:

buildGo127Module (finalAttrs: {
  pname = "kubernetes-mcp-server";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "containers";
    repo = "kubernetes-mcp-server";
    rev = "v${finalAttrs.version}";
    hash = "sha256-e2foz4Gx2kQIvK3hnn0Fn9kOZBwpHnm6kUR6ycGhOiM=";
  };

  subPackages = [ "cmd/kubernetes-mcp-server" ];

  vendorHash = "sha256-Ati8jQsSGcyeLQYItrO8tgAcv7HZoKVglJ/m8vSRK/8=";

  meta = with lib; {
    description = "Model Context Protocol (MCP) server for Kubernetes and OpenShift";
    homepage = "https://github.com/containers/kubernetes-mcp-server";
    license = licenses.asl20;
    mainProgram = "kubernetes-mcp-server";
  };
})
