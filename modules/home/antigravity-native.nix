# Google Antigravity CLI (`agy`, Gemini CLI's successor) from upstream's prebuilt
# release tarballs, pinned declaratively like the other agents. nixpkgs'
# antigravity-cli trails upstream by weeks. To bump: scripts/bump-agents.sh antigravity,
# which reads
#   https://storage.googleapis.com/antigravity-public/antigravity-cli/latest
#   https://storage.googleapis.com/antigravity-public/antigravity-cli/<version>-<build>/manifest.json
# (plain hex sha512 per platform; <build> is the id after the version in its URLs).
#
# Linux uses the glibc builds: upstream stopped publishing musl ones in 1.6.6.
# autoPatchelfHook sets Nix's glibc loader, which loads libc and the rest from
# that glibc (system `ldd` lists /lib, but LD_DEBUG shows Nix's at run time).
{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
}:

let
  version = "1.6.6";
  build = "4992065071874048";

  # nix system -> upstream platform dir, tarball name, sha512 hex from manifest.json
  platforms = {
    aarch64-darwin = {
      file = "cli_mac_arm64.tar.gz";
      dir = "darwin-arm";
      sha512 = "3c117c087b796aaed535e51ef1fca6213717126e7dd4fc27759c4dbcd8dc2affa03bf5b80639c4c51f5b5d4765cb835c383c1900a8941c004c1994838314d5e2";
    };
    x86_64-darwin = {
      file = "cli_mac_x64.tar.gz";
      dir = "darwin-x64";
      sha512 = "a60f20dbfb46199d656c6d22451e3e92dcc6a8b358753f486f64ea0773935498e9416d92358ebeecd130a1469efaee261023eede572dc69a118e970bea5d35c1";
    };
    aarch64-linux = {
      file = "cli_linux_arm64.tar.gz";
      dir = "linux-arm";
      sha512 = "d0dbc8a04b0f86ae948bfde904ba52de1e019ddfe0c317b58da6bb2c0fee303477697da4a7311a4d228807ca9c2746ea63aee0eb6451b11e49ec182a87f157c4";
    };
    x86_64-linux = {
      file = "cli_linux_x64.tar.gz";
      dir = "linux-x64";
      sha512 = "bf0ca3bea8bf83485f689da9122924763ccbb1dd6845ef5d2a50feb53599cb9cc4696490eb3a273f7ac6c4d3381821751c0ab4b8196dc09fb949999d64a0c8b2";
    };
  };

  plat =
    platforms.${stdenvNoCC.hostPlatform.system}
      or (throw "antigravity-native: unsupported system ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "antigravity-native";
  inherit version;

  src = fetchurl {
    url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/${version}-${build}/${plat.dir}/${plat.file}";
    inherit (plat) sha512;
  };

  sourceRoot = ".";
  nativeBuildInputs = lib.optionals stdenvNoCC.hostPlatform.isElf [ autoPatchelfHook ];
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true; # preserve Google's macOS code signature

  installPhase = ''
    runHook preInstall
    install -Dm755 antigravity $out/bin/agy
    runHook postInstall
  '';

  meta = {
    description = "Google Antigravity CLI (native prebuilt), version-pinned";
    homepage = "https://antigravity.google";
    license = lib.licenses.unfree;
    mainProgram = "agy";
    platforms = lib.attrNames platforms;
  };
}
