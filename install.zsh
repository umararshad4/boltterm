#!/bin/zsh -f
# Run from the checkout for a local build, or pass --latest for GitHub Releases.
set -euo pipefail
root=${0:A:h}

install_boltterm() {
    local app="$HOME/Applications/BoltTerm.app" bin="$HOME/.local/bin/boltterm"
    local exe="$app/Contents/MacOS/BoltTerm" src="$root/dist/BoltTerm.app"
    local stage zip expected actual
    local -a files
    if [[ -L $bin ]]; then
        [[ $(readlink "$bin") == "$exe" ]] || { print -u2 "Reserved command path: $bin"; return 1; }
    elif [[ -e $bin ]]; then
        print -u2 "An unrelated command already exists at $bin"
        return 1
    fi
    if [[ -L $app || -e $app ]]; then
        [[ ! -L $app && $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == com.umar4.boltterm ]] || return 1
        if /usr/bin/pgrep -x BoltTerm >/dev/null; then
            print -u2 'Quit BoltTerm with ⌘Q, then run this command from Terminal.'
            return 1
        fi
    fi
    mkdir -p "$HOME/Applications" "$HOME/.local/bin"
    stage=$(mktemp -d "$HOME/Applications/.boltterm.XXXXXXXX")
    {
        if [[ ${1-} == --latest ]]; then
            [[ $(uname -m) == arm64 && $(uname -s) == Darwin && $(sw_vers -productVersion | cut -d. -f1) -ge 15 ]] ||
                { print -u2 'BoltTerm requires Apple Silicon and macOS 15 or later.'; return 1; }
            gh release download -R umararshad4/boltterm -D "$stage" -p 'BoltTerm-*-macos-arm64.zip' -p SHA256SUMS.txt
            files=("$stage"/BoltTerm-*-macos-arm64.zip(N))
            (( ${#files} == 1 )) || { print -u2 'Expected one Apple Silicon ZIP.'; return 1; }
            zip=$files[1]
            expected=$(awk -v name="${zip:t}" '$2 == name { print $1 }' "$stage/SHA256SUMS.txt")
            actual=$(shasum -a 256 "$zip" | awk '{print $1}')
            [[ -n $expected && $expected == "$actual" ]] || { print -u2 'BoltTerm checksum mismatch.'; return 1; }
            ditto -x -k "$zip" "$stage"
        elif (( $# == 0 )); then
            ditto "$src" "$stage/BoltTerm.app"
        else
            print -u2 'Usage: install.zsh [--latest]'
            return 2
        fi
        [[ -d "$stage/BoltTerm.app" && ! -L "$stage/BoltTerm.app" &&
           $(plutil -extract CFBundleIdentifier raw "$stage/BoltTerm.app/Contents/Info.plist") == com.umar4.boltterm ]] || return 1
        codesign --verify --deep --strict "$stage/BoltTerm.app"
        "$stage/BoltTerm.app/Contents/MacOS/BoltTerm" --version
        if [[ -d $app ]]; then mv "$app" "$stage/previous.app"; fi
        mv "$stage/BoltTerm.app" "$app"
        if [[ ! -L $bin ]]; then ln -s "$exe" "$bin"; fi
        print "Installed $app"
    } always {
        if [[ ! -e $app && -d $stage/previous.app ]]; then mv "$stage/previous.app" "$app"; fi
        if [[ -d $app || ! -e $stage/previous.app ]]; then /bin/rm -rf -- "$stage"; fi
    }
}
install_boltterm "$@"
