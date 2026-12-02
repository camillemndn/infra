{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.forgejo;
  domain = "git.mndn.fr";
  port = 3300;
  runner = config.networking.hostName;
  runnerSecretFile = "${cfg.stateDir}/runner-secret";
  # First 16 of the runner secret's 40 hex digits: Forgejo takes their ASCII bytes as the runner's UUID.
  runnerId = "8a2e39122c2f37b2";

  runnerUuid =
    let
      hex = lib.concatMapStrings (c: lib.toLower (lib.toHexString (lib.strings.charToInt c))) (
        lib.stringToCharacters runnerId
      );
    in
    lib.concatStringsSep "-" (builtins.match "(.{8})(.{4})(.{4})(.{4})(.{12})" hex);
in

{
  # Admin CLI against the live instance, e.g. `forgejo admin user list`.
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "forgejo" ''
      cd ${cfg.stateDir}
      exec /run/wrappers/bin/sudo -u ${cfg.user} ${lib.getExe cfg.package} --work-path ${cfg.stateDir} "$@"
    '')
  ];

  services = {
    forgejo = {
      enable = true;
      database.type = "postgres";
      lfs.enable = true;

      settings = {
        server = {
          DOMAIN = domain;
          ROOT_URL = "https://${domain}/";
          HTTP_ADDR = "127.0.0.1";
          HTTP_PORT = port;
        };

        actions.ENABLED = true;
        service.DISABLE_REGISTRATION = true;
        session.COOKIE_SECURE = true;
      };
    };

    forgejo-runner.instances.${runner} = {
      enable = true;

      settings = {
        server.connections.default = {
          url = cfg.settings.server.ROOT_URL;
          uuid = runnerUuid;
        };

        runner = {
          # Jobs run on zeppelin itself, building through its nix-daemon.
          labels = [ "native:host" ];
          # Serialize CI jobs to avoid exhausting memory with concurrent evaluations.
          capacity = 1;
        };
      };

      secrets.server.connections.default.token_url = runnerSecretFile;

      hostPackages = with pkgs; [
        attic-client
        bash
        coreutils
        curl
        gawk
        gitMinimal
        gnused
        jq
        nix
        nix-eval-jobs
        nix-fast-build
        nodejs
        # ssh-keygen signs the update bot's commits.
        openssh
        wget
      ];
    };

    nginx.virtualHosts.${domain} = {
      inherit port;

      extraConfig = ''
        client_max_body_size 512M;
      '';
    };
  };

  systemd.services = {
    # Forgejo registers the runner from a secret made here, so none has to be kept.
    forgejo-runner-register = {
      description = "Forgejo Actions runner registration";
      after = [ "forgejo.service" ];
      requires = [ "forgejo.service" ];

      environment = {
        inherit (config.systemd.services.forgejo.environment)
          FORGEJO_CUSTOM
          FORGEJO_WORK_DIR
          HOME
          USER
          ;
      };

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = cfg.user;
        Group = cfg.group;
        UMask = "0077";
        # The server may still be starting when the runner is registered.
        Restart = "on-failure";
        RestartSec = 5;
      };

      # The runner's 40-hex-digit secret: runnerId, then 24 random digits. Registering is idempotent.
      script = ''
        if [ ! -s ${runnerSecretFile} ]; then
          secret=$(${lib.getExe cfg.package} forgejo-cli actions generate-secret)
          printf %s "${runnerId}''${secret:16}" > ${runnerSecretFile}
        fi
        ${lib.getExe cfg.package} forgejo-cli actions register --name ${runner} --secret-file ${runnerSecretFile}
      '';
    };

    "forgejo-runner-${runner}" = {
      after = [ "forgejo-runner-register.service" ];
      requires = [ "forgejo-runner-register.service" ];
    };
  };
}
