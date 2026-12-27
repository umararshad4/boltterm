#!/bin/zsh -f
# Invoked by make with the pinned Blood toolchain.
set -euo pipefail
cd "${0:A:h}"
compiler=$1
tmp=$(mktemp -d "$PWD/build/pgo.XXXXXXXX")
trap '/bin/rm -rf -- "$tmp"' EXIT
flags=(build --release --opt 3 --lto full)

"$compiler" "${flags[@]}" --pgo "generate=$tmp" -o "$tmp/train"
for workload in bench search-bench frame-bench session-bench; do
  print "Training BoltTerm --$workload"
  profile="$tmp/$workload.profraw"
  LLVM_PROFILE_FILE="$profile" "$tmp/train" "--$workload" >/dev/null
  [[ -s $profile ]] || { print -u2 "Missing profile for --$workload"; exit 1; }
done
xcrun llvm-profdata merge -o "$tmp/boltterm.profdata" "$tmp"/*.profraw
"$compiler" "${flags[@]}" --pgo "use=$tmp/boltterm.profdata" -o "$tmp/boltterm"
"$tmp/boltterm" --bench >/dev/null
mv -f "$tmp/boltterm" build/boltterm
