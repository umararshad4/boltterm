# BoltTerm 0.2.5 cursor reply latency

On the changing-position workload, p99 fell from **47.29 µs to 45.71 µs** compared with 0.2.4. This is a small gain relative to launch-to-launch variation. Version 0.2.3 still had the lowest p99 at 40.54 µs. Median time improved from 18.29 µs to 17.38 µs while p95 rose from 30.79 µs to 32.67 µs.

The clearest improvement was at the extreme end of the distribution. The previous build had 167 responses over half a millisecond. The new build had none in this run. Its p99.9 was 85.13 µs, compared with 4,437.54 µs. The comparison uses the final packaged code at `1a4de52`. It excludes earlier experiments with different event handling. Power and lock state differ from the original [0.2.4 measurements](patch-024.md), so use the matched baselines below.

## Changing cursor positions

| Version | Median | p95 | p99 | p99.9 | Over 500 µs | Maximum |
|---|---:|---:|---:|---:|---:|---:|
| 0.2.3 | 17.29 | 30.25 | 40.54 | 4,175.33 | 167 | 8,480.63 |
| 0.2.4 | 18.29 | 30.79 | 47.29 | 4,437.54 | 167 | 8,423.13 |
| 0.2.5 | 17.38 | 32.67 | 45.71 | 85.13 | 0 | 379.54 |

All times are in microseconds. The over-500 column counts individual replies. Lower is better. In the [per-launch results](patch-025-variable.csv), 0.2.5 had a lower p99 than 0.2.4 in 13 of 20 paired rounds.

The [changing-position check](patch-024.md#changing-positions) ran on the same Apple M1 Mac on battery, Low Power Mode off, with the session locked and the display asleep. Each release ran 20 times in rotating order. Every launch discarded 16 warmups and checked the cursor position after writing a changing digit at 2,048 varying coordinates. Each version contributed 40,960 measured round trips. The table pools these times, using nearest-rank percentiles. The CSV reports a separate distribution per launch, in nanoseconds. These figures are for terminal protocol responses. They exclude physical display latency.

## Standard terminal workload

| Median / p99 | 0.2.3 | 0.2.4 | 0.2.5 | Ghostty 1.4.0 |
|---|---:|---:|---:|---:|
| Grid ready (ms) | 15.90 / 16.94 | 16.36 / 17.59 | 16.32 / 24.23 | 206.65 / 243.65 |
| 100,000 plain lines (ms) | 45.04 / 47.98 | 45.68 / 47.18 | 43.77 / 46.56 | 55.52 / 58.51 |
| 40,000 styled lines (ms) | 12.22 / 12.80 | 12.33 / 12.73 | 12.18 / 15.24 | 18.61 / 28.73 |
| Idle reply (µs) | 122.23 / 167.13 | 121.19 / 223.71 | 118.71 / 187.17 | 202.85 / 431.25 |
| Rapid reply (µs) | 27.50 / 56.58 | 20.88 / 54.83 | 19.75 / 55.75 | 55.58 / 157.96 |

On short bursts the median fell from 20.88 to 19.75 µs compared with 0.2.4. Their p99 rose from 54.83 to 55.75 µs. Neither this test nor the changing-position test measures keyboard-to-display latency.

The [raw comparison](patch-025-standard.csv) used the [standard workload and launch options](README.md#what-is-measured) on the same machine. The local runner rotated Previous (0.2.3), Base (0.2.4), BoltTerm (0.2.5) and Ghostty. Each app ran one discarded warmup and 10 scored rounds. Per app there are 1,280 rapid replies, 80 idle replies and 10 samples each for startup, plain output and styled output. For those last three rows p99 equals the maximum. Raw times are in nanoseconds.

## Implementation

The terminal tracks whether the active pane just answered a query. During a redraw it snapshots the visible cells and lets a Blood worker read the live PTY while AppKit submits the snapshot. The worker uses the live cursor for each answer and returns control on ordinary output, EOF or a partial write. The UI joins it before handling input. If the runtime runs the task inline, the regular foreground reader continues.

When a read would block, the worker spaces out retries by about 850 ns for up to 50 µs before polling the PTY with a 1 ms timeout. The brief active wait trades CPU time for fewer scheduler wakeups. If frame submission finishes during that poll, the UI must wait for it to return. Active query bursts check for AppKit events at 1.5 ms intervals between frames. The ordinary event cadence and the sustained-output reader are unchanged.

Tests cover private and fragmented cursor queries, cancellation, live state versus captured cells, backpressure and ordinary output after the final query.
