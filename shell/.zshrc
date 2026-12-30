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
  if (( $+functions[_boltterm_cd] )); then compdef _cd cd z; fi
}
if [[ $BOLTTERM_PROFILE == fast ]]; then
  # Keep checkout data in a prompt variable, never in the format string.
  PROMPT='%F{#74e1b2}%1~%f%9(V. %F{#beb0ff}⎇ %9v%f.) %(?.%F{#74e1b2}.%F{#fa9989})❯%f '
  zmodload -i zsh/system
  function _boltterm_branch {
    emulate -L zsh
    local dir=$PWD fd ref
    psvar[9]=""
    while [[ ! -e $dir/.git && ! -L $dir/.git ]]; do
      [[ $dir != / ]] || return 0
      dir=${dir:h}
    done
    # Skip linked worktrees, special files and detached HEAD. No git process.
    local head=$dir/.git/HEAD
    [[ ! -L $dir/.git && -d $dir/.git && ! -L $head && -f $head ]] || return 0
    sysopen -r -o nofollow,cloexec,nonblock -u fd -- "$head" || return 0
    sysread -i $fd -s 257 ref
    exec {fd}<&-
    [[ $ref == "ref: refs/heads/"* && ${#ref} -le 256 ]] || return 0
    ref=${ref#ref: refs/heads/}
    ref=${ref%$'\n'}
    [[ $ref != *[[:space:][:cntrl:]]* ]] || return 0
    psvar[9]=$ref
  } 2>/dev/null
fi
# Only defer the Personal fallback when no user startup file can depend
# on early compinit. A configured Personal shell owns its bindings.
if [[ $BOLTTERM_PROFILE == fast ]] ||
   [[ $BOLTTERM_PROFILE == personal && ! -r $_bt_base/.zshrc &&
      ! -r $_bt_base/.zshenv && ! -r $_bt_base/.zprofile && ! -r $_bt_base/.zlogin ]]; then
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
# A matching helper lives inside the signed app or the local build directory.
if [[ ${BOLTTERM_SMART_CD:-1} != 0 && -r $_bt_dir/navigation.zsh ]]; then
  source "$_bt_dir/navigation.zsh"
fi
# A Fast session binds the built-in widgets just once. Use ZLE's widget
# aliases and in-process registry instead of a subprocess and two wrappers
# per builtin. Custom widgets still use the plugin's own binding logic.
function _boltterm_bind_suggestions {
  emulate -L zsh
  add-zsh-hook -d precmd _boltterm_bind_suggestions
  local -A actions
  local name action original wrapper
  local -a ignore
  typeset -gA _ZSH_AUTOSUGGEST_BIND_COUNTS
  ignore=( '.*' '_*' ${_ZSH_AUTOSUGGEST_BUILTIN_ACTIONS/#/autosuggest-}
           "${ZSH_AUTOSUGGEST_ORIGINAL_WIDGET_PREFIX}*" "$ZSH_AUTOSUGGEST_IGNORE_WIDGETS[@]" )
  for name in $ZSH_AUTOSUGGEST_PARTIAL_ACCEPT_WIDGETS; do actions[$name]=partial_accept; done
  for name in $ZSH_AUTOSUGGEST_EXECUTE_WIDGETS; do actions[$name]=execute; done
  for name in $ZSH_AUTOSUGGEST_ACCEPT_WIDGETS; do actions[$name]=accept; done
  for name in $ZSH_AUTOSUGGEST_CLEAR_WIDGETS; do actions[$name]=clear; done
  for name in ${${(k)widgets}:#${(j:|:)~ignore}}; do
    action=${actions[$name]:-modify}
    original=${ZSH_AUTOSUGGEST_ORIGINAL_WIDGET_PREFIX}1-$name
    if [[ $widgets[$name] != builtin || $widgets[.$name] != builtin ]] || ! zle -A ".$name" "$original"; then
      _zsh_autosuggest_bind_widget "$name" "$action"
      continue
    fi
    _ZSH_AUTOSUGGEST_BIND_COUNTS[$name]=1
    wrapper=_zsh_autosuggest_bound_1_$name
    functions[$wrapper]="_zsh_autosuggest_widget_$action ${(q)original} \$@"
    zle -N -- "$name" "$wrapper"
  done
}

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
        # Leave unknown plugin APIs, custom prefixes and existing bindings alone.
        if [[ $ZSH_AUTOSUGGEST_ORIGINAL_WIDGET_PREFIX == autosuggest-orig- ]] &&
            (( $+parameters[widgets] && $+functions[_zsh_autosuggest_bind_widget] &&
               $+functions[_zsh_autosuggest_widget_modify] && $+functions[_zsh_autosuggest_widget_partial_accept] &&
               $+_ZSH_AUTOSUGGEST_BUILTIN_ACTIONS && ! $+_ZSH_AUTOSUGGEST_BIND_COUNTS &&
               ${precmd_functions[(I)_zsh_autosuggest_start]} )); then
          precmd_functions[(i)_zsh_autosuggest_start]=_boltterm_bind_suggestions
        fi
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
  if [[ $BOLTTERM_PROFILE == fast ]]; then _boltterm_branch; fi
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
if [[ ${BOLTTERM_SMART_HISTORY:-1} != 0 && -r $_bt_dir/history.zsh ]]; then
  source "$_bt_dir/history.zsh"
fi
add-zsh-hook precmd _boltterm_precmd
unset _bt_base _bt_dir _bt_plugin
