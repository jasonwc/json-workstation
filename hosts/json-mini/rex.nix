# Rex (Superlogical's multiplexer): a personal Rex server on json-mini, from
# the `rex` flake input's home-manager module. It runs as this user (systemd user service
# `rex`) and survives logout because json-mini has lingering on (`loginctl enable-linger`).
#
# Personal mode, not the .deb's shared/login servers: those are system units plus PAM,
# /etc/rex and a `rex` group, which home-manager can't manage on Pop!_OS, and only one
# person uses this box.
#
# No network listener: the server is on its Unix socket only. Remote clients come in over
# SSH (away from home, through the Firewalla WireGuard), and Rex sees the SSH login:
#   - Rex for iOS (since 0.1.0-1959) and Rex for Mac: add host ssh://jasonwc@json-mini.lan.
#     The device's key goes in modules/home/authorized-keys.nix.
#   - CLI: rex -S ssh://jasonwc@json-mini.lan ls
# Over SSH, Rex runs `rex` on this box, which non-interactive ssh finds through
# ~/.nix-profile/bin (modules/home/zsh.nix). The Macs' older path, a forwarded socket from
# modules/darwin/rex-tunnels.nix, still works until it's retired.
# Don't add a plain TCP/HTTP listener: Rex can't authenticate those callers
# (`allowAnonymous` = shell as jasonwc for anyone on the LAN). Tailscale isn't used either:
# WireGuard + SSH is the plan (decided 2026-12-15).
#
#   rex server status                  # socket path, version
#   journalctl --user -u rex           # server log
#   systemctl --user restart rex       # pick up a new version after `update` (ends sessions)
{ ... }:
{
  programs.rex.enable = true;
  services.rex.enable = true;
}
