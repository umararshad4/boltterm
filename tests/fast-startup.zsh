#!/bin/zsh -f
# Compare the Fast binding table with the installed plugin in isolated shells.
set -eu
root=${BT_SHELL_ROOT:-${0:A:h:h}/shell}
plugin="$HOME/.config/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
[[ -r $plugin ]] || plugin=/opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -r $plugin ]] || { print -u2 'Missing zsh-autosuggestions'; exit 1; }
tmp=$(mktemp -d)
trap '/bin/rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/.config/zsh/plugins/zsh-autosuggestions" "$tmp/state"
ln -s "$plugin" "$tmp/.config/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
for variant in plugin fast; do
  env -i HOME="$tmp" PATH=/usr/bin:/bin ZDOTDIR="$root" TERM=xterm-256color \
    TERM_PROGRAM=BoltTerm BOLTTERM_PROFILE=fast BOLTTERM_STATE="$tmp/state" \
    BOLTTERM_SMART_CD=0 /bin/zsh -di -c '
    function custom { : }
    zle -N custom
    if [[ $1 == plugin ]]; then
      _zsh_autosuggest_start
    else
      (( ${precmd_functions[(I)_boltterm_bind_suggestions]} )) || exit 2
      for hook in $precmd_functions; do "$hook"; done
      (( ! ${precmd_functions[(I)_boltterm_bind_suggestions]} )) || exit 3
    fi
    for name in ${(ok)_ZSH_AUTOSUGGEST_BIND_COUNTS}; do
      fn=${widgets[$name]#user:}
      orig=${ZSH_AUTOSUGGEST_ORIGINAL_WIDGET_PREFIX}1-$name
      (( ${+widgets[$orig]} )) || exit 4
      print -r -- "$name ${functions[$fn]}"
    done
  ' -- "$variant" > "$tmp/$variant"
done
grep -q '^self-insert ' "$tmp/fast"
grep -q '^custom ' "$tmp/fast"
diff -u "$tmp/plugin" "$tmp/fast"
print "Fast profile matches the plugin for $(grep -c . "$tmp/fast") widgets."

# A user-selected original-widget prefix must retain the plugin's normal hook.
print 'typeset -g ZSH_AUTOSUGGEST_ORIGINAL_WIDGET_PREFIX=test-original-' > "$tmp/.zshenv"
env -i HOME="$tmp" PATH=/usr/bin:/bin ZDOTDIR="$root" TERM=xterm-256color \
  TERM_PROGRAM=BoltTerm BOLTTERM_PROFILE=fast BOLTTERM_STATE="$tmp/state" \
  BOLTTERM_SMART_CD=0 /bin/zsh -di -c '
    (( ${precmd_functions[(I)_zsh_autosuggest_start]} )) || exit 5
    for hook in $precmd_functions; do "$hook"; done
    (( ${+widgets[test-original-1-self-insert]} ))
  '

# A branch is prompt data, never an expression or a source of terminal escapes.
mkdir -p "$tmp/repo/.git" "$tmp/repo/lib"
mkfifo "$tmp/fifo"
env -i HOME="$tmp" PATH=/usr/bin:/bin ZDOTDIR="$root" TERM=xterm-256color \
  TERM_PROGRAM=BoltTerm BOLTTERM_PROFILE=fast BOLTTERM_STATE="$tmp/state" \
  BOLTTERM_SMART_CD=0 /bin/zsh -di -c '
    setopt promptsubst
    cd "$HOME/repo/lib"
    print -r -- "ref: refs/heads/topic/%F{red}\$(>OWNED)" > ../.git/HEAD
    _boltterm_precmd
    [[ ${(%%)PROMPT} == *"lib"*"topic/%F{red}\$(>OWNED)"*"❯"*" " && ! -e OWNED ]] || exit 7
    print -r -- "ref: refs/heads/main" > ../.git/HEAD
    _boltterm_precmd
    [[ ${(%%)PROMPT} == *main* && ${(%%)PROMPT} != *topic* ]] || exit 8
    printf -v unsafe "ref: refs/heads/bad\033[0m"
    for text in "a123456" "$unsafe"; do
      print -r -- "$text" > ../.git/HEAD
      _boltterm_precmd
      [[ ${(%%)PROMPT} != *"⎇"* ]] || exit 9
    done
    /bin/ln -sf "$HOME/fifo" ../.git/HEAD
    _boltterm_precmd
    [[ ${(%%)PROMPT} != *"⎇"* ]] || exit 10
  '
print "Fast prompt shows the folder and safely refreshes the branch."

# The stock Personal fallback has no custom completion setup to preserve.
mkdir "$tmp/stock"
function personal_completion_test {
  env -i HOME="$tmp/stock" PATH=/usr/bin:/bin ZDOTDIR="$root" TERM=xterm-256color \
    TERM_PROGRAM=BoltTerm BOLTTERM_PROFILE=personal BOLTTERM_STATE="$tmp/stock" \
    BOLTTERM_SMART_CD=0 /bin/zsh -di -c "$1"
}
personal_completion_test '
  [[ $(bindkey "^I") == *"_boltterm_tab" ]] || exit 11
  (( ! $+functions[compdef] )) || exit 12
  _boltterm_complete
  (( $+functions[compdef] )) || exit 13
'
print -r -- 'bindkey "^I" list-choices' > "$tmp/stock/.zshrc"
personal_completion_test '
  [[ $(bindkey "^I") == *"list-choices" ]] || exit 14
  (( $+functions[compdef] )) || exit 15
'
print "Personal fallback defers completion and respects custom Tab bindings."
