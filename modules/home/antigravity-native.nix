# Google Antigravity CLI (`agy`, Gemini CLI's successor) from upstream's prebuilt
# release tarballs, pinned declaratively like the other agents. nixpkgs'
# antigravity-cli trails upstream by weeks. To bump: scripts/bump-agents.sh antigravity,
# which reads
#   https://storage.googleapis.com/antigravity-public/antigravity-cli/latest
#   https://storage.googleapis.com/antigravity-public/antigravity-cli/<version>-<build>/manifest.json
# (plain hex sha512 per platform; <build> is the id after the version in its URLs).
#
# Linux uses the musl builds (the same artifacts nixpkgs ships for musl hosts);
# autoPatchelfHook covers any dynamic dependency they still have.
{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
}:

let
  version = "1.6.2";
  build = "5778170989903872";

  # nix system -> upstream platform dir, tarball name, sha512 hex from manifest.json
  platforms = {
    aarch64-darwin = {
      file = "cli_mac_arm64.tar.gz";
      dir = "darwin-arm";
      sha512 = "ded8de85ff554477e38d1d8786c46379dfe814c5eae9781a54cefb4aee5895e37e35f2cbb87bf985e62afd6c88f5b62619e51ff4c918053168ef82d6990cf2ff";
    };
    x86_64-darwin = {
      file = "cli_mac_x64.tar.gz";
      dir = "darwin-x64";
      sha512 = "504ebc57553f4425c4294bffe08701fef46e841c55e8104210ed4faf987fe3aca67bfebfc3345e2be5fca4c7af4493284c1e4f4e62c155df10d0cbf6ce20c136";
    };
    aarch64-linux = {
      file = "cli_linux_arm64_musl.tar.gz";
      dir = "linux-arm-musl";
      sha512 = "c94cf7c0efd655877317493b10ca73a1c2c53a92e7425480c3b5ee2608ce293899bb7c4d4314e8fde4b752f968798b465f36c38c5ec86f7ff442f76df317fef4";
    };
    x86_64-linux = {
      file = "cli_linux_x64_musl.tar.gz";
      dir = "linux-x64-musl";
      sha512 = "9e339db49a01a7edc4c5f7bceebde13232b955db13cd7c2669fdf6112885b22c8733e36ddf6a52abeb6974818c11a4ba82e939bcf83ef770791c39eb6f9ce3d7";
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
