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
  version = "1.5.27";
  build = "6126849739325440";

  # nix system -> upstream platform dir, tarball name, sha512 hex from manifest.json
  platforms = {
    aarch64-darwin = {
      file = "cli_mac_arm64.tar.gz";
      dir = "darwin-arm";
      sha512 = "3a6b3b50c27d2977439518818bfedb18f76df7248be7b0a9fe8cfdc2fd70e1fdd761be1fff08ef58311f9b90484ae80cf169d00a4925ecbdd8307875423b1ff2";
    };
    x86_64-darwin = {
      file = "cli_mac_x64.tar.gz";
      dir = "darwin-x64";
      sha512 = "bb9490c4279769d4e5a0c9e8719ef16e77a40815bc42f5ea5a7f67c6b93148d39c8e8ced5faacdd225532967f7b42bf6363dd525b9974a443bd0d30f5e75289a";
    };
    aarch64-linux = {
      file = "cli_linux_arm64_musl.tar.gz";
      dir = "linux-arm-musl";
      sha512 = "f5eb581d81cebb247c7a5aefb8d6cdb1db75cb2e5a44aa438697486a1df95e919716dccd681978cbff3ecf6e401651c3decd2587cdddce1090207f609d1e66ab";
    };
    x86_64-linux = {
      file = "cli_linux_x64_musl.tar.gz";
      dir = "linux-x64-musl";
      sha512 = "636f1ac4050ea1a3b6c322fa74b758805c35323e5c17d652820916d1c1e249925fea0f5a84a43a238db6cf0b5a5114462d6925ed7281a601508cfb1703d130fb";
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
