# pi (earendil-works/pi) from upstream's prebuilt release packages, pinned
# declaratively. Tracks GitHub releases directly, which lands new versions
# faster than nixpkgs. Bump with `scripts/bump-agents.sh pi`, or by hand from
# the release's SHA256SUMS:
#   gh release view -R earendil-works/pi --json tagName -q .tagName
#   curl -sL https://github.com/earendil-works/pi/releases/download/v<version>/SHA256SUMS
#
# The tarball is a self-contained tree (the bun-compiled `pi` plus themes,
# wasm and native addons it loads from beside itself), so the whole tree goes
# into libexec and bin/pi is a symlink to it.
{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  stdenv,
  libxcb,
}:

let
  version = "1.10.0";

  # nix system -> (release platform key, sha256 hex from SHA256SUMS)
  platforms = {
    aarch64-darwin = {
      key = "darwin-arm64";
      sha256 = "f62b267c3f5a47b5cf2c560f883b599f530be1729e5a33b4df4769e9b32b1f8f";
    };
    x86_64-darwin = {
      key = "darwin-x64";
      sha256 = "ef00212bb6347f81c9c0ab1fde4d07ba958ffb26078e07e6c6202ab1907fe4e6";
    };
    aarch64-linux = {
      key = "linux-arm64";
      sha256 = "8a481b3a167f8442813e2263b1f6025a99480ac39b1d02f841b4627a8b2aaaba";
    };
    x86_64-linux = {
      key = "linux-x64";
      sha256 = "9d3ab63c88f9974b74526b206592f50b2ef6e5858a5016d174a0234b28a6bd82";
    };
  };

  plat =
    platforms.${stdenvNoCC.hostPlatform.system}
      or (throw "pi-native: unsupported system ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "pi-native";
  inherit version;

  src = fetchurl {
    url = "https://github.com/earendil-works/pi/releases/download/v${version}/pi-${plat.key}.tar.gz";
    inherit (plat) sha256;
  };

  dontStrip = true; # preserve the macOS code signature and bun's payload

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  # libxcb: the X11 clipboard addon (linux-platform-x11.node) links it.
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    stdenv.cc.cc.lib
    libxcb
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec $out/bin
    cp -r . $out/libexec/pi
    ln -s $out/libexec/pi/pi $out/bin/pi
    runHook postInstall
  '';

  meta = {
    description = "pi coding agent (upstream prebuilt package), version-pinned";
    homepage = "https://pi.dev";
    mainProgram = "pi";
    platforms = lib.attrNames platforms;
  };
}
