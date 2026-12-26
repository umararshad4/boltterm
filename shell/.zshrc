if [[ -n $BOLTTERM_USER_DOTDIR ]]; then export ZDOTDIR=$_bt_base; else unset ZDOTDIR; fi
unset BOLTTERM_USER_DOTDIR
HISTFILE=$_bt_base/.zsh_history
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
function _boltterm_complete {
  (( $+functions[compdef] )) && return 0
  autoload -Uz compinit
  if [[ -s $BOLTTERM_STATE/completion-$ZSH_VERSION ]]; then
    compinit -C -d "$BOLTTERM_STATE/completion-$ZSH_VERSION"
  else
    compinit -i -d "$BOLTTERM_STATE/completion-$ZSH_VERSION"
  fi
  if (( $+functions[__zoxide_z_complete] )); then compdef __zoxide_z_complete z; fi
}
if [[ $BOLTTERM_PROFILE == fast ]]; then
  # Pay for the completion registry on first Tab. ZLE keeps editing while
  # normal history suggestions run without a completion subprocess.
  function _boltterm_tab {
    _boltterm_complete
    bindkey '^I' expand-or-complete
    zle expand-or-complete
  }
  zle -N _boltterm_tab
  bindkey '^I' _boltterm_tab
else
  _boltterm_complete
fi
if [[ $BOLTTERM_PROFILE != personal ]]; then
  zstyle ':completion:*' menu select
  zstyle ':completion:*' matcher-list '' 'm:{a-zA-Z}={A-Za-z}'
  zmodload -i zsh/complist
fi
# Prime only zoxide, avoiding a full PATH hash on the first commands lookup.
if [[ $BOLTTERM_PROFILE == fast ]] && (( ! $+functions[z] && ! $+aliases[z] )); then
  builtin hash zoxide 2>/dev/null || :
fi
# Respect an existing zoxide --cmd cd setup, without a second chpwd hook.
if (( ! $+functions[z] && ! $+aliases[z] && $+commands[zoxide] )); then
  if (( $+functions[__zoxide_z] )); then
    function z { __zoxide_z "$@" }
    function zi { __zoxide_zi "$@" }
    if (( $+functions[__zoxide_z_complete] )); then compdef __zoxide_z_complete z; fi
  else
    # zoxide emits a static hook. Cache only inside the private app state.
    _bt_hook=$BOLTTERM_STATE/zoxide.zsh
    if [[ ! -s $_bt_hook || $commands[zoxide] -nt $_bt_hook ]]; then
      ( umask 077; command zoxide init zsh --cmd z >| "$_bt_hook.$$" && /bin/mv -f "$_bt_hook.$$" "$_bt_hook" )
    fi
    if [[ -s $_bt_hook ]]; then source "$_bt_hook"; else eval "$(command zoxide init zsh --cmd z)"; fi
    unset _bt_hook
  fi
fi
if (( ! $+functions[_zsh_autosuggest_start] )); then
  ZSH_AUTOSUGGEST_STRATEGY=(history)
  [[ $BOLTTERM_PROFILE == fast ]] || ZSH_AUTOSUGGEST_STRATEGY+=(completion)
  ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
  for _bt_plugin in "$HOME/.config/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh" /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh; do
    if [[ -r $_bt_plugin ]]; then
      source "$_bt_plugin"
      if [[ $BOLTTERM_PROFILE == fast ]]; then
        # Fast has a fixed widget set. Bind once instead of wrapping ~190
        # widgets again before each prompt. Small in-memory histories scan
        # faster than a fork per key. Retain the async worker for large ones.
        typeset -g ZSH_AUTOSUGGEST_MANUAL_REBIND=1
        if (( ${+ZSH_AUTOSUGGEST_USE_ASYNC} )); then
          function _boltterm_suggest_mode {
            if (( HISTCMD <= 1000 )); then
              unset ZSH_AUTOSUGGEST_USE_ASYNC
            else
              typeset -g ZSH_AUTOSUGGEST_USE_ASYNC=
              add-zsh-hook -d precmd _boltterm_suggest_mode
            fi
          }
          add-zsh-hook precmd _boltterm_suggest_mode
        fi
      fi
      bindkey '^[[C' forward-char
      bindkey '^F' forward-char
      break
    fi
  done
fi
if [[ $BOLTTERM_PROFILE == omz && -r "$HOME/.config/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
  source "$HOME/.config/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi
autoload -Uz add-zsh-hook
function _boltterm_precmd {
  local last_status=$?
  if [[ -t 1 && $TERM_PROGRAM == BoltTerm ]]; then
    # Emit the prompt marker last, even when the PTY splits the write.
    if [[ $PWD != *[[:cntrl:]]* ]]; then
      printf '\033]133;D;%d\007\033]7;file://localhost%s\007\033]133;A\007' "$last_status" "$PWD"
    else
      printf '\033]133;D;%d\007\033]133;A\007' "$last_status"
    fi
  fi
}
function _boltterm_preexec {
  if [[ -t 1 && $TERM_PROGRAM == BoltTerm ]]; then printf '\033]133;C\007'; fi
}
add-zsh-hook preexec _boltterm_preexec
add-zsh-hook precmd _boltterm_precmd
unset _bt_base _bt_dir _bt_plugin
