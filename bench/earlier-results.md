# Earlier BoltTerm 0.1.0 · Apple M1 results

**BoltTerm led grid readiness, rapid replies and replies after idle pauses. Ghostty finished both output streams first.** These results apply to this workload on one Apple M1.

The installed [release build](https://github.com/umararshad4/boltterm/tree/ff2a4f92d297f1e08a4c22256fae9152d1bf3ce1) ran on macOS 27.2.1, arm64, with Blood 0.0.23. Each program ran eight times in rotating order after one discarded full warmup. All 32 final trials passed the grid and cursor checks at 100 × 30 cells on the first try. An earlier exploratory comparison stopped on a reply mismatch. The final protocol waits for a confirmed grid before scoring and checks it again after settling.

| Terminal | Child starts (ms) | Grid ready (ms) | Burst (µs) | Burst p95 (µs) | Idle (µs) | Plain (ms) | Styled (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| BoltTerm 0.1.0 | 13.07 | 149.31 | 27.08 | 46.00 | 103.38 | 79.44 | 24.35 |
| Ghostty 1.4.0 | 189.12 | 234.64 | 54.94 | 85.21 | 169.10 | 50.66 | 15.27 |
| Alacritty 0.17.0 | 243.47 | 280.61 | 60.04 | 82.54 | 137.58 | 112.82 | 47.55 |
| kitty 0.51.1 | 417.05 | 446.07 | 1411.85 | 3610.92 | 194.85 | 96.95 | 33.27 |

Lower is better. All values are medians except the p95 column. The plain workload is 100,000 changing rows (8,800,000 bytes). Styled output covers 40,000 changing rows (3,360,000 bytes). Individual cursor requests are pooled across the eight trials. Each terminal contributed 1,024 burst and 64 idle samples. Child start is time to the child program's main function. The launch path starts the child before setting up the AppKit window in BoltTerm. Grid ready is the more useful startup measure. None of these is a hardware key-to-photon measurement.

## Changes after profiling

Compared with the [earlier run on the same machine](https://github.com/umararshad4/boltterm/blob/a83847eeb9df79f4b40dd6e1e6c367bf705a020b/bench/trials.csv), the new reader and renderer reduced the median idle reply from 356.15 to 103.38 µs. Plain output fell from 107.96 to 79.44 ms and styled output from 44.34 to 24.35 ms. Grid readiness went from 145.35 to 149.31 ms. These are separate runs under normal desktop load. They show the observed changes without isolating each patch's contribution.

## Shell profiles

The installed executable's separate [profile probes](profiles.csv) produced these medians across eight measured launches per profile after warmup.

| Profile | Median to precmd | Min–max |
|---|---:|---:|
| Fast | 35.39 ms | 34.58–40.60 ms |
| Oh My Zsh | 82.97 ms | 81.80–111.29 ms |
| Personal | 794.52 ms | 776.34–865.58 ms |

Fast defers the completion registry to the first Tab and caches the zoxide hook. Personal uses the existing login configuration including Oh My Posh and Atuin on the measured machine. The shell probes do not include GUI creation. New completion caches and installed plugins affect timings.

## Verification

The release archive's synthetic AppKit test measured 1,004 µs median and 1,971 µs p95 from a synthetic key to frame submission across 32 samples. This includes zsh editing, terminal parsing and the test frame pump. It excludes physical keyboard and display delay. It was measured only for BoltTerm and must not be compared to another program's cursor replies.

The render diagnostic scrolled a 110 × 27 viewport through 240 quarter-row steps and back. In the forward pass it repainted 60 rows, with a median of 12 µs and p95 of 222 µs per frame submission. This off-screen diagnostic exercises the row layers and Core Animation transactions. It excludes the physical trackpad, window chrome and display scanout.

[Raw trial data](trials.csv) · [Workload and launch instructions](README.md) · [Alacritty release](https://github.com/alacritty/alacritty/releases/tag/v0.17.0) · [kitty release](https://github.com/kovidgoyal/kitty/releases/tag/v0.51.1)
