# =============================================================================
# Fish Shell Configuration
# =============================================================================

# System limits
ulimit -n 10240
# PATH configuration
# GOPATH must be set first: while unset, $GOPATH/bin expands to nothing and the
# go bin dir is silently dropped from PATH.
set -x GOPATH $HOME/go
fish_add_path -g \
    /opt/homebrew/opt/gnu-sed/libexec/gnubin \
    $GOPATH/bin \
    $HOME/.cargo/bin \
    /opt/homebrew/bin \
    $HOME/.local/bin
# =============================================================================
# Environment Variables
# =============================================================================

# Terminal and display
set -x XDG_CONFIG_HOME $HOME/.config
set -x MAXWIDTH 999
set -x KITTY_SHELL_INTEGRATION enabled
set fish_greeting

# Editor configuration
set -x EDITOR nvim
set -x GIT_EDITOR nvim
set -x VISUAL nvim
set -x MANPAGER 'nvim +Man!'

# Development tools
set -x sponge_purge_only_on_exit true

# Language-specific environments
set -x CARGO_HOME $HOME/.cargo
set -x RUSTFLAGS "-L /opt/homebrew/opt/libpq/lib"

# =============================================================================
# Abbreviations and Aliases
# =============================================================================

# Development tools
abbr f spf
abbr t tmux
abbr h helm
abbr mk minikube
abbr kk k9s
abbr tf terraform
abbr v "fg &>/dev/null || nvim"
abbr zel zellij

# System aliases
alias intel="arch -x86_64"
alias reveal="open -R"

# Editor shortcuts
