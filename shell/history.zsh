# Smart History is independent of zsh's own history and other history hooks.
typeset -g _bt_history_bin=${_bt_dir:h:h}/MacOS/bolt-history
[[ -x $_bt_history_bin ]] || _bt_history_bin=${_bt_dir:h}/build/bolt-history
[[ -x $_bt_history_bin && -d $BOLTTERM_STATE && ! -L $BOLTTERM_STATE ]] || return 0
zmodload zsh/datetime || return 0
typeset -g _bt_session="$$-$EPOCHREALTIME"

function _bt_history_start {
  unset _bt_command
  [[ -n $1 && $1 != [[:space:]]* && $1 != *[[:cntrl:]]* && ${#1} -le 16384 ]] || return 0
  typeset -g _bt_command=$1 _bt_cwd=$PWD _bt_started=$EPOCHREALTIME
}

function _bt_history_end {
  local result=$?
  [[ -n ${_bt_command-} ]] || return 0
  local -i ms=$(( (EPOCHREALTIME - _bt_started) * 1000 ))
  local command_text=$_bt_command
  unset _bt_command
  # Keep the command out of the process list. Keep the prompt usable if the database is busy.
  "$_bt_history_bin" record "$_bt_cwd" "$_bt_session" "$result" "$ms" "${_bt_started%.*}" <<< "$command_text" 2>/dev/null
  return 0
}

function _bt_search {
  emulate -L zsh
  local project=$PWD selected
  while [[ $project != / && ! -e $project/.git ]]; do project=${project:h}; done
  [[ -e $project/.git ]] || project=$PWD
  zle -I
  selected=$(BT_QUERY="$BUFFER" "$_bt_history_bin" search "$PWD" "$project" "$_bt_session" </dev/tty 2>/dev/tty)
  local rc=$?
  if (( rc == 0 )) && [[ -n $selected ]]; then
    BUFFER=$selected
    CURSOR=${#BUFFER}
  elif (( rc > 1 )); then
    zle -M 'Smart History unavailable. Check the BoltTerm data folder.'
  fi
  zle reset-prompt
}
function _bt_search_up {
  if [[ $BUFFER == *$'\n'* ]]; then zle up-line; else _bt_search; fi
}
function smart-history {
  if [[ ${1-} == import-atuin ]]; then
    local db=${2:-${XDG_DATA_HOME:-$HOME/.local/share}/atuin/history.db}
    [[ -f $db ]] || { print -u2 'Atuin history database not found. Supply its path after import-atuin.'; return 1; }
    "$_bt_history_bin" import-atuin "${db:A}" || { print -u2 'Could not import Atuin history. Check the database path and format.'; return 1; }
  else
    print 'Press Ctrl+R or ↑ to search. Import with smart-history import-atuin [path].'
  fi
}

add-zsh-hook preexec _bt_history_start
add-zsh-hook precmd _bt_history_end
zle -N bolt-history _bt_search
zle -N bolt-history-up _bt_search_up
for _bt_map in emacs viins vicmd; do
  bindkey -M "$_bt_map" '^R' bolt-history
  bindkey -M "$_bt_map" '^[[A' bolt-history-up
  bindkey -M "$_bt_map" '^[OA' bolt-history-up
done
unset _bt_map
