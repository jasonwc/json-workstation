{ pkgs, ... }:

# Work Pulse page on JSON-PAPERBOOK: a launchd user agent that serves
# ~/workspace/hyperboliclabs/tools/pulse (a static page plus its data/pulse.json)
# on http://127.0.0.1:8787, so the page outlives Rex restarts and reboots. It only
# serves files: hub-gather.nix refreshes the data. Nothing work-specific lives in
# this file beyond the directory's path.
#
#   tail /tmp/pulse-serve.log
#   launchctl kickstart -k gui/$(id -u)/com.user.pulse-serve   # restart
{
  launchd.user.agents.pulse-serve = {
    serviceConfig = {
      Label = "com.user.pulse-serve";
      WorkingDirectory = "/Users/jasonwc/workspace/hyperboliclabs/tools/pulse";
      ProgramArguments = import ../../modules/darwin/wait-for-nix.nix [
        "${pkgs.python3}/bin/python3"
        "-m"
        "http.server"
        "8787"
        "--bind"
        "127.0.0.1"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      # http.server logs every request to stderr; /tmp is cleared on reboot.
      StandardOutPath = "/tmp/pulse-serve.log";
      StandardErrorPath = "/tmp/pulse-serve.log";
    };
  };
}
