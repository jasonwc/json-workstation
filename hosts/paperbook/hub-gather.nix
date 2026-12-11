{ lib, ... }:

# Work hub gatherer on JSON-PAPERBOOK: a launchd user agent that runs
# ~/workspace/hyperboliclabs/hub/gather.sh on weekday working hours. The script
# (in the work workspace repo, not here) refreshes Pulse and gathers read-only
# status into hub/data/; an interactive Claude session publishes it. Nothing
# work-specific lives in this file beyond the script's path.
#
# A user agent in the GUI session, like rex-server, so gh and git get the login
# keychain. zsh -l picks up nix-darwin's PATH (python3, gh, kubectl, aws).
#
#   tail /tmp/hub-gather.log
#   launchctl kickstart gui/$(id -u)/com.user.hub-gather   # run now
let
  weekdays = lib.range 1 5;
  hours = lib.range 8 19;
in
{
  launchd.user.agents.hub-gather = {
    serviceConfig = {
      Label = "com.user.hub-gather";
      ProgramArguments = [
        "/bin/zsh"
        "-lc"
        "exec $HOME/workspace/hyperboliclabs/hub/gather.sh"
      ];
      # Hourly at :47, Monday to Friday, 08:47-19:47 local.
      StartCalendarInterval = lib.concatMap (
        Weekday:
        map (Hour: {
          inherit Weekday Hour;
          Minute = 47;
        }) hours
      ) weekdays;
      StandardOutPath = "/tmp/hub-gather.log";
      StandardErrorPath = "/tmp/hub-gather.log";
      # USER matters: nix-darwin's /etc/zshenv finds the per-user profile
      # (gh, kubectl, aws) by it, and launchd's environment may not set it.
      EnvironmentVariables = {
        HOME = "/Users/jasonwc";
        USER = "jasonwc";
        LOGNAME = "jasonwc";
      };
    };
  };
}
