#!/bin/zsh -f
# Compare the installed app with zoxide in isolated, disposable histories.
set -euo pipefail
umask 077
root="$HOME/Applications/BoltTerm.app/Contents"
[[ -x "$root/MacOS/bolt-jump" && -r "$root/Resources/shell/navigation.zsh" ]]
command -v zoxide >/dev/null
temp=$(mktemp -d)
temp=${temp:A}
trap 'cd /; /bin/rm -rf -- "$temp"' EXIT
export HOME="$temp" BOLTTERM_STATE="$temp/state" _ZO_DATA_DIR="$temp/zo" TERM_PROGRAM=BoltTerm BOLTTERM_PROFILE=fast
mkdir "$HOME/one" "$HOME/two" "$HOME/work" "$BOLTTERM_STATE" "$_ZO_DATA_DIR"
zmodload zsh/datetime
typeset -a dirs
for ((k=1;k<=100;k++));do dirs+=("$HOME/work/component-$k");done
mkdir "${dirs[@]}"
zoxide add -- "${dirs[@]}"
zoxide query -ls | "$root/MacOS/bolt-jump" import
cd "$HOME"
function bench_cd {
  local -i i
  for i in {1..6}; do
    cd "$HOME/one"
    cd "$HOME/two"
    cd compo-unknown 2>/dev/null && return 3
    cd component-99
    cd component-37
  done
  [[ "$PWD" == "$HOME/work/component-37" ]]
  local t=$EPOCHREALTIME
  for ((i=0;i<30;i++)); do cd "$HOME/one";cd "$HOME/two";done
  [[ "$PWD" == "$HOME/two" ]]
  printf '%s real %.1f µs ' "$1" "$(( (EPOCHREALTIME-t)*1000000/60 ))"
  t=$EPOCHREALTIME
  for ((i=0;i<20;i++)); do cd component-99;cd component-37; done
  printf 'jump %.1f µs\n' "$(( (EPOCHREALTIME-t)*1000000/40 ))"
  [[ $PWD == "$HOME/work/component-37" ]]
}
for i in 1 2 3 4 5; do
  typeset -a kinds=(bolt zoxide)
  ((i%2)) && kinds=(zoxide bolt)
  for method in "${kinds[@]}"; do
    (
      if [[ $method == bolt ]]; then
        _bt_dir="$root/Resources/shell"
        source "$root/Resources/shell/navigation.zsh"
      else
        eval "$(zoxide init zsh --cmd cd)"
      fi
      bench_cd "$method"
    )
  done
done
