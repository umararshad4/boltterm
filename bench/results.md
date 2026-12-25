# BoltTerm 0.1.0 · Apple M1 results

Measured locally on macOS 27.2.1, arm64, with Blood 0.0.23 in release mode. Each program ran eight times in rotating order after one discarded full warmup. All 32 final trials completed at 100 × 30 cells. One earlier exploratory comparison was aborted on a reply mismatch. The final protocol waits for a confirmed 100 × 30 grid before scoring and validates replies again after settling. No final trial required a retry.

**BoltTerm reached a confirmed grid first and led rapid cursor replies.** Alacritty had the lowest median after 40 ms idle pauses. Ghostty processed both output streams fastest. The measured result only applies to the workloads below.

| Terminal | Child starts (ms) | Grid ready (ms) | Burst (µs) | Burst p95 (µs) | Idle (µs) | Plain (ms) | Styled (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| BoltTerm 0.1.0 | 9.56 | 145.35 | 28.56 | 51.29 | 356.15 | 107.96 | 44.34 |
| Ghostty 1.4.0 | 179.04 | 222.92 | 55.23 | 89.00 | 175.79 | 52.71 | 15.61 |
| Alacritty 0.17.0 | 230.78 | 258.22 | 69.13 | 105.42 | 129.54 | 115.68 | 46.65 |
| kitty 0.51.1 | 399.06 | 426.78 | 1641.96 | 3656.46 | 258.27 | 99.03 | 33.36 |

Lower is better. All values are medians except the p95 column. The plain workload is 100,000 changing rows (8,800,000 bytes). Styled output covers 40,000 changing rows (3,360,000 bytes). Individual cursor requests are pooled across the eight trials. Each terminal contributed 1,024 burst and 64 idle samples. Child start is time to the child program's main function. The launch path starts the child before setting up the AppKit window in BoltTerm. Grid ready is the more useful startup measure. None of these is a hardware key-to-photon measurement.

## Shell profiles

The installed executable's separate [profile probes](profiles.csv) produced these medians across eight measured launches per profile after warmup.

| Profile | Median to precmd | Min–max |
|---|---:|---:|
| Fast | 33.46 ms | 33.04–33.61 ms |
| Oh My Zsh | 79.04 ms | 78.48–81.86 ms |
| Personal | 746.73 ms | 744.54–801.47 ms |

Fast defers the completion registry to the first Tab and caches the zoxide hook. Personal uses the existing login configuration including Oh My Posh and Atuin on the measured machine. The shell probes do not include GUI creation. New completion caches and installed plugins affect timings.

## Verification

The release archive's synthetic AppKit test measured 1,019 µs median and 1,355 µs p95 from a synthetic key to frame submission across 32 samples. This includes zsh editing, terminal parsing and the test frame pump. It excludes physical keyboard and display delay. It was measured only for BoltTerm and must not be compared to another program's cursor replies.

[Raw trial data](trials.csv) · [Workload and launch instructions](README.md) · [Alacritty release](https://github.com/alacritty/alacritty/releases/tag/v0.17.0) · [kitty release](https://github.com/kovidgoyal/kitty/releases/tag/v0.51.1)
