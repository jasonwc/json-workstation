# opencode from upstream's prebuilt release binaries, pinned declaratively.
# Tracks GitHub releases directly, which lands new versions faster than
# nixpkgs. Bump with `scripts/bump-agents.sh opencode`, or by hand from the
# release assets' sha256 digests:
#   gh release view -R sst/opencode --json tagName,assets \
#     -q '.tagName, (.assets[] | "\(.name) \(.digest)")'
#
# The binary is a single bun-compiled executable. Linux gets the glibc build,
# patched like ./claude-code-native.nix.
{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  autoPatchelfHook,
  stdenv,
}:

let
  version = "2.7.0";

  # nix system -> (release asset, sha256 hex from the asset digest)
  platforms = {
    aarch64-darwin = {
      asset = "opencode-darwin-arm64.zip";
      sha256 = "241b846a3008c6b5ca091f50d9cedcfcebd21b298d51e9b83c451bb2821a055c";
    };
    x86_64-darwin = {
      asset = "opencode-darwin-x64.zip";
      sha256 = "d6de7ff9c2d230d1db7b0ef7be6b94c586c6bf88c719b9b2c35be849b8781061";
    };
    aarch64-linux = {
      asset = "opencode-linux-arm64.tar.gz";
      sha256 = "15ed34ebf68256a86b808ccbd99d32e9ab654186487c06d8199acb662edb498a";
    };
    x86_64-linux = {
      asset = "opencode-linux-x64.tar.gz";
      sha256 = "da3079ad0a80fa2c4c751ac5a14e1d6f7877f2529cbc417a039fe563e7171c60";
    };
  };

  plat =
    platforms.${stdenvNoCC.hostPlatform.system}
      or (throw "opencode-native: unsupported system ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "opencode-native";
  inherit version;

  src = fetchurl {
    url = "https://github.com/sst/opencode/releases/download/v${version}/${plat.asset}";
    inherit (plat) sha256;
  };

  sourceRoot = ".";
  dontStrip = true; # preserve the macOS code signature and bun's payload

  nativeBuildInputs = [ unzip ] ++ lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [ stdenv.cc.cc.lib ];

  installPhase = ''
    runHook preInstall
    install -Dm755 opencode $out/bin/opencode
    runHook postInstall
  '';

  meta = {
    description = "opencode (upstream prebuilt binary), version-pinned";
    homepage = "https://opencode.ai";
    mainProgram = "opencode";
    platforms = lib.attrNames platforms;
  };
}
