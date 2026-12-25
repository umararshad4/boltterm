if [[ -n $BOLTTERM_USER_DOTDIR ]]; then export ZDOTDIR=$_bt_base; else unset ZDOTDIR; fi
unset BOLTTERM_USER_DOTDIR
typeset -U path fpath
path=($HOME/.local/bin $HOME/.atuin/bin /opt/homebrew/bin /opt/homebrew/sbin $path /usr/local/bin /usr/bin /bin /usr/sbin /sbin)
if [[ $BOLTTERM_PROFILE == personal && -r $_bt_base/.zshrc ]]; then
  source "$_bt_base/.zshrc"
else
  if [[ $BOLTTERM_PROFILE == omz ]]; then
    export ZSH=${ZSH:-$HOME/.oh-my-zsh}
    [[ -r $ZSH/oh-my-zsh.sh ]] || ZSH=$HOME/.local/share/boltterm/oh-my-zsh
    if [[ -r $ZSH/oh-my-zsh.sh ]]; then
      zstyle ':omz:update' mode disabled
      ZSH_THEME=""
      plugins=(git)
      source "$ZSH/oh-my-zsh.sh"
    else
      print -ru2 -- "Oh My Zsh unavailable. Using Fast profile."
    fi
  fi
  setopt HIST_IGNORE_SPACE HIST_IGNORE_ALL_DUPS HIST_REDUCE_BLANKS SHARE_HISTORY EXTENDED_HISTORY HIST_FCNTL_LOCK
  HISTSIZE=50000
  SAVEHIST=40000
  HISTFILE=${BOLTTERM_STATE}/history
  bindkey -e
  bindkey '^R' history-incremental-search-backward
  bindkey '^[[A' up-line-or-history
  bindkey '^[[B' down-line-or-history
  bindkey '^[[3~' delete-char
  bindkey '^[[H' beginning-of-line
  bindkey '^[[F' end-of-line
  PROMPT='%F{#7ec8ff}%2~%f %(?.%F{#6ee4b4}.%F{#ff8074})❯%f '
fi
if (( ! $+functions[compdef] )); then
  autoload -Uz compinit
  if [[ -s $BOLTTERM_STATE/completion-$ZSH_VERSION ]]; then
    compinit -C -d "$BOLTTERM_STATE/completion-$ZSH_VERSION"
  else
    compinit -i -d "$BOLTTERM_STATE/completion-$ZSH_VERSION"
  fi
fi
