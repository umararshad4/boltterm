# BoltTerm output performance on Apple M1

**The optimized BoltTerm finished both output workloads sooner than Ghostty at the median in each of two independent runs.** It used 10.0% less time for plain output and 24.1% less time for styled output across all measured rounds.

The Mac ran macOS 27.2.1 on battery. **The screen was locked during both runs.** The benchmark launched real app processes and validated their terminal responses. A locked session can change how macOS schedules work and presents frames. These figures describe processing on this machine under that condition. They do not establish visible refresh speed or a general ranking on unlocked desktops.

## Paired measurements

| Workload | BoltTerm A | Ghostty A | BoltTerm B | Ghostty B | BoltTerm wins |
|---|---:|---:|---:|---:|---:|
| 100,000 plain rows | 51.33 ms | 57.15 ms | 50.53 ms | 56.45 ms | 16 of 16 |
| 40,000 styled rows | 13.90 ms | 17.58 ms | 13.64 ms | 18.43 ms | 14 of 16 |

Each column is a median over eight launches. The slower styled samples are included. The longest styled run took 23.39 ms for BoltTerm and 19.82 ms for Ghostty. The median advantage did not extend to every trial.

## All workloads

| Terminal | Child starts (ms) | Grid ready (ms) | Burst (µs) | Burst p95 (µs) | Idle (µs) | Plain (ms) | Styled (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| BoltTerm 0.1.0 | 7.44 | 126.66 | 28.21 | 51.29 | 123.81 | 50.83 | 13.64 |
| Ghostty 1.4.0 | 166.39 | 207.34 | 62.29 | 107.00 | 207.92 | 56.45 | 17.97 |
| Alacritty 0.17.0 | 209.57 | 218.79 | 59.46 | 114.21 | 252.37 | 114.40 | 45.23 |
| kitty 0.51.1 | 362.82 | 388.27 | 1813.48 | 3954.08 | 240.69 | 98.71 | 35.33 |

Lower is faster. Each value is a median over pooled raw samples except for burst p95, which uses nearest rank. Each terminal contributed 16 launches, 2,048 rapid cursor requests and 128 requests after 40 ms pauses. The two output streams contain 8,800,000 and 3,360,000 bytes. Timing ends at the response to a cursor query after all rows have been processed. The grid-ready timer ends at the first validated 100 × 30 reply. Child start is an intermediate checkpoint.

## Reproduction and verification

The installed [Blood 0.0.23 release build](https://github.com/umararshad4/boltterm/tree/28775b89cd7bc9a8b7eef75affb8a44fbb29db65) used the same [workload](main.blood), [driver](driver.blood) and [launch options](compare.zsh) as the [earlier measurements](earlier-results.md). The measurements on this page use only the new paired runs. Comparing results from different power and display states can be misleading.

The runner discarded one warmup per app in each run, rotated the order and verified the grid dimensions before timing. All 64 measured launches completed without retries. Run `make report` to validate and summarize [run A](output-a.csv) and [run B](output-b.csv). The [instructions](README.md) cover repeating the comparison with your own installed applications.

The output path stores single-column text with bounded style runs, expands complex or edited rows into cells, and hands the renderer a stable viewport while a Blood task keeps decoding. The scrollback limit remains 10,000 rows per pane. The renderer test compares the actual Core Graphics pixels of live and snapshot grids. Physical display scanout is outside that check.
