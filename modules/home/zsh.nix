{ pkgs, lib, ... }:

let
  rebuildCommand =
    if pkgs.stdenv.hostPlatform.isDarwin then
      "sudo darwin-rebuild switch --flake ."
    else
      "home-manager switch -b backup --flake '.#'$(hostname)";

  # macOS 26 (Tahoe) has a SIGCHLD lost-wakeup race that hangs zsh in
  # signal_suspend whenever an interactive shell uses `$(...)` command
  # substitution under tmux. Affects compinit, starship's PROMPT='$(...)',
  # and direnv's `eval "$(direnv export zsh)"` precmd. The hooks below
  # avoid `$()` entirely: starship writes to a tempfile and we read it
  # back with `$(<file)` (zsh fast-path, no fork); direnv uses zsh's
  # `=()` process substitution (also tempfile-based, no command-substitution
  # wait). Linux hosts keep the upstream integrations and compinit.
  starshipBin = "${pkgs.starship}/bin/starship";
  direnvBin = "${pkgs.direnv}/bin/direnv";

  darwinShellHooks = ''
    autoload -Uz add-zsh-hook
    zmodload zsh/parameter
    zmodload zsh/datetime
    zmodload zsh/mathfunc

    # --- direnv hook (registered first so its env updates land before
    # starship renders) -------------------------------------------------
    _direnv_hook() {
      trap -- "" SIGINT
      source =(${direnvBin} export zsh)
      trap - SIGINT
    }
    add-zsh-hook precmd _direnv_hook
    add-zsh-hook chpwd _direnv_hook

    # --- starship hook -------------------------------------------------
    STARSHIP_PROMPT_FILE="''${TMPDIR:-/tmp}/.starship-prompt-$$"
    export STARSHIP_SHELL="zsh"
    VIRTUAL_ENV_DISABLE_PROMPT=1
    setopt promptsubst

    __starship_get_time() {
      (( STARSHIP_CAPTURED_TIME = int(rint(EPOCHREALTIME * 1000)) ))
    }

    _starship_precmd() {
      # Capture command status as the first thing so nothing else clobbers it.
      STARSHIP_CMD_STATUS=$? STARSHIP_PIPE_STATUS=(''${pipestatus[@]})
      if (( ''${+STARSHIP_START_TIME} )); then
        __starship_get_time && STARSHIP_DURATION=$(( STARSHIP_CAPTURED_TIME - STARSHIP_START_TIME ))
        unset STARSHIP_START_TIME
      else
        unset STARSHIP_DURATION STARSHIP_CMD_STATUS STARSHIP_PIPE_STATUS
      fi
      STARSHIP_JOBS_COUNT="''${#jobstates[*]}"
      ${starshipBin} prompt \
        --terminal-width=$COLUMNS \
        --keymap="''${KEYMAP:-}" \
        --status="''${STARSHIP_CMD_STATUS:-}" \
        --pipestatus="''${STARSHIP_PIPE_STATUS[*]:-}" \
        --cmd-duration="''${STARSHIP_DURATION:-}" \
        --jobs="$STARSHIP_JOBS_COUNT" \
        > $STARSHIP_PROMPT_FILE
      PROMPT=$(<$STARSHIP_PROMPT_FILE)
    }

    _starship_preexec() {
      __starship_get_time && STARSHIP_START_TIME=$STARSHIP_CAPTURED_TIME
    }

    _starship_zshexit() {
      [[ -n $STARSHIP_PROMPT_FILE ]] && rm -f $STARSHIP_PROMPT_FILE
    }

    add-zsh-hook precmd _starship_precmd
    add-zsh-hook preexec _starship_preexec
    add-zsh-hook zshexit _starship_zshexit
  '';
in
{
  home.sessionVariables = {
    EDITOR = "nvim";
    LANG = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
    CLICOLOR = "1";
    LSCOLORS = "exfxcxdxbxegedabagacad";
    PROJECT_BASE_DIR = "$HOME/workspace";
    PROJECT_FOLDER = "$HOME/workspace";
    GOPATH = "$HOME/go";
    GOBIN = "$HOME/go/bin";
  };

  # On standalone home-manager (Linux), the Nix profile reaches PATH only
  # through login shells. `ssh host cmd` runs a non-login zsh, which sources
  # only ~/.zshenv, so without this entry no Nix-installed tool (hc for the
  # Herdr apps, rex, herdr) is visible over SSH. nix-darwin's /etc/zshenv
  # already covers the Macs. The multi-user daemon install keeps `nix` itself
  # in the default profile, added by /etc/profile.d/nix.sh, which zsh never
  # reads; without it `update` over SSH dies in home-manager with
  # "nix: command not found".
  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/.cargo/bin"
    "$HOME/go/bin"
  ]
  ++ lib.optionals pkgs.stdenv.isLinux [
    "$HOME/.nix-profile/bin"
    "/nix/var/nix/profiles/default/bin"
  ];

  programs.zsh = {
    enable = true;
    # On Darwin compinit's compdump uses `$()` heavily and trips the
    # macOS 26 SIGCHLD lost-wakeup bug — including in non-interactive
    # `zsh -c`, so the activation-time prebake approach also hangs.
    # No tab completion on Darwin until zsh's signal_suspend is patched
    # (see docs/apple-feedback-FB18565075.md). Linux hosts are fine.
    enableCompletion = !pkgs.stdenv.hostPlatform.isDarwin;

    # Homebrew is installed by hosts/<host>/bootstrap.sh but nix-darwin's
    # homebrew.enable only manages the Brewfile — it does not add brew to
    # PATH. Eval shellenv in .zprofile (per Homebrew's docs) so login
    # shells pick up /opt/homebrew/{bin,sbin}, HOMEBREW_PREFIX, etc.
    profileExtra = lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
      if [ -x /opt/homebrew/bin/brew ]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
      fi
    '';

    history = {
      size = 10000;
      save = 10000;
      extended = true;
      ignoreAllDups = true;
      share = true;
    };

    shellAliases = {
      ll = "ls -l";
      ls = "ls --color";
      k = "kubectl";
      da = "direnv allow";
    };

    initContent = ''
      update() {
        cd ~/.system && ${rebuildCommand} && exec "$SHELL"
      }

      # Reach a localhost-only port on another machine: `fwd json-mini 3080`
      # (or `fwd json-mini 3080 8080 …`), then open http://localhost:<port>.
      # Ctrl-C closes the tunnel. Nothing on the remote side is exposed.
      fwd() {
        if (( $# < 2 )); then
          echo "usage: fwd <host> <port> [port...]" >&2
          return 1
        fi
        local host=$1 port
        shift
        local -a forwards
        for port in "$@"; do
          forwards+=(-L "$port:127.0.0.1:$port")
          echo "http://localhost:$port -> $host:$port"
        done
        ssh -N -o ExitOnForwardFailure=yes "''${forwards[@]}" "$host"
      }

      # Kubeconfig: ~/.kube/config (kind-forge) plus one file per cluster in
      # ~/.kube/hyperbolic, written by hyperboliclabs tools/kube/sync.sh.
      # Glob and join, no `$()` (see the macOS note above); (N) makes an empty
      # or missing directory fine. Leaves KUBECONFIG alone when there is none.
      () {
        local -a kubeconfigs=(~/.kube/config(N) ~/.kube/hyperbolic/*.yaml(N))
        (( ''${#kubeconfigs} )) && export KUBECONFIG=''${(j.:.)kubeconfigs}
      }

      bindkey -e
      bindkey '^[^[[D' backward-word
      bindkey '^[^[[C' forward-word
      bindkey '^[[5D' beginning-of-line
      bindkey '^[[5C' end-of-line
      bindkey '^[[3~' delete-char

      autoload -U up-line-or-beginning-search
      autoload -U down-line-or-beginning-search
      zle -N up-line-or-beginning-search
      zle -N down-line-or-beginning-search
      bindkey "^[[A" up-line-or-beginning-search
      bindkey "^[[B" down-line-or-beginning-search
    ''
    + lib.optionalString pkgs.stdenv.hostPlatform.isDarwin darwinShellHooks
    + ''

      # Local, un-managed overrides — not tracked in this flake.
      [[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
    '';
  };
}
