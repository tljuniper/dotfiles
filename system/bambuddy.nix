{ pkgs, config, lib, ... }:

let
  dataDir = "/var/lib/bambuddy";
  webPort = 8010; # The default port 8000 is already in use on rust
in
{
  # Manual configuration required in the web UI after the first start:
  # - Enable authentication
  # - Add the printer by IP, serial number and access code (the printer needs LAN
  #   Only Mode and Developer Mode)
  # - Create a virtual printer to send prints from the slicer to the queue
  users.users.bambuddy = {
    isSystemUser = true;
    group = "bambuddy";
    home = dataDir;
  };
  users.groups.bambuddy = { };

  systemd = {
    services.bambuddy = {
      description = "Bambuddy print management for Bambu Lab printers";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      path = [ pkgs.iproute2 ]; # Used to list network interfaces
      environment = {
        DATA_DIR = dataDir;
        LOG_DIR = "/var/log/bambuddy";
        HOME = dataDir;
        PORT = toString webPort;
        TZ = config.time.timeZone;
      };
      serviceConfig = {
        # Flags taken from the upstream service file:
        # - uvloop can truncate uploads to the virtual printer
        # - Without the timeout, open camera streams block the shutdown
        ExecStart = lib.concatStringsSep " " [
          (lib.getExe pkgs.bambuddy)
          "--host 0.0.0.0"
          "--port ${toString webPort}"
          "--loop asyncio"
          "--timeout-graceful-shutdown 5"
        ];
        User = "bambuddy";
        Group = "bambuddy";
        StateDirectory = "bambuddy";
        StateDirectoryMode = "0750";
        LogsDirectory = "bambuddy";
        Restart = "on-failure";
        RestartSec = 5;
        TimeoutStopSec = 30;

        # The virtual printer listens on port 990
        AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
        CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectHome = true;
        ProtectSystem = "strict";
      };
    };

    services.bambuddy-backup = {
      description = "Backup service for Bambuddy data";
      unitConfig.RequiresMountsFor = "/backup";
      script = ''
        set -euo pipefail

        readonly SOURCE_DIR="${dataDir}"
        readonly BACKUP_DIR="/backup/bambuddy"
        readonly DATETIME="$(date '+%Y-%m-%d_%H:%M:%S')"
        readonly BACKUP_PATH="''${BACKUP_DIR}/''${DATETIME}"
        readonly LATEST_LINK="''${BACKUP_DIR}/latest"

        mkdir -p "''${BACKUP_DIR}"

        # The live database can't be copied safely, it's backed up separately below
        ${pkgs.rsync}/bin/rsync --verbose --archive \
          --exclude "/bambuddy.db*" \
          "''${SOURCE_DIR}/" \
          --link-dest "''${LATEST_LINK}" \
          "''${BACKUP_PATH}"

        ${pkgs.sqlite}/bin/sqlite3 "''${SOURCE_DIR}/bambuddy.db" \
          ".timeout 30000" ".backup ''${BACKUP_PATH}/bambuddy.db"

        rm -rf "''${LATEST_LINK}"
        ln -s "''${BACKUP_PATH}" "''${LATEST_LINK}"
      '';
      serviceConfig.Type = "oneshot";
    };

    timers.bambuddy-backup-timer = {
      description = "Backup timer for Bambuddy data backup";
      partOf = [ "bambuddy-backup.service" ];
      wantedBy = [ "timers.target" ];
      # Nextcloud backup runs at 4:00, Home Assistant backup at 5:30
      timerConfig = {
        OnCalendar = "*-*-* 06:00:00";
        # Don't launch the service if it couldn't run the last time
        # Slows down the server too much if run during the day
        Persistent = false;
        Unit = "bambuddy-backup.service";
      };
    };
  };

  # The virtual printer's ports are fixed by the Bambu protocol. Left closed on
  # purpose: 2021/udp (auto-discovery) and 6000 (camera in the slicer).
  networking.firewall = {
    allowedTCPPorts = [
      webPort
      990 # Virtual printer: file upload (FTPS)
      3000 # Virtual printer: slicer handshake (plain)
      3002 # Virtual printer: slicer handshake (TLS)
      8883 # Virtual printer: status and commands (MQTT)
    ];
    allowedTCPPortRanges = [
      # Virtual printer: file upload data, 10 ports per virtual printer
      { from = 50000; to = 50009; }
    ];
  };
}
