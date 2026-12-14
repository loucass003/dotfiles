{ config, pkgs, ... }:

let
  host = "192.168.1.2";
  user = "media";
  share = "media";
  mountPoint = "/mnt/nas";
  cacheDir = "/var/cache/smb-cache";
  vpnConnection = "NAS";
  passwordFile = config.sops.secrets."smb/password".path;
in
{
  sops.secrets."smb/password" = {
    sopsFile = ../secrets/smb.yaml;
    owner = "llelievr";
  };

  programs.fuse.userAllowOther = true;

  systemd.tmpfiles.rules = [
    "d ${mountPoint} 0755 llelievr users -"
    "d ${cacheDir} 0700 llelievr users -"
  ];

  systemd.services.smb-cache = {
    description = "Write-back cached SMB mount of ${share}";
    path = [
      pkgs.rclone
      "/run/wrappers"
    ];
    serviceConfig = {
      Type = "notify";
      User = "llelievr";
      Group = "users";
      RuntimeDirectory = "smb-cache";
      RuntimeDirectoryMode = "0700";
      Restart = "on-failure";
      RestartSec = 10;
      TimeoutStopSec = 60;
      ExecStop = "/run/wrappers/bin/fusermount3 -uz ${mountPoint}";
    };
    script = ''
      conf=$RUNTIME_DIRECTORY/rclone.conf
      umask 077
      cat > $conf <<EOF
      [nas]
      type = smb
      host = ${host}
      user = ${user}
      pass = $(rclone obscure - < ${passwordFile})
      EOF
      exec rclone mount nas:${share} ${mountPoint} \
        --config $conf \
        --allow-other \
        --cache-dir ${cacheDir} \
        --vfs-cache-mode full \
        --vfs-cache-max-size 200G \
        --vfs-cache-max-age 720h \
        --vfs-cache-min-free-space 20G \
        --vfs-write-back 1m \
        --vfs-read-ahead 256M \
        --dir-cache-time 1h
    '';
  };

  networking.networkmanager.dispatcherScripts = [
    {
      type = "basic";
      source = pkgs.writeShellScript "smb-cache-vpn" ''
        [ "$CONNECTION_ID" = "${vpnConnection}" ] || exit 0
        case "$2" in
          up) systemctl start --no-block smb-cache.service ;;
          down) systemctl stop --no-block smb-cache.service ;;
        esac
      '';
    }
  ];
}
