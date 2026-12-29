#!/bin/zsh -f
set -euo pipefail
cd "${0:A:h}"
[[ $(uname -m) == arm64 && $(uname -s) == Darwin ]] || exit 1
[[ -x build/boltterm && -x build/bolt-jump && -x build/bolt-history ]] || { print -u2 "Run make first."; exit 1; }
mkdir -p dist
tmp=$(mktemp -d "$PWD/build/package.XXXXXXXX")
trap '/bin/rm -rf -- "$tmp"' EXIT
app="$tmp/BoltTerm.app"
assets="$app/Contents/Resources"
setdir="$tmp/BoltTerm.iconset"
mkdir -p "$assets/shell" "$app/Contents/MacOS" "$setdir"
cp assets/Info.plist "$app/Contents/"
cp build/boltterm "$app/Contents/MacOS/BoltTerm"
cp build/bolt-history "$app/Contents/MacOS/bolt-history"
codesign --force --sign "${BOLTTERM_IDENTITY:--}" "$app/Contents/MacOS/bolt-history"
cp build/bolt-jump "$app/Contents/MacOS/bolt-jump"
codesign --force --sign "${BOLTTERM_IDENTITY:--}" "$app/Contents/MacOS/bolt-jump"
# An explicit allow-list prevents accidentally shipping history, dumps or local config.
cp shell/{.zshenv,.zprofile,.zshrc,navigation.zsh,history.zsh,check-update.zsh} "$assets/shell/"
sips -s format png assets/BoltTerm.svg --out "$tmp/base.png" >/dev/null
for n in 16 32 128 256 512; do
  sips -z "$n" "$n" "$tmp/base.png" --out "$setdir/icon_${n}x${n}.png" >/dev/null
  sips -z $((n*2)) $((n*2)) "$tmp/base.png" --out "$setdir/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$setdir" -o "$assets/BoltTerm.icns"
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign "${BOLTTERM_IDENTITY:--}" "$app"
codesign --verify --deep --strict "$app"
"$app/Contents/MacOS/BoltTerm" --render-test
ditto -c -k --norsrc --keepParent "$app" "$tmp/BoltTerm.zip"
unzip -tq "$tmp/BoltTerm.zip"
ditto -x -k "$tmp/BoltTerm.zip" "$tmp/check"
codesign --verify --deep --strict "$tmp/check/BoltTerm.app"
BT_SHELL_ROOT="$tmp/check/BoltTerm.app/Contents/Resources/shell" /bin/zsh -f tests/navigation.zsh
BT_SHELL_ROOT="$tmp/check/BoltTerm.app/Contents/Resources/shell" python3 -B tests/history.py
BT_EXECUTABLE="$tmp/check/BoltTerm.app/Contents/MacOS/BoltTerm" /bin/zsh -f tests/desktop.zsh
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
[[ "$("$app/Contents/MacOS/BoltTerm" --version)" == "BoltTerm $version" ]] || exit 1
mv "$tmp/BoltTerm.zip" "dist/BoltTerm-$version-macos-arm64.zip"
if [[ -d dist/BoltTerm.app ]]; then
  [[ ! -L dist/BoltTerm.app && $(plutil -extract CFBundleIdentifier raw dist/BoltTerm.app/Contents/Info.plist) = com.umar4.boltterm ]] || exit 1
  mv dist/BoltTerm.app "$tmp/prior.app"
fi
mv "$app" dist/BoltTerm.app
print "Verified dist/BoltTerm.app"
