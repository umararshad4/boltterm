#!/bin/zsh -f
# Use installed, trusted executables. Each test launches a new real window.
set -eu
cd "${0:A:h}/.."
export BLOOD_TOOLCHAIN=0.0.23
mkdir -p build
(cd bench; blood build --release --opt 3 -o ../build/bench >&2)
bench=$PWD/build/bench
tmp=$(mktemp -d)
trap '/bin/rm -rf -- "$tmp"' EXIT
tools=(BoltTerm Ghostty Alacritty kitty)
rounds=${1:-8}
[[ $rounds == <1-100> ]] || exit 2
ghost=${GHOSTTY_BIN:-/Applications/Ghostty.app/Contents/MacOS/ghostty}
alacritty=${ALACRITTY_BIN:-/Applications/Alacritty.app/Contents/MacOS/alacritty}
kitty=${KITTY_BIN:-/Applications/kitty.app/Contents/MacOS/kitty}
ours=${BOLTTERM_BIN:-$PWD/build/boltterm}
for exe in "$ours" "$ghost" "$alacritty" "$kitty"; do
  [[ -x $exe ]] || { print -u2 -- "Missing executable $exe"; exit 1; }
done
function measure_terminal {
  local name=$1 round=$2
  local -a args
  case $name in
    BoltTerm) args=("$ours" --grid 100x30 --quiet -e) ;;
    Ghostty) args=("$ghost" --config-default-files=false --window-width=100 --window-height=30 --shell-integration=none --window-save-state=never --quit-after-last-window-closed=true --confirm-close-surface=false -e) ;;
    Alacritty) args=("$alacritty" --config-file /dev/null -o window.dimensions.columns=100 -o window.dimensions.lines=30 -e) ;;
    kitty) args=("$kitty" -c NONE -o initial_window_width=100c -o initial_window_height=30c -o remember_window_size=no -o macos_quit_when_last_window_closed=yes -o shell_integration=disabled) ;;
  esac
  "$bench" --launch "$name" "$round" "$tmp/$name-$round" "$args[@]"
}
print -n 'terminal,round,child_ns,grid_ready_ns,plain_ns,styled_ns'
for j in {1..8}; do print -n ",idle_${j}_ns"; done
for j in {1..128}; do print -n ",burst_${j}_ns"; done
print
for ((i=0;i<=rounds;i++)); do
  for ((j=0;j<4;j++)); do
    name=$tools[$(((i+j)%4+1))]
    print -u2 -- "Round $i / $rounds · $name"
    if ((i==0)); then measure_terminal "$name" "$i" >/dev/null
    elif ! measure_terminal "$name" "$i"; then
      print -u2 -- "Invalid round $i for $name. Retrying once."
      measure_terminal "$name" "${i}r"
    fi
  done
done
