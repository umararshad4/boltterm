#!/bin/zsh -f
# Compare the two make targets using the same Blood workload and a temporary home.
set -euo pipefail
cd "${0:A:h}/.."
rounds=${1:-12}
[[ $rounds == <1-100> ]] || exit 2
for bin in build/boltterm-baseline build/boltterm; do
  [[ -x $bin ]] || { print -u2 'Run make baseline release first.'; exit 1; }
done
export BLOOD_TOOLCHAIN=0.0.23
(cd bench && blood build --release --opt 3 -o ../build/bench)
out=$(mktemp -d "$PWD/build/paired.XXXXXXXX")
print "Results: $out"
home_dir=$(mktemp -d)
trap '/bin/rm -rf -- "$home_dir"' EXIT
export HOME=$home_dir
unset ZDOTDIR
{
  print -n 'terminal,round,child_ns,grid_ready_ns,plain_ns,styled_ns'
  for j in {1..8}; do print -n ",idle_${j}_ns"; done
  for j in {1..128}; do print -n ",burst_${j}_ns"; done
  print
} > "$out/live.csv"

for mode in native live reverse; do
  for ((i=0; i<=rounds; i++)); do
    round=$i
    first=baseline
    second=optimized
    if [[ $mode == reverse ]]; then
      round=$((rounds+i))
      first=optimized
      second=baseline
    fi
    order=("$first" "$second")
    if ((i%2)); then order=("$second" "$first"); fi
    print -u2 "$mode $i/$rounds"
    for name in "${order[@]}"; do
      bin=$PWD/build/boltterm
      if [[ $name == baseline ]]; then bin+=-baseline; fi
      file=$out/$mode.$i.$name
      if [[ $mode == native ]]; then
        {
          "$bin" --bench
          "$bin" --search-bench
          "$bin" --frame-bench
          "$bin" --memory-bench mixed
          "$bin" --memory-bench dense
          "$bin" --resize-bench
          "$bin" --burst-bench
        } > "$file"
      else
        build/bench --launch "$name" "$round" "$home_dir/$mode-$name-$i" "$bin" --grid 100x30 --quiet -e > "$file"
        if ((i>0)); then cat "$file" >> "$out/live.csv"; fi
      fi
    done
  done
done
