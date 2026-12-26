# BoltTerm 0.2.0 performance on Apple M1

The biggest changes were in interactive work. Across alternating runs with a small history, median time from a synthetic keystroke to frame submission fell from 959 µs to 350 µs. Searching for absent text in 10,030 styled rows went from 3.66 ms to 124 µs. Plain output through the macOS PTY remains a close race. Ghostty finished it sooner in both sets at the median.

## Interactive work

[Raw observations](interactive.txt) · [Frame workload](../frame_bench.blood) · [Search workload](../search_bench.blood) · [Desktop workflow](../journey.blood)

| Workload | Previous | 0.2.0 | Speedup |
|---|---:|---:|---:|
| Key event → zsh echo → frame submission | 959 µs | 350 µs | 2.74× |
| 8 MB plain decoder | 5.409 ms | 3.718 ms | 1.45× |
| 7.6 MB styled decoder | 17.521 ms | 14.591 ms | 1.20× |
| ASCII search miss | 971 µs | 120.5 µs | 8.06× |
| Styled ASCII search miss | 3,664.5 µs | 123.5 µs | 29.67× |
| Unicode search miss | 4,216 µs | 1,517 µs | 2.78× |
| Copy 960,720 bytes of styled ASCII | 3,174 µs | 118 µs | 26.90× |
| Copy 1,000,840 bytes of Unicode | 3,053 µs | 2,169 µs | 1.41× |

Each value is the median of four run summaries in ABBA BAAB order. The previous app is 0.1.0 at 7edd2f0. The comparison used its installed binary for the decoder and desktop test, with the new diagnostics built against the original implementation at b48d90b for frames and 951d509 for search. The optimizations are in [c5f352c](https://github.com/umararshad4/boltterm/tree/c5f352cc8a580aa653c622df1e58b197bdda4cca). All builds used Blood 0.0.23 with release optimization level 3. Fast zsh uses in-process history suggestions for small histories and the plugin’s asynchronous mode for long histories. The keyboard test includes the zsh configuration changes. Its temporary home, 32 synthetic keys and test event loop exclude the physical keyboard and display. The median of its per-run p95 values fell from 1,322.5 µs to 447 µs.

Each search run takes the median of 11 warmed queries per workload. Styled miss allocations dropped from 20,062 to zero, as measured on the Blood thread. The copy test extracts the entire visible-text history to a UTF-8 string and excludes the system clipboard. The plain and styled decoder checks omit the PTY and all drawing.

### Rendering

Each row is the median of four per-run percentiles in microseconds. Each run submits 100 frames after 12 warmups at 120 × 30 cells and 2× scale. The timer includes snapshot capture, damage detection, rasterization and Core Animation submission, excluding construction of the new terminal data and physical scanout.

| Workload | Old p50 | New p50 | Old p95 | New p95 | Old p99 | New p99 |
|---|---:|---:|---:|---:|---:|---:|
| Single-row edit | 59 | 12 | 66 | 13.5 | 77 | 15 |
| Changing counters | 1,671 | 676 | 1,979.5 | 840.5 | 2,016 | 1,022 |
| Styled log rows | 2,587.5 | 1,494.5 | 2,828.5 | 1,805.5 | 2,856 | 1,844 |
| Dense changing text | 2,429 | 1,582.5 | 2,658.5 | 1,882 | 2,674.5 | 1,908.5 |

Warmed full-screen samples fell from 3,400 Blood-thread heap allocations per 100 frames to zero. This counter excludes work outside the timed region and internal allocations in Apple frameworks. The diagnostics verify actual changed rows. The tests compare Core Graphics buffers with forced full paints and exercise every supported font size at both 1× and 2×.

## Four-terminal comparison

[Run A](desktop-a.csv) · [Run B](desktop-b.csv) · [Workloads and instructions](README.md)

The Apple M1 ran macOS 27.2.1 on AC power with Low Power Mode off. The console was unlocked and the display awake before and after each run, with no lock notification. The installed executables and temporary signed reference apps used the same launcher and workload as [the previous comparison](locked-results.md). Differences between power and display states make cross-session results unsuitable for isolating any one change.

| Terminal | Child starts (ms) | Grid ready (ms) | Burst (µs) | Burst p95 (µs) | Idle (µs) | Plain (ms) | Styled (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| BoltTerm 0.2.0 | 11.68 | 152.02 | 23.54 | 38.42 | 125.60 | 55.18 | 13.44 |
| Ghostty 1.4.0 | 181.31 | 232.22 | 51.67 | 94.58 | 203.10 | 53.87 | 15.79 |
| Alacritty 0.17.0 | 231.29 | 269.44 | 70.75 | 100.71 | 179.71 | 114.78 | 46.62 |
| kitty 0.51.1 | 414.46 | 444.85 | 1591.85 | 3603.29 | 257.98 | 99.24 | 33.26 |

Lower is faster. The five main measures are grid readiness, burst replies, idle replies, plain output and styled output. Child start is an intermediate checkpoint. Each run discards one warmup per app, then rotates launch order over eight rounds. All 64 scored launches validated a 100 × 30 grid and the final cursor replies without retries. Each terminal contributed 16 launch and output samples, 2,048 rapid replies and 128 replies after 40 ms pauses. The table uses pooled medians except for the nearest-rank burst p95. The grid-ready and output timers end at a verified terminal reply. Actual presentation and full interactive shell setup are separate.

The 8.8 MB plain stream covered 100,000 lines. BoltTerm won 5 of 16 paired rounds and needed 2.4% more time than Ghostty at the median. On the 3.36 MB styled stream of 40,000 lines, BoltTerm won 15 of 16 rounds and took 14.9% less time. The narrow margin on the plain stream can vary with other work on the Mac. These are local observations, with no universal speed claim.
