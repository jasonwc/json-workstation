# herdr-core (`hc`), the runtime under the Herdr desktop app and the Herdr
# mobile apps, from upstream's prebuilt releases, pinned declaratively.
# nixpkgs has only the herdr TUI (`pkgs.herdr`), a separate server whose
# terminals the apps can't see.
#
# Replaces upstream's `curl -fsSL https://releases.herdr.dev/core/install.sh | sh`,
# which installs into ~/.local/bin. Don't use `hc update` or `hc machine update`
# on these hosts: both swap the binary outside Nix. To bump, run
# `scripts/bump-agents.sh herdr-core`, which reads the version and per-target
# sha256 (plain hex) from https://releases.herdr.dev/core/latest.json.
#
# Linux builds are static-pie binaries, so no patching is needed. The macOS
# tarball also ships a signed `Herdr Core.app` (identifier dev.herdr.core),
# which is what upstream's installer puts in place on Macs. We keep that bundle
# and point bin/herdr-core at its executable, so macOS privacy grants follow the
# signature rather than a store path that changes with every bump.
{
  lib,
  stdenvNoCC,
  fetchurl,
}:

let
  version = "0.1.23";

  # nix system -> (release target, sha256 hex from the release manifest)
  platforms = {
    aarch64-darwin = {
      target = "macos-aarch64";
      sha256 = "42627cb9328d181b80aaa82f64e4f404fd7df12f9f8c723269d7208d5ea76d09";
    };
    x86_64-darwin = {
      target = "macos-x86_64";
      sha256 = "e0fb56a1ed6209bfff082ad78344e2b5847fbe3122db55df355d5bbb4c2a8e33";
    };
    aarch64-linux = {
      target = "linux-aarch64";
      sha256 = "7ea2d4a3ed1d5b8b93331f72666aabf6e219dc73c1791a84ab4ff4a6ef93483d";
    };
    x86_64-linux = {
      target = "linux-x86_64";
      sha256 = "c2779a183d8dae5183e08a3492b7fcb24e95d5da26386428365a884a9c02066d";
    };
  };

  plat =
    platforms.${stdenvNoCC.hostPlatform.system}
      or (throw "herdr-core-native: unsupported system ${stdenvNoCC.hostPlatform.system}");
in
stdenvNoCC.mkDerivation {
  pname = "herdr-core-native";
  inherit version;

  src = fetchurl {
    url = "https://releases.herdr.dev/core/${version}/herdr-core-${plat.target}.tar.gz";
    inherit (plat) sha256;
  };

  # The tarball's entries sit at its top level (no wrapping directory).
  sourceRoot = ".";

  dontStrip = true; # keep the macOS code signature intact
  dontPatchShebangs = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/share/licenses/herdr-core
    if [ -d "Herdr Core.app" ]; then
      mkdir -p $out/Applications
      cp -R "Herdr Core.app" $out/Applications/
      ln -s "$out/Applications/Herdr Core.app/Contents/MacOS/herdr-core" $out/bin/herdr-core
    else
      install -m755 herdr-core $out/bin/herdr-core
    fi
    ln -s herdr-core $out/bin/hc
    cp LICENSE THIRD-PARTY-NOTICES $out/share/licenses/herdr-core/
    runHook postInstall
  '';

  meta = {
    description = "herdr-core (hc): terminals for coding agents, the runtime the Herdr apps talk to";
    homepage = "https://herdr.dev/core/";
    license = lib.licenses.asl20;
    mainProgram = "hc";
    platforms = lib.attrNames platforms;
  };
}
