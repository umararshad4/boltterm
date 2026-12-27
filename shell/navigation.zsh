# Sourced only by BoltTerm's interactive profiles, after personal shell setup.
# The shell owns cwd and CDPATH. Blood owns matching, scoring and compaction.
typeset -g _bt_jump_bin=${_bt_dir:h:h}/MacOS/bolt-jump
if [[ ! -x $_bt_jump_bin ]]; then
  _bt_jump_bin=${_bt_dir:h}/build/bolt-jump
fi
[[ -x $_bt_jump_bin && -d $BOLTTERM_STATE && ! -L $BOLTTERM_STATE ]] || return 0
zmodload -i zsh/system && zmodload -F zsh/stat b:zstat && zmodload -i zsh/datetime || return 0
autoload -Uz add-zsh-hook

function _boltterm_visit {
  emulate -L zsh
  local file=$BOLTTERM_STATE/directories.tsv lock=$BOLTTERM_STATE/directories.lock fd guard
  local -a size
  # A failed write must never change cd's status or block other hooks.
  [[ $PWD == /* && $PWD != *[[:cntrl:]]* ]] || return 0
  if [[ ! -e $lock ]]; then
    sysopen -a -m 600 -o creat,cloexec,nofollow,nonblock -u fd "$lock" || return 0
    exec {fd}>&-
  fi
  [[ -f $lock && ! -L $lock && ( ! -e $file || -f $file ) ]] || return 0
  zsystem flock -t 0.05 -i 0.001 -f guard "$lock" || return 0
  {
    if sysopen -a -m 600 -o creat,cloexec,nofollow,nonblock -u fd "$file"; then
      {
        syswrite -o $fd "$EPOCHSECONDS"$'\t1\t'"$PWD"$'\n'
        zstat -A size -f $fd +size
      } always {
        exec {fd}>&-
      }
      # Keep the writer lock across the rare rewrite. Readers may see
      # either complete version, never an in-place truncation.
      if (( size[1] >= 524288 )); then
        ( umask 077; "$_bt_jump_bin" compact )
      fi
    fi
  } always {
    zsystem flock -u "$guard"
  }
  return 0
} 2>/dev/null

function _boltterm_cd {
  # Keep zsh's flags, stack references, explicit paths and errors. Don't
  # jump elsewhere when a script asks for a missing ./relative directory.
  if (( $# == 0 )) || [[ $1 == -* || $1 == +<-> || $1 == /* || $1 == ./* ||
        $1 == ../* || $1 == . || $1 == .. || -z $1 ]]; then
    builtin cd "$@"
    return $?
  fi
  if (( $# == 1 )); then
    if [[ -e $1 || -L $1 ]]; then
      builtin cd "$@"
      return $?
    fi
    # Also honor CDPATH and named directories before considering a jump.
    if (( ${#cdpath} )) || [[ -o cdablevars ]]; then
      builtin cd "$@" 2>/dev/null && return 0
    fi
  elif (( $# == 2 )) && [[ $PWD == *"$1"* ]]; then
    # Native "cd old new" substitution gets first refusal.
    builtin cd "$@" 2>/dev/null && return 0
  fi
  local dest
  if dest=$("$_bt_jump_bin" query "$PWD" "$@") && [[ $dest == /* ]]; then
    builtin cd -- "$dest"
  else
    print -ru2 -- "cd: no matching directory: $*"
    return 1
  fi
}

function _boltterm_choose {
  local dest
  if builtin hash fzf 2>/dev/null; then
    dest=$("$_bt_jump_bin" list "$PWD" "$@" | command fzf --no-sort --no-multi --height=45% --reverse) || return 1
  else
    local -a dirs
    dirs=("${(@f)$("$_bt_jump_bin" list "$PWD" "$@")}") || return 1
    local PS3='Directory number (Ctrl-D to cancel): '
    select dest in "${dirs[@]}"; do [[ -n $dest ]] && break; done
  fi
  [[ $dest == /* ]] && builtin cd -- "$dest"
}

# Only an explicit migration reads zoxide. Fetch before taking the writer
# lock so a slow or unavailable old database cannot stall another tab.
function _boltterm_import {
  emulate -L zsh
  local entries guard
  entries=$(command zoxide query --list --score) || return 1
  [[ -n $entries ]] || return 0
  zsystem flock -t 1 -i 0.001 -f guard "$BOLTTERM_STATE/directories.lock" || return 1
  {
    ( umask 077; "$_bt_jump_bin" import <<< "$entries" )
  } always {
    zsystem flock -u "$guard"
  }
}

# A personal profile may already have run zoxide init --cmd cd. Retire its
# writer and completion here only. Leave the user's startup files alone.
add-zsh-hook -d chpwd __zoxide_hook 2>/dev/null || :
add-zsh-hook -d precmd __zoxide_hook 2>/dev/null || :
unalias cd z zi cdi 2>/dev/null || :
function cd { _boltterm_cd "$@" }
function z {
  if (( $# == 1 )) && [[ $1 == --import ]]; then _boltterm_import
  elif (( $# )) && [[ $1 == -l ]]; then shift; "$_bt_jump_bin" list "$PWD" "$@"
  else _boltterm_cd "$@"
  fi
}
function zi { _boltterm_choose "$@" }
function cdi { _boltterm_choose "$@" }
if (( $+functions[compdef] )); then compdef _cd cd z; fi
add-zsh-hook chpwd _boltterm_visit
_boltterm_visit
