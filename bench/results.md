# BoltTerm 0.2.0 performance on Apple M1

Across alternating runs with a small history, median time from a synthetic keystroke to frame submission fell from 981.5 µs to 391.5 µs. Searching for absent text in 10,030 styled rows fell from 3,688.5 µs to 122 µs. The installed build had the lowest median time on all five workloads on this M1. For 100,000 plain lines BoltTerm took 48.23 ms and Ghostty took 54.29 ms. For 40,000 styled lines they took 11.88 ms and 15.27 ms. Plain output varied enough for the order to change between comparisons.

## Interactive work

[Raw observations](interactive.txt) · [Frame workload](../frame_bench.blood) · [Search workload](../search_bench.blood) · [Desktop workflow](../journey.blood)

| Workload | Previous | 0.2.0 | Speedup |
|---|---:|---:|---:|
| Key event → zsh echo → frame submission | 981.5 µs | 391.5 µs | 2.51× |
| 8 MB plain decoder | 4,690.5 µs | 3,583 µs | 1.31× |
| 7.6 MB styled decoder | 16,510 µs | 14,288.5 µs | 1.16× |
| ASCII search miss | 960 µs | 121 µs | 7.93× |
| Styled ASCII search miss | 3,688.5 µs | 122 µs | 30.23× |
| Unicode search miss | 4,397 µs | 1,550.5 µs | 2.84× |
| Copy 960,720 bytes of styled ASCII | 3,201.5 µs | 118 µs | 27.13× |
| Copy 1,000,840 bytes of Unicode | 3,143.5 µs | 2,162.5 µs | 1.45× |

Each value is the median of four run summaries in ABBA ABBA order. The previous app is 0.1.0 at 7edd2f0. The comparison used its installed binary for the decoder and desktop test, with the new diagnostics built against the original implementation at b48d90b for frames and 951d509 for search. The optimizations are in [0d6e43a](https://github.com/umararshad4/boltterm/tree/0d6e43af6cf8efd9a9394802463908656924bd87). All builds used Blood 0.0.23 with release optimization level 3. Fast zsh uses in-process history suggestions for small histories and the plugin’s asynchronous mode for long histories. The keyboard test includes the zsh configuration changes. Its temporary home, 32 synthetic keys and test event loop exclude the physical keyboard and display. The median of its per-run p95 values fell from 1,401 µs to 529 µs.

Each search run takes the median of 11 warmed queries per workload. Styled miss allocations dropped from 20,062 to zero, as measured on the Blood thread. The copy test extracts the entire visible-text history to a UTF-8 string and excludes the system clipboard. The plain and styled decoder checks omit the PTY and all drawing.

### Rendering

Each row is the median of four per-run percentiles in microseconds. Each run submits 100 frames after 12 warmups at 120 × 30 cells and 2× scale. The timer includes snapshot capture, damage detection, rasterization and Core Animation submission, excluding construction of the new terminal data and physical scanout.

| Workload | Old p50 | New p50 | Old p95 | New p95 | Old p99 | New p99 |
|---|---:|---:|---:|---:|---:|---:|
| Single-row edit | 59.5 | 12 | 67 | 13 | 76.5 | 18.5 |
| Changing counters | 1,672 | 677 | 2,133 | 1,033.5 | 2,241.5 | 1,119.5 |
| Styled log rows | 2,602.5 | 1,538.5 | 3,078.5 | 2,081.5 | 3,215.5 | 2,382 |
| Dense changing text | 2,435 | 1,673 | 2,864 | 2,297.5 | 4,689.5 | 2,368.5 |

Warmed full-screen samples fell from 3,400 Blood-thread heap allocations per 100 frames to zero. This counter excludes work outside the timed region and internal allocations in Apple frameworks. The diagnostics verify actual changed rows. The tests compare Core Graphics buffers with forced full paints and exercise every supported font size at both 1× and 2×.

## Four-terminal comparison

[Run A](desktop-a.csv) · [Run B](desktop-b.csv) · [Workloads and instructions](README.md)

The Apple M1 ran macOS 27.2.1 on AC power with Low Power Mode off. The console was unlocked and the display awake before and after each run, with no lock notification. The installed executables and temporary signed reference apps used the same launcher and workload as [the previous comparison](locked-results.md). Differences between power and display states make cross-session results unsuitable for isolating any one change.

| Terminal | Child starts (ms) | Grid ready (ms) | Burst (µs) | Burst p95 (µs) | Idle (µs) | Plain (ms) | Styled (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| BoltTerm 0.2.0 | 11.60 | 154.94 | 24.38 | 44.63 | 110.40 | 48.23 | 11.88 |
| Ghostty 1.4.0 | 188.35 | 235.74 | 52.96 | 100.29 | 182.75 | 54.29 | 15.27 |
| Alacritty 0.17.0 | 234.71 | 270.95 | 57.92 | 85.75 | 153.85 | 113.69 | 47.43 |
| kitty 0.51.1 | 420.74 | 451.80 | 1455.94 | 3591.08 | 224.44 | 96.78 | 34.50 |

Lower is faster. The five main measures are grid readiness, burst replies, idle replies, plain output and styled output. Child start is an intermediate checkpoint. Each run discards one warmup per app, then rotates launch order over eight rounds. All 64 scored launches validated a 100 × 30 grid and the final cursor replies without retries. Each terminal contributed 16 launch and output samples, 2,048 rapid replies and 128 replies after 40 ms pauses. The table uses pooled medians except for the nearest-rank burst p95. The grid-ready and output timers end at a verified terminal reply. Actual presentation and full interactive shell setup are separate.

The 8.8 MB plain stream covered 100,000 lines. BoltTerm won 12 of 16 paired rounds and took 11.2% less time than Ghostty at the median. On the 3.36 MB styled stream of 40,000 lines, BoltTerm won 16 of 16 rounds and took 22.2% less time.

### Repeatability

An [earlier pre-review comparison](https://github.com/umararshad4/boltterm/blob/8784d6f9ba7b3f6d5fef619d909cfc20dab28e06/bench/results.md) on the same Mac gave Ghostty the plain-output lead at 53.87 ms compared with 55.18 ms. The last two changes corrected settings persistence and mouse event routing. The reason for the change in plain-text timing remains unknown. The most robust differences were in interactive latency, rendering and search.
