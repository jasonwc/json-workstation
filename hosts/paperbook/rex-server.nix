{ ... }:

# The Rex server on JSON-PAPERBOOK, run by launchd from the flake's `rex` instead of
# Rex for Mac's bundled copy, so its version follows flake.lock like JSON-Mini's and
# JSON-MACBOOK16's. It listens on the default macOS socket,
# ~/Library/Application Support/rex/server.sock, and Rex for Mac connects to it
# instead of starting its own (a second server on that socket exits with "endpoint is
# already in use", leaving the first alone).
#
# Unlike JSON-MACBOOK16 (hosts/personal-macbook/rex.nix), `update` does NOT restart it:
# the agent runs rex and finds terminfo through the stable user-profile paths, so the
# plist doesn't change when the `rex` pin does and nix-darwin leaves the agent loaded.
# A new version starts at the next login or reboot, or by hand:
#
#   rex server status                                          # version, uptime
#   tail /tmp/rex-server.err.log
#   launchctl kickstart -k gui/$(id -u)/com.user.rex-server    # upgrade now (ends sessions)
#
# Restart it with kickstart, not Rex.app's "Restart Server…": that launches the app's
# bundled server, which can be older (Rex.app 1.0.1 shipped server 1.0.1).
let
  profile = "/etc/profiles/per-user/jasonwc";
in
{
  launchd.user.agents.rex-server = {
    serviceConfig = {
      Label = "com.user.rex-server";
      ProgramArguments = import ../../modules/darwin/wait-for-nix.nix [
        "${profile}/bin/rex"
        "server"
        "run"
        "--log-format"
        "text"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      ThrottleInterval = 10;
      StandardErrorPath = "/tmp/rex-server.err.log";
      EnvironmentVariables = {
        HOME = "/Users/jasonwc";
        # The server and its programs find the xterm-rex entry; the trailing colon
        # keeps the system's default entries.
        TERMINFO_DIRS = "${profile}/share/terminfo:";
      };
    };
  };
}
