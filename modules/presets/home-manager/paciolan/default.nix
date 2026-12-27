{
  inputs,
  lib,
  pkgs,
  pkgs-unstable,
  osConfig,
  ...
}:
let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  inherit (osConfig.host.roles) dev graphical;
  inherit (pkgs.stdenv.targetPlatform) isDarwin;
in
{
  imports = [ ./llms ];

  home.packages =
    lib.pipe
      (with pkgs; [
        # Utilities
        (lib.optional isDarwin wdav-open-files)
        (lib.optionals graphical [
          agents.claude-desktop
        ])
        (lib.optionals dev [
          pkgs-unstable.acli
          # ansible
          awscli2
          gitlab-runner
          k6
          terraform

          (lib.optionals graphical [
            postman
          ])
        ])
      ])
      [
        lib.flatten
        (lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform))
      ];

  programs = {
    glab = lib.mkIf dev {
      enable = true;
      settings = {
        host = "gitlabdev.paciolan.info";
        # Updates come from Nix.
        check_update = false;
        hosts."gitlabdev.paciolan.info" = {
          api_host = "gitlabdev.paciolan.info";
          api_protocol = "https";
          git_protocol = "ssh";
          container_registry_domains = lib.concatStringsSep "," [
            "gitlabdev.paciolan.info"
            "gitlabdev.paciolan.info:443"
            "registry.gitlabdev.paciolan.info"
          ];
        };
      };
    };
    slack = {
      enable = lib.mkDefault graphical;
      package = pkgs-unstable.slack;
    };
    zoom-us = {
      enable = lib.mkDefault graphical;
      package = pkgs-unstable.zoom-us;
    };
    tableplus.enable = lib.mkDefault (dev && graphical);
  };

  home.file.maven_settings = {
    enable = dev;
    target = ".m2/settings.xml";
    text = /* html */ ''
      <settings>
          <mirrors>
              <mirror>
                  <!--This sends everything else to /public -->
                  <id>nexus</id>
                  <mirrorOf>*,!confluent</mirrorOf>
                  <url>http://nexus.paciolan.info:8081/nexus/content/groups/public</url>
              </mirror>
          </mirrors>
          <servers>
              <server>
                  <id>releases</id>
                  <username>admin</username>
                  <password>admin123</password>
              </server>
              <server>
                  <id>snapshots</id>
                  <username>admin</username>
                  <password>admin123</password>
              </server>
          </servers>
          <pluginGroups>
              <pluginGroup>org.sonarsource.scanner.maven</pluginGroup>
          </pluginGroups>
          <profiles>
              <profile>
                  <id>nexus</id>
                  <!--Enable snapshots for the built in central repo to direct -->
                  <!--all requests to nexus via the mirror -->
                  <repositories>
                      <repository>
                          <id>central</id>
                          <url>http://central</url>
                          <releases>
                              <enabled>true</enabled>
                          </releases>
                          <snapshots>
                              <enabled>true</enabled>
                          </snapshots>
                      </repository>
                      <repository>
                          <id>spring-milestone</id>
                          <name>Spring Maven MILESTONE Repository</name>
                          <url>http://repo.spring.io/libs-milestone</url>
                      </repository>
                      <repository>
                          <id>repository.springframework.maven.release</id>
                          <name>Spring Framework Maven Release Repository</name>
                          <url>http://maven.springframework.org/milestone/</url>
                      </repository>
                  </repositories>
                  <pluginRepositories>
                      <pluginRepository>
                          <id>central</id>
                          <url>http://central</url>
                          <releases>
                              <enabled>true</enabled>
                          </releases>
                          <snapshots>
                              <enabled>true</enabled>
                              <updatePolicy>always</updatePolicy>
                          </snapshots>
                      </pluginRepository>
                      <pluginRepository>
                          <id>spring-milestones</id>
                          <url>http://repo.spring.io/milestone</url>
                      </pluginRepository>
                  </pluginRepositories>
              </profile>
              <profile>
                  <id>sonar</id>
                  <activation>
                      <activeByDefault>true</activeByDefault>
                  </activation>
                  <properties>
                      <!-- Optional URL to server. Default value is http://localhost:9000 -->
                      <sonar.host.url>
                          http://sonarqube.paciolan.info:9000
                      </sonar.host.url>
                  </properties>
              </profile>
          </profiles>
          <activeProfiles>
              <!--make the profile active all the time -->
              <activeProfile>nexus</activeProfile>
          </activeProfiles>
      </settings>
    '';
  };
}
