{ pkgs, ... }:

let
  # Work PRs/issues: every repo in the two work orgs. Multiple `org:` qualifiers OR
  # together in GitHub search. (Not a per-repo list: this repo is public.)
  inForest = "org:papercomputeco org:pcc-labs";

  # `gh greptile`: whether each of my open PRs is ready to merge (CI, Greptile
  # score, review), or the rendered Greptile summary for one PR. The gh module
  # names extensions by pname, which writeShellApplication doesn't set.
  gh-greptile =
    pkgs.writeShellApplication {
      name = "gh-greptile";
      runtimeInputs = [
        pkgs.gh
        pkgs.glow
        pkgs.less
        pkgs.ncurses
      ];
      # jq programs are single-quoted on purpose.
      excludeShellChecks = [ "SC2016" ];
      text = builtins.readFile ./gh-greptile.sh;
    }
    // {
      pname = "gh-greptile";
    };
in
{
  # Managing gh-dash makes home-manager own ~/.local/share/gh/extensions, so
  # every gh extension has to be declared here (gh-stack included).
  programs.gh.extensions = [
    pkgs.gh-stack
    gh-greptile
  ];

  programs.gh-dash = {
    enable = true;
    settings = {
      prSections = [
        {
          title = "Mine";
          filters = "is:open author:@me";
        }
        {
          title = "Review requested";
          filters = "is:open review-requested:@me";
        }
        {
          title = "Involved";
          filters = "is:open involves:@me -author:@me ${inForest}";
        }
        {
          title = "Forest";
          filters = "is:open ${inForest}";
        }
        {
          title = "Merged (mine)";
          filters = "is:merged author:@me ${inForest}";
          limit = 10;
        }
      ];
      issuesSections = [
        {
          title = "Assigned";
          filters = "is:open assignee:@me";
        }
        {
          title = "Created";
          filters = "is:open author:@me ${inForest}";
        }
      ];
      keybindings.prs = [
        {
          key = "ctrl+g";
          name = "greptile";
          command = "gh greptile {{.RepoName}} {{.PrNumber}}";
        }
      ];
      defaults = {
        view = "prs";
        preview = {
          open = true;
          width = 70;
        };
      };
    };
  };
}
