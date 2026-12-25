#!/bin/zsh -f
# User-scoped installation, preserving unrelated applications and commands.
set -euo pipefail
cd "${0:A:h}"
src=$PWD/dist/BoltTerm.app
app=$HOME/Applications/BoltTerm.app
bin=$HOME/.local/bin/boltterm
exe=$app/Contents/MacOS/BoltTerm
codesign --verify --deep --strict "$src"
mkdir -p "$HOME/Applications" "$HOME/.local/bin"
if [[ -L $bin ]]; then
    [[ $(readlink "$bin") == "$exe" ]] || { print -u2 "Reserved command path: $bin"; exit 1; }
elif [[ -e $bin ]]; then
    print -u2 "An unrelated command already exists at $bin"
    exit 1
fi
if [[ -L $app || -e $app ]]; then
    [[ ! -L $app && $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == com.umar4.boltterm ]] || exit 1
    if /usr/bin/pgrep -x BoltTerm >/dev/null; then print -u2 "Quit the running BoltTerm before upgrading."; exit 1; fi
fi
stage=$(mktemp -d "$HOME/Applications/.boltterm.XXXXXXXX")
trap 'if [[ ! -e "$app" && -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$app"; fi; if [[ -d "$app" || ! -e "$stage/previous.app" ]]; then /bin/rm -rf -- "$stage"; fi' EXIT
ditto "$src" "$stage/BoltTerm.app"
codesign --verify --deep --strict "$stage/BoltTerm.app"
if [[ -d $app ]]; then mv "$app" "$stage/previous.app"; fi
mv "$stage/BoltTerm.app" "$app"
if [[ ! -L $bin ]]; then ln -s "$exe" "$bin"; fi
"$bin" --version
print "Installed $app"
