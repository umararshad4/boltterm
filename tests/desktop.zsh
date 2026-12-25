#!/bin/zsh -f
# Exercise the app's event handlers and real zsh without touching user history.
set -eu
cd "${0:A:h}/.."
bin=$PWD/build/boltterm
if [[ -n ${BT_EXECUTABLE-} ]]; then bin=$BT_EXECUTABLE; fi
temp=$(mktemp -d)
trap 'cd /; /bin/rm -rf -- "$temp"' EXIT
for item in "$HOME/.config/zsh/plugins/zsh-autosuggestions" /opt/homebrew/share/zsh-autosuggestions; do
  if [[ -r $item/zsh-autosuggestions.zsh ]]; then
    mkdir -p "$temp/.config/zsh/plugins"
    ln -s "$item" "$temp/.config/zsh/plugins/zsh-autosuggestions"
    break
  fi
done
mkdir "$temp/navigation-sample"
touch "$temp/.boltterm-test-home" "$temp/BoltTabExample.txt"
cd "$temp"
env -u ZDOTDIR HOME="$temp" _ZO_DATA_DIR="$temp/zo" BOLTTERM_QA=1 "$bin" --ui-test "$@"
grep -q 'echo history-suggestion' "$temp/Library/Application Support/BoltTerm/history"
print "Persistent history passed."
