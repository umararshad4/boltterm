# BoltTerm 0.2.4 cursor reply latency

The median rapid cursor reply took **18.92 µs**, down 29.6% from 26.88 µs in 0.2.3. The new build had the lower median in 9 of 10 rounds against each of 0.2.1, 0.2.2 and 0.2.3. It led Ghostty in all 10 rounds. A reply measures a round trip through the PTY and parser. Visible typing latency also includes rendering and display time.

## Rapid queries

Times are in microseconds. Lower is better.

| Version | Median | p95 | p99 | Slowest |
|---|---:|---:|---:|---:|
| 0.2.1 | 24.08 | 36.17 | 51.46 | 187.08 |
| 0.2.2 | 24.63 | 37.42 | 52.08 | 195.63 |
| 0.2.3 | 26.88 | 39.88 | 80.92 | 385.00 |
| 0.2.4 | 18.92 | 40.88 | 61.00 | 862.50 |
| Ghostty 1.4.0 | 51.67 | 97.29 | 145.42 | 262.67 |

Compared with 0.2.3, p99 improved by 24.6%, p95 rose by 1 µs and the slowest individual response rose to 862.5 µs. Results depend on scheduling, and the gain varies with the request pattern.

The [reader](../panes.blood) used to go back through the event loop between nearly every small request. After a complete response it now tries up to 24 nonblocking reads for the next request. The focused pane has a 350 µs budget for consecutive replies, checked between reads. A background pane, an empty initial read or a blocked write does not trigger these retries. The [parser](../csi.blood) writes the row and column into its existing response buffer. Tests cover private and origin-relative reports, fragmented requests, output after a query and blocked writes behind queued keystrokes.

## Whole-app measurements

| Median | 0.2.1 | 0.2.2 | 0.2.3 | 0.2.4 | Ghostty 1.4.0 |
|---|---:|---:|---:|---:|---:|
| Grid ready (ms) | 151.92 | 155.21 | 20.18 | 20.21 | 232.51 |
| 100,000 plain lines (ms) | 53.55 | 54.29 | 46.19 | 43.44 | 54.24 |
| 40,000 styled lines (ms) | 13.59 | 13.04 | 11.76 | 12.10 | 15.82 |
| Idle reply (µs) | 112.25 | 102.06 | 95.02 | 83.94 | 190.65 |
| Rapid reply (µs) | 24.08 | 24.63 | 26.88 | 18.92 | 51.67 |

[Run A](patch-024-a.csv) and [run B](patch-024-b.csv) used an unlocked M1 Mac on AC power with Low Power Mode off. Both used the same [workload](main.blood), [driver](driver.blood) and [launch options](compare.zsh). Each run discarded one warmup per app and rotated five builds for five rounds. The runner used Previous (0.2.1), Stable (0.2.2), Base (0.2.3), BoltTerm (0.2.4 at `1e67da0`) and Ghostty. The four BoltTerm entries used the same arguments. All 50 measured launches validated the grid and cursor positions without retries. The CSVs contain nanoseconds.

Each app produced 1,280 timed rapid replies across 10 launches. Each launch checked 16 warmup requests before the 128 timed requests. The test writes a changing digit at row 2, column 1, requests the cursor position and checks for row 2, column 2. Statistics pool individual samples and use nearest-rank percentiles. Wins compare the medians within paired rounds. The idle workload has 80 samples per app. The launch and stream medians each have 10.

## Changing positions

In a separate [longer check](patch-024-variable.csv), the median fell from 17.83 to 17.08 µs. The slower end of the distribution regressed, with p95 moving from 32.92 to 33.25 µs and p99 from 57.42 to 64.71 µs. The small median change is within the variation among individual launches.

This check used 20 launches per version in three sets of 8, 6 and 6. The last two sets also ran development variants, excluded here. Each launch issued 2,064 requests, discarded the first 16 and validated the remaining 2,048. At zero-based iteration i, it moved to row `i % 28 + 1` and column `i % 95 + 1`, wrote one digit and checked that the reply reported that row and the next column. The figures pool 40,960 timed samples per version. The CSV lists per-launch statistics in nanoseconds.
