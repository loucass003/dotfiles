{
  config,
  inputs,
  pkgs,
  lib,
  ...
}:

{

  home.packages = with pkgs; [
    baobab
    loupe
    file-roller
    gedit
    gnome-tweaks
    gtk3
    gtk4
    xdg-user-dirs
    hicolor-icon-theme
    gjs
    glib
    albert

    gnomeExtensions.pip-on-top
    gnomeExtensions.auto-power-profile
    gnomeExtensions.appindicator
  ];

systemd.user.services.albert = {
    Unit = {
      Description = "Albert application launcher";
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.albert}/bin/albert";
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  xdg = {
    enable = true;
    mimeApps = {
      enable = true;
      defaultApplications = {
        "application/json" = [ "gedit.desktop" ];
        "text/plain" = [ "gedit.desktop" ];
        "application/zip" = "org.gnome.FileRoller.desktop";
        "application/rar" = "org.gnome.FileRoller.desktop";
        "application/7z" = "org.gnome.FileRoller.desktop";
        "application/*tar" = "org.gnome.FileRoller.desktop";
        "text/html" = "vivaldi-stable.desktop";
        "x-scheme-handler/http" = "vivaldi-stable.desktop";
        "x-scheme-handler/https" = "vivaldi-stable.desktop";
        "x-scheme-handler/ftp" = "vivaldi-stable.desktop";
        "x-scheme-handler/chrome" = "vivaldi-stable.desktop";
        "x-scheme-handler/about" = "vivaldi-stable.desktop";
        "x-scheme-handler/unknown" = "vivaldi-stable.desktop";
        "application/x-extension-htm" = "vivaldi-stable.desktop";
        "application/x-extension-html" = "vivaldi-stable.desktop";
        "application/x-extension-shtml" = "vivaldi-stable.desktop";
        "application/xhtml+xml" = "vivaldi-stable.desktop";
        "application/x-extension-xhtml" = "vivaldi-stable.desktop";
        "application/x-extension-xht" = "vivaldi-stable.desktop";
      };
    };
    portal = {
      enable = true;
      xdgOpenUsePortal = true;
      config.common.default = "*";
      extraPortals = [
        pkgs.xdg-desktop-portal
        pkgs.xdg-desktop-portal-gnome
        pkgs.xdg-desktop-portal-gtk
      ];
    };
    userDirs = {
      createDirectories = true;
    };
  };

  dconf = {
    enable = true;
    settings = {
      "org/gnome/shell/keybindings" = {
        show-screenshot-ui = [ "Print" ];
      };
      "org/gnome/desktop/wm/keybindings" = {
        switch-input-source = [];
        switch-input-source-backward = [];
        toggle-maximized = [ "<Super>f" ];
        close = [ "<Super><Shift>q" ];
      };
      "org/gnome/settings-daemon/plugins/media-keys" = {
        custom-keybindings = [
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1/"
        ];
      };
      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
        name = "Albert Launcher";
        command = "albert show";
        binding = "<Super>space";
      };
      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1" = {
        name = "Albert Clipboard";
        command = "albert show 'clipboard '";
        binding = "<Super>c";
      };
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        font-name = "Noto Sans 11";
        document-font-name = "Noto Sans 11";
        monospace-font-name = "FiraCode Nerd Font 11";
      };
      "org/gnome/desktop/peripherals/keyboard" = {
        numlock-state = "on";
      };
      "org/gnome/desktop/wm/preferences" = {
        mouse-button-modifier = "<Super>";
        resize-with-right-button = true;
      };
      "org/gnome/shell" = {
        favorite-apps = [
          "vivaldi-stable.desktop"
          "code.desktop"
          "org.gnome.Console.desktop"
          "spotify.desktop"
          "discord.desktop"
          "org.gnome.Nautilus.desktop"
        ];
        disable-user-extensions = false;
        enabled-extensions = with pkgs.gnomeExtensions; [
          pip-on-top.extensionUuid
          auto-power-profile.extensionUuid
          appindicator.extensionUuid
        ];
      };
      "org/gnome/mutter" = {
        experimental-features = [
          "scale-monitor-framebuffer" # Enables fractional scaling (125% 150% 175%)
          "variable-refresh-rate" # Enables Variable Refresh Rate (VRR) on compatible displays
          # "xwayland-native-scaling" # Scales Xwayland applications to look crisp on HiDPI screens
        ];
      };
      "org/gnome/mutter/wayland" = {
        # Auto (0) derives this from the highest monitor scale, so it silently
        # flips between 1 and 2 as displays come and go, and every X11 app's
        # scale moves with it. Pin it: jetbrains uiScale=2 depends on this.
        # Must be a float -- the schema types this key as a double.
        xwayland-scaling-factor = 2.0;
      };
    };
  };

  gtk = {
    enable = true;
  };

  # Not gtk.gtk3.bookmarks: that makes the file a read-only store symlink and Nautilus couldn't edit it.
  home.activation.nasBookmark = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    bookmarks=$HOME/.config/gtk-3.0/bookmarks
    line="file:///mnt/nas Nas - Media"
    mkdir -p "$(dirname "$bookmarks")"
    grep -qxF "$line" "$bookmarks" 2>/dev/null || echo "$line" >> "$bookmarks"
  '';

  qt = {
    enable = true;
    platformTheme.name = "adwaita";
    style = {
      name = "adwaita-dark";
      package = pkgs.adwaita-qt;
    };
  };

}
