#!/bin/zsh -f
# Runs outside the terminal's shell. Never download or execute an update.
set -eu
umask 077
state="$HOME/Library/Application Support/BoltTerm"
[[ -d $state && ! -L $state && ! -e $state/no-update-check ]] || exit 0
exec </dev/null >/dev/null 2>&1
zmodload zsh/datetime
zmodload zsh/system
zmodload -F zsh/stat b:zstat
cache=$state/latest-release
typeset -a modified
sysopen -a -o creat,nofollow,cloexec -m 600 -u lock "$state/check.lock"
zsystem flock -t 0 -f guard "$state/check.lock" || exit 0
if [[ -f $cache ]] && zstat -A modified +mtime "$cache" &&
  (( EPOCHSECONDS >= modified[1] && EPOCHSECONDS - modified[1] < 86400 )); then
  exit 0
fi
# GitHub's latest-release redirect excludes drafts and prereleases.
base=https://github.com/umararshad4/boltterm/releases
location=$(/usr/bin/curl -qfsS --proto '=https' --connect-timeout 3 --max-time 8 \
  -o /dev/null -w '%{redirect_url}' "$base/latest") || exit 0
[[ $location == "$base/tag/v"<->.<->.<-> ]] || exit 0
tmp=$(/usr/bin/mktemp "$state/.release.XXXXXXXX")
trap '/bin/rm -f "$tmp"' EXIT
print -r -- "${location:t}" > "$tmp"
/bin/mv -f "$tmp" "$cache"
