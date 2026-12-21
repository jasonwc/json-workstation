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
  version = "2.6.6";

  # nix system -> (release asset, sha256 hex from the asset digest)
  platforms = {
    aarch64-darwin = {
      asset = "opencode-darwin-arm64.zip";
      sha256 = "bb743972e90a818371c432e7076646b7fb2872b94c8b3ebd31717de4c636253d";
    };
    x86_64-darwin = {
      asset = "opencode-darwin-x64.zip";
      sha256 = "2a428599e550cfd22b70a761c16d06b83f3e77f60ff6e136457e9bff33131caa";
    };
    aarch64-linux = {
      asset = "opencode-linux-arm64.tar.gz";
      sha256 = "503b9673ef2d38ff0ac9253388b9eb51a239d7d11af2fc8388d9872e0a67bba2";
    };
    x86_64-linux = {
      asset = "opencode-linux-x64.tar.gz";
      sha256 = "66c939505a2f03124afbe472501be419ab12c41458563ae09932c8bc6aa5072e";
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
