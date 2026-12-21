# Wrap a launchd job's ProgramArguments so it waits for the /nix volume.
#
# At boot and login, launchd can start jobs before macOS has mounted /nix. A job whose
# program lives in /nix/store (or /etc/profiles, which links into it) then fails to
# spawn with "78: EX_CONFIG" and sits in launchd's penalty box. nix-darwin's
# `command`/`script` options add this wait on their own; ProgramArguments doesn't, so
# jobs that set it directly use this instead:
#
#   ProgramArguments = waitForNix [ "${pkgs.foo}/bin/foo" "--flag" ];
#
# The shell execs the program, so the job's process is still the program itself.
args:
[
  "/bin/sh"
  "-c"
  ''/bin/wait4path /nix/store && exec "$@"''
  "sh"
]
++ args
