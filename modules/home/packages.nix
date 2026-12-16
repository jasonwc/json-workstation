{ pkgs, ... }:

{
  home.packages = with pkgs; [
    _1password-cli
    argocd
    bc
    cachix
    coreutils
    direnv
    docker
    envsubst
    fzf
    gawk
    git
    go
    htop
    hurl
    jq
    k9s
    kind
    krew
    kubectl
    kubectl-cnpg
    kubelogin-oidc # kubectl oidc-login: SSO kubeconfigs for Hyperbolic GKCs
    kubernetes-helm
    kustomize
    mob
    nodejs
    postgresql
    python3
    ripgrep
    terraform
    tflint
    tfsec
    tree
    watch
    yq-go
  ];
}
