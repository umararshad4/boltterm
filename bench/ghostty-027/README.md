# BoltTerm 0.2.7 vs Ghostty 1.4.0

Measured December 27, 2026 on one Apple M1 Mac with 8 GiB of RAM, macOS 27.2.1, battery power and Low Power Mode off. Both were installed local apps. The benchmark was built with Blood 0.0.23 from BoltTerm v0.2.7, commit `3339334`. No app settings were changed.

**BoltTerm had the lower median time on all five standard workloads.** Ghostty was faster on the first burst of mixed Unicode output in 11 of 16 pairs. With the same workload in an already active terminal, BoltTerm was faster in all eight paired windows.

## Standard comparison

| Workload | BoltTerm | Ghostty | BoltTerm change | BoltTerm wins |
|---|---:|---:|---:|---:|
| Startup to 100 × 30 grid (ms) | 22.13 | 249.72 | −91.1% | 16/16 |
| 100,000 plain lines (ms) | 40.19 | 48.99 | −18.0% | 12/16 |
| 40,000 styled lines (ms) | 12.21 | 15.41 | −20.8% | 14/16 |
| Idle cursor reply (µs) | 67.10 | 107.48 | −37.6% | 12/16 |
| Rapid cursor reply (µs) | 15.04 | 35.40 | −57.5% | 16/16 |

Each row reports medians. Negative percentages mean BoltTerm used less time than Ghostty. A win means the median within the BoltTerm launch was lower than the matching Ghostty launch. The helper also recorded time to start the child process at 12.01 ms vs 206.14 ms.

The startup timer ends at the first verified grid reply. The helper checks the size again after 250 ms. Output timers end at verified cursor positions. These tests measure terminal processing, not when the pixels appear on the display. No human typing or AI agent sessions were measured.

## First and repeated output

| Workload | BoltTerm | Ghostty | BoltTerm change | BoltTerm wins |
|---|---:|---:|---:|---:|
| 12,000 mixed lines in a fresh window (ms) | 12.30 | 7.26 | +69.4% | 5/16 |
| 12,000 mixed lines after warmup (ms) | 2.95 | 3.97 | −25.7% | 8/8 |
| 100,000 plain lines after warmup (ms) | 31.42 | 35.26 | −10.9% | 8/8 |
| 40,000 styled lines after warmup (ms) | 10.53 | 13.90 | −24.2% | 8/8 |

The mixed stream includes color, accented Latin text, a wide Chinese character and an arrow. The first eight fresh-window pairs showed substantial variation. Eight further pairs were added in the same alternating order. All 16 are included. The slowest first burst was 121.17 ms on BoltTerm and 11.34 ms on Ghostty. Each warmed window ran one discarded cycle, then seven recorded cycles of plain, styled and mixed streams. The pooled medians use 56 measurements per app and workload.

## Cursor response

| Workload | BoltTerm | Ghostty | BoltTerm change | BoltTerm wins |
|---|---:|---:|---:|---:|
| Moving cursor, median (µs) | 9.38 | 26.08 | −64.1% | 8/8 |

| Test | Samples per app | BoltTerm p95 | Ghostty p95 | BoltTerm p99 | Ghostty p99 | BoltTerm max | Ghostty max | Over 500 µs, BoltTerm / Ghostty |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Idle | 128 | 190.13 | 278.46 | 616.88 | 692.00 | 9744.21 | 2361.71 | 2 / 3 |
| Rapid | 2,048 | 33.25 | 85.25 | 59.25 | 145.17 | 537.67 | 489.33 | 1 / 0 |
| Moving | 16,384 | 33.54 | 54.25 | 64.58 | 92.17 | 3075.83 | 723.50 | 4 / 1 |

All latency values above are in microseconds. Percentiles use nearest rank across all samples. The standard test took eight idle readings per window after 40 ms pauses. It measured 128 rapid requests after 16 warmups per window. The separate moving-cursor test checked 2,048 positions per launch after 16 warmups in each of eight windows. BoltTerm had lower p99 latency in all three cases. Its single slowest response was longer in all three. Maxima and idle p99 are particularly sensitive to background activity.

## Process memory

| Workload | BoltTerm | Ghostty | BoltTerm change | BoltTerm wins |
|---|---:|---:|---:|---:|
| Repeated output, peak footprint (MiB) | 69.78 | 118.51 | −41.1% | 8/8 |
| First mixed burst, peak footprint (MiB) | 64.50 | 79.92 | −19.3% | 16/16 |
| Moving cursor, peak footprint (MiB) | 60.34 | 71.01 | −15.0% | 8/8 |
| Repeated output, maximum RSS (MiB) | 141.14 | 165.70 | −14.8% | 8/8 |
| First mixed burst, maximum RSS (MiB) | 133.79 | 127.22 | +5.2% | 0/16 |
| Moving cursor, maximum RSS (MiB) | 128.56 | 115.88 | +10.9% | 0/8 |

The table compares medians of high-water marks from macOS `/usr/bin/time -l` for the terminal processes. Physical footprint and maximum resident set size (RSS) use different accounting. Ghostty had the lower RSS for the first mixed burst and moving cursor. The measurements include app initialization and may reflect different scrollback capacities, fonts and graphics pipelines. They do not account for all GPU or system-wide memory.

## Protocol and raw data

- Each pair launched one fresh window per app with alternating order. There were 48 scored launches per app. Each ran the same native helper directly, with shell startup excluded. One unscored BoltTerm warmup returned an idle reply mismatch. The warmup passed on the single retry. All 96 scored launches passed on their first attempt. No valid observations were dropped.
- [Standard samples](standard.csv), [warmed output](steady.csv), [moving cursor](positions.csv), [first mixed bursts](mixed-history.csv), [process memory](memory.csv), [launch order](order.txt) and [power and load](state.log). Raw times use nanoseconds. Memory values use bytes.
- The helper was compiled from the versioned [Blood source](https://github.com/umararshad4/boltterm/tree/v0.2.7/bench). The app arguments follow [compare.zsh](https://github.com/umararshad4/boltterm/blob/v0.2.7/bench/compare.zsh) with only the two requested applications. BoltTerm used the installed executable with `--grid 100x30 --quiet -e`. Ghostty used `--config-default-files=false --window-width=100 --window-height=30 --shell-integration=none --window-save-state=never --quit-after-last-window-closed=true --confirm-close-surface=false -e`. Other rendering defaults remained in effect.
- The results describe this machine and session. They should not be used to rank other configurations or predict keyboard-to-display latency.
