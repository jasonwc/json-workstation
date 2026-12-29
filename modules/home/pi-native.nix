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
  version = "1.12.0";

  # nix system -> (release platform key, sha256 hex from SHA256SUMS)
  platforms = {
    aarch64-darwin = {
      key = "darwin-arm64";
      sha256 = "fbf4a8baf545d3f020c75f69bc4a4222ccad5c30a526c17d54716d7c7069f208";
    };
    x86_64-darwin = {
      key = "darwin-x64";
      sha256 = "9f80ba641a765dbc97279397f41b635e0a2888094fca70031c132852756e6bcb";
    };
    aarch64-linux = {
      key = "linux-arm64";
      sha256 = "5c3c02ebf6df79153b7dba9642b57f42868e00bc6439f43c258b80bb6ac270b7";
    };
    x86_64-linux = {
      key = "linux-x64";
      sha256 = "993e539ef8b49a0b90e6ea2bf343521af1f340917e4bbeef66c30b71711a0966";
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
