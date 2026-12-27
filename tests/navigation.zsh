#!/bin/zsh -f
# Run each case in a fresh interactive shell, sharing only this test's home.
set -eu
root=${BT_SHELL_ROOT:-${0:A:h:h}/shell}
root=${root:A}
[[ -r "$root/.zshrc" ]] || { print -ru2 -- "Missing $root/.zshrc"; exit 1; }
temp=$(mktemp -d)
temp=${temp:A}
trap 'cd /; /bin/rm -rf -- "$temp"' EXIT
home="$temp/Test Home"
state="$home/Library/Application Support/BoltTerm"
odd='literal $(touch OWNED) ; [x] spaces'
umask 077
mkdir -p "$state" "$home/.local/bin" "$home/.oh-my-zsh" "$home/.config/zsh/plugins/zsh-autosuggestions" \
  "$home/Alpha/App Work" "$home/Beta/App Work" "$home/Alpha/target" \
  "$home/archive/needle-live" "$home/needle" "$home/$odd" "$home/-dash"
ln -s Alpha "$home/link"
print -r -- ':' > "$home/.oh-my-zsh/oh-my-zsh.sh"
print -r -- ':' > "$home/.config/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"
cat > "$home/.local/bin/zoxide" <<'STUB'
#!/bin/sh
echo "$@" >> "$HOME/zoxide-called"
exit 90
STUB
chmod +x "$home/.local/bin/zoxide"
cd "$home"

function run_profile {
  env -i HOME="$home" PATH=/usr/bin:/bin ZDOTDIR="$root" TERM=xterm-256color \
    TERM_PROGRAM=BoltTerm BOLTTERM_PROFILE="$1" BOLTTERM_STATE="$state" \
    _ZO_DATA_DIR="$home/zo" ODD="$odd" "${@:3}" /bin/zsh -d -i -c '
      set -e
      function at {
        [[ $PWD == "$1" ]] || { print -ru2 -- "Expected $1, got $PWD"; exit 1; }
      }
    '"$2"
}

run_profile fast '
  cd "Alpha/App Work"; at "$HOME/Alpha/App Work"
  cd ..; at "$HOME/Alpha"
  cd - >/dev/null; at "$HOME/Alpha/App Work"
  cd; at "$HOME"
  cd -P -- link; at "$HOME/Alpha"
  cd "$HOME"; cd -- -dash; at "$HOME/-dash"
  cd "$HOME/Alpha/target"
  cd "$HOME/$ODD"; at "$HOME/$ODD"
  cd "$HOME/Beta/App Work"
  cd "$HOME/archive/needle-live"
  cd "$HOME/needle"
'
rmdir "$home/needle"
mkdir "$home/target"
run_profile fast '
  cd target; at "$HOME/target"
  cd alpha work; at "$HOME/Alpha/App Work"
  z beta work; at "$HOME/Beta/App Work"
  cd needle; at "$HOME/archive/needle-live"
  cd; cd literal; at "$HOME/$ODD"
  if cd does-not-exist-314159 2>/dev/null; then exit 1; fi
  at "$HOME/$ODD"
  [[ ! -e "$HOME/OWNED" ]]
'
run_profile omz 'cd needle; at "$HOME/archive/needle-live"'
cat > "$home/.zshrc" <<'PERSONAL'
function __zoxide_hook { command zoxide add -- "$PWD" }
function __zoxide_z { command zoxide query -- "$@" }
function cd { __zoxide_z "$@" }
chpwd_functions+=(__zoxide_hook)
PERSONAL
run_profile personal 'cd alpha work; at "$HOME/Alpha/App Work"; z needle; at "$HOME/archive/needle-live"'
run_profile fast '
  cd Alpha; at "$HOME/Alpha"
  if cd needle 2>/dev/null; then exit 1; fi
  at "$HOME/Alpha"
' BOLTTERM_SMART_CD=0
# Native directory substitution, CDPATH and a chooser using a literal result.
mkdir -p "$home/work-a/sub" "$home/work-b/sub" "$home/cdpath/via-path"
cat > "$home/.local/bin/fzf" <<'STUB'
#!/bin/sh
head -n 1
STUB
chmod +x "$home/.local/bin/fzf"
run_profile fast '
  cd "$HOME/work-a/sub"; cd work-a work-b >/dev/null; at "$HOME/work-b/sub"
  cdpath=("$HOME/cdpath"); cd via-path >/dev/null; at "$HOME/cdpath/via-path"
  cd; zi literal; at "$HOME/$ODD"
  [[ ! -e "$HOME/OWNED" ]]
  cd; cdi beta work; at "$HOME/Beta/App Work"
  if cd ./needle 2>/dev/null; then exit 1; fi
  [[ $(z -l needle) == "$HOME/archive/needle-live" ]]
'

# Force compaction and concurrent changes in four tabs with a shared history.
log="$state/directories.tsv"
for i in {1..4}; do mkdir "$home/parallel-$i"; done
awk -v p="$home/archive/needle-live" 'BEGIN { for (i=0;i<12000;i++) print "1700000000\t1\t" p }' >> "$log"
typeset -a jobs_pids=()
for i in {1..4}; do
  run_profile fast 'for n in {1..30}; do cd "$HOME/parallel-$TAB"; cd; done' TAB=$i &
  jobs_pids+=($!)
done
for pid in $jobs_pids; do wait $pid; done
[[ $(/usr/bin/stat -f %z "$log") -lt 524288 ]]
[[ $(/usr/bin/stat -f %Lp "$log") == 600 ]]
for i in {1..4}; do
  [[ $(awk -F '\t' -v p="$home/parallel-$i" '$3==p {n+=$2} END {print n+0}' "$log") == 30 ]]
done
run_profile fast 'cd parallel-3; at "$HOME/parallel-3"'
[[ ! -e "$home/zoxide-called" ]] || { cat "$home/zoxide-called" >&2; exit 1; }
mkdir "$home/imported shortcut"
cat > "$home/.local/bin/zoxide" <<'STUB'
#!/bin/sh
[ "$*" = "query --list --score" ] || exit 1
printf '  2.0 %s/imported shortcut\n' "$HOME"
STUB
run_profile fast 'z --import; z --import; cd shortcut; at "$HOME/imported shortcut"'
[[ $(/usr/bin/stat -f %Lp "$log") == 600 ]]
print 'Smart cd navigation, history, migration and profile isolation passed.'
