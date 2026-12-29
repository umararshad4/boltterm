#!/bin/zsh -f
set -eu
cd "${0:A:h}/.."
tmp=$(mktemp -d)
trap '/bin/rm -rf -- "$tmp"' EXIT
export HOME="$tmp/Test Home"
state="$HOME/Library/Application Support/BoltTerm"
mkdir -p "$state"
# Replace only the network transport in a temporary copy.
sed 's|/usr/bin/curl |fake_release |' shell/check-update.zsh > "$tmp/check"
function run_check {
    ( function fake_release {
        print request >> "$HOME/requests"
        print -r -- "https://github.com/umararshad4/boltterm/releases/tag/$tag"
      }
      source "$tmp/check"
    )
}
tag=v0.5.1
run_check
[[ $(<"$state/latest-release") == v0.5.1 ]]
tag=v0.6.0
run_check
[[ $(<"$state/latest-release") == v0.5.1 && $(<"$HOME/requests") == request ]]
touch -t 202001010000 "$state/latest-release"
tag=v0.6.0-beta
run_check
[[ $(<"$state/latest-release") == v0.5.1 ]]
tag=v0.6.0
run_check
[[ $(<"$state/latest-release") == v0.6.0 ]]
touch -t 202001010000 "$state/latest-release"
touch "$state/no-update-check"
tag=v1.0.0
run_check
[[ $(<"$state/latest-release") == v0.6.0 ]]
print 'Release cache, expiry, prerelease rejection and opt-out passed.'
