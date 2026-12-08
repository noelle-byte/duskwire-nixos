# Keep a verified initial AppImage and desktop integration in the Nix
# store, but let the user-local launcher follow Epic's mandatory updates.
{ lib, appimageTools, appimage-run, fetchurl, writeShellApplication, symlinkJoin, coreutils, curl, util-linux }:
let
  pname = "epic-games-launcher";
  version = "0.131.0+g4f9ec1e";
  url = "https://content-download-egs.distro.on.epicgames.com/Builds/EGLv2/0.131.0%2Bg4f9ec1e/Linux/EpicGamesLauncher-x86_64.AppImage";
  src = fetchurl {
    inherit url;
    hash = "sha256-+5pDoUDrcXd1MKoAfrYYCLF8iLGzSFmlhq8L4T80YWY=";
  };
  contents = appimageTools.extract { inherit pname version src; };
  # Match the previous wrapper's FHS dependencies.
  runner = appimage-run.override {
    extraPkgs = pkgs: [ pkgs.python3 pkgs.gnutls ];
  };
  launcher = writeShellApplication {
    name = pname;
    runtimeInputs = [ coreutils curl util-linux ];
    text = ''
      export EPIC_SEED=${lib.escapeShellArg (toString src)}
      export EPIC_SEED_URL=${lib.escapeShellArg url}
      export EPIC_APPIMAGE_RUN=${lib.escapeShellArg ("${runner}/bin/appimage-run")}
    '' + builtins.readFile ./epic-games-launcher.sh;
  };
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [ launcher ];
  postBuild = ''
    install -Dm644 ${contents}/epic-games-launcher.desktop "$out/share/applications/epic-games-launcher.desktop"
    substituteInPlace "$out/share/applications/epic-games-launcher.desktop" \
      --replace-fail 'Exec=EpicGamesLauncher' 'Exec=epic-games-launcher'
    cp -r ${contents}/usr/share/icons "$out/share/"
  '';
  meta = {
    description = "Epic Games Launcher for Linux (user-local updates)";
    homepage = "https://launcher.epicgames.com/";
    license = lib.licenses.unfree;
    mainProgram = pname;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}
