{
  description = "Unity CLI (`unity`): install and manage Unity Editors from the terminal";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true; # unity-cli and unityhub are unfree
      };
      inherit (pkgs) lib;

      # Upstream binary from Unity's apt repo (hub.unity3d.com/linux/repos/deb, suite "stable").
      unwrapped = pkgs.stdenv.mkDerivation (finalAttrs: {
        pname = "unity-cli-unwrapped";
        version = "1.0.1";

        src = pkgs.fetchurl {
          url = "https://hub.unity3d.com/linux/repos/deb/pool/main/u/unity-cli/unity-cli_amd64/unity-cli_${finalAttrs.version}_amd64.deb";
          hash = "sha256-KdwhzufkvoJ1uXW8bgbeHpMAaQiL9VqYxDapmYHluRw=";
        };

        nativeBuildInputs = [ pkgs.dpkg ];
        dontConfigure = true;
        dontBuild = true;
        dontStrip = true;

        # The .deb also ships a hardened system-uid auth broker (systemd socket + polkit).
        # Without it the CLI uses its per-user broker tier, so only the binary and man page are kept.
        installPhase = ''
          runHook preInstall
          install -Dm755 usr/bin/unity $out/libexec/unity-cli/unity
          install -Dm644 usr/share/man/man1/unity.1.gz $out/share/man/man1/unity.1.gz
          runHook postInstall
        '';

        meta = {
          description = "Unity CLI binary (unwrapped)";
          homepage = "https://docs.unity.com/en-us/unity-cli/unity-cli";
          license = lib.licenses.unfree;
          platforms = [ system ];
          sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
        };
      });

      # Run the CLI inside Unity Hub's FHS environment: the binary expects /lib64/ld-linux, and
      # every Editor it installs or opens needs the same libraries the Hub env provides.
      #
      # privateTmp: the CLI refuses a temp dir that another account could change, and in
      # bubblewrap's user namespace the host's root-owned /tmp shows up as owned by `nobody`.
      # A private tmpfs /tmp is owned by the user (X11, XAUTHORITY and D-Bus sockets are still
      # bound in by buildFHSEnv).
      fhsEnv =
        (pkgs.unityhub.override {
          extraPkgs = p: [
            p.gnupg
            p.cacert
          ];
        }).fhsEnv.override
          { privateTmp = true; };

      unity-cli = pkgs.symlinkJoin {
        name = "unity-cli-${unwrapped.version}";
        paths = [ unwrapped ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          makeWrapper ${fhsEnv}/bin/unityhub-fhs-env $out/bin/unity \
            --add-flags ${unwrapped}/libexec/unity-cli/unity \
            --set UNITY_NO_UPDATE_CHECK 1
        '';
        # `unity self-update` cannot replace a store path; update the version and hash here instead.
        meta = unwrapped.meta // {
          description = "Unity CLI (`unity`) running in Unity Hub's FHS environment";
          mainProgram = "unity";
        };
      };
    in
    {
      packages.${system} = {
        inherit unity-cli unwrapped;
        default = unity-cli;
      };
    };
}
