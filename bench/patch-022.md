# BoltTerm 0.2.2 performance notes

The largest gains came from skipping idle panes, returning large shell replies to the UI sooner and moving fewer layers during scrolling. Whole-app launch and plain output still need work. All tests used the same Apple M1 with Blood 0.0.23.

## Interactive work

Each cell is in microseconds. Lower is better. Old is 0.2.1 and new is 0.2.2.

| Workload | Old p50 | New p50 | Old p95 | New p95 | Old p99 | New p99 |
|---|---:|---:|---:|---:|---:|---:|
| One active endpoint | 0.583 | 0.583 | 0.625 | 0.625 | 0.709 | 0.688 |
| One active, seven idle | 2.292 | 0.917 | 2.376 | 0.917 | 2.438 | 0.959 |
| One active, 23 idle | 6 | 0.958 | 6.188 | 1 | 6.438 | 1.042 |
| One active, 47 idle | 11.896 | 1 | 12.125 | 1.042 | 12.75 | 1.105 |
| 24 KiB PTY response | 1,815 | 394 | 2,038.5 | 449 | 2,060.5 | 467 |
| 64 KiB PTY response | 3,414.5 | 960.5 | 3,637 | 1,045 | 3,702.5 | 1,084 |
| One-line scroll, 30 rows | 23.146 | 15.042 | 25.146 | 18.167 | 27.292 | 21.271 |
| One-line scroll, 75 rows | 31.771 | 16.042 | 35.334 | 21.104 | 44.459 | 32 |
| Quarter-line scroll, 75 rows | 0.834 | 0.875 | 30.75 | 16.167 | 32.771 | 17.958 |
| Single-row edit | 12 | 8 | 13.5 | 9.5 | 15 | 12 |
| Changing counters | 667 | 455.5 | 700 | 487.5 | 720.5 | 500 |
| Styled logs | 1,386.5 | 1,393 | 1,460 | 1,436.5 | 1,487.5 | 1,489.5 |
| Dense text | 1,464.5 | 1,461 | 1,519.5 | 1,514.5 | 1,583.5 | 1,540 |

- **Sessions** use the desktop dispatcher with one readable socket and the remaining sockets idle. One active endpoint with 47 idle endpoints took 1.00 µs instead of 11.90 µs. A single endpoint was unchanged. This isolates dispatch cost without running 48 shells.
- **Shell replies** time a real zsh PTY from a one-byte request through the final read and decode, before drawing. The continuous reader now returns after its brief retries instead of waiting another millisecond. The 24 KiB and 64 KiB tests improved by 4.61× and 3.55×. Small replies changed little. The 4 KiB median rose from 91 to 93 µs.
- **Scrolling** includes rasterization and layer submission at 120 columns and 2× scale. A full line in the tall viewport takes about half the time. Most quarter-line steps move an existing layer. Their median rose by 41 ns while p95 dropped by 47%. These offscreen tests exclude physical presentation.
- **History** uses 10,030 rows and 11 measured iterations per run. A missing Chinese query in mixed-script text fell from 2,966.5 to 1,335.5 µs. Copying 1,000,840 bytes of mixed UTF-8 fell from 2,173.5 to 1,330 µs. An ASCII miss on the Unicode fixture improved only 2%.
- **Other workloads** were mixed. Decoding 8 MB of ASCII took 2.57 ms versus 2.82 ms. Narrowing a full history from 124 to 112 columns took 223 µs versus 268.5 µs, but narrowing to 58 columns took 1,241.5 µs versus 1,183.5 µs. Synthetic key to frame submission was nearly unchanged at 418 µs versus 421.5 µs.

[Run summaries](patch-022-interactive.txt) contain four runs per build in ABBA BAAB order, A being 0.2.1. Values above are medians of the four per-run statistics. The original 0.2.1 binary ran the existing frame, decoder, resize and desktop checks. For the expanded session, scroll, history and burst tests, we built the 0.2.1 source at `d1d07e6` with the new measurement routines and command flags. The new binary came from the 0.2.2 package at `7e3d1c2`. See the [commands and timer boundaries](README.md#other-checks).

## Whole-app comparison with the display asleep

The Mac stayed locked on AC power with Low Power Mode off. These results cover startup and validated responses while the display was asleep. They cannot establish unlocked animation smoothness or input-to-photon latency.

| Workload | 0.2.1 median / p95 | 0.2.2 median / p95 | Ghostty 1.4.0 median / p95 | Wins vs 0.2.1 | Wins vs Ghostty |
|---|---:|---:|---:|---:|---:|
| Grid ready (ms) | 130.09 / 134.28 | 133.32 / 138.96 | 206.94 / 229.46 | 3/24 | 24/24 |
| Rapid cursor reply (µs) | 31.29 / 56.38 | 31.25 / 52.00 | 63.73 / 114.17 | 13/24 | 23/24 |
| Idle cursor reply (µs) | 143.21 / 186.92 | 143.17 / 200.58 | 224.85 / 331.17 | 12/24 | 23/24 |
| 100,000 plain lines (ms) | 49.89 / 54.04 | 54.27 / 56.64 | 55.91 / 62.17 | 10/24 | 20/24 |
| 40,000 styled lines (ms) | 12.87 / 13.35 | 12.48 / 14.80 | 17.34 / 18.30 | 15/24 | 24/24 |

[Run A](patch-022-a.csv) and [run B](patch-022-b.csv) each have one discarded warmup per app followed by 12 rounds in rotating order. The three entries are Previous (0.2.1), BoltTerm (0.2.2) and Ghostty (1.4.0). Both BoltTerm versions used the same launch arguments. The three-way runner used the [existing launch flags](compare.zsh), [driver](driver.blood) and [workload](main.blood). All 72 measured trials passed without a retry. CSV times are nanoseconds. Each terminal contributed 24 startup and stream samples, 192 idle replies and 3,072 rapid replies. The table pools samples for medians and nearest-rank p95. Wins count paired rounds in which 0.2.2 had the lower median.

Startup took 3.23 ms longer than 0.2.1. The pooled plain stream took 8.8% longer, with a small lead over Ghostty. The plain-stream gap between BoltTerm builds varied from 5.01 ms in run A to 0.19 ms in run B. A separate [eight-round control](patch-022-control.csv) measured 49.82 ms on 0.2.1 and 50.06 ms on 0.2.2. Restoring the old reader wait (Wait) gave 49.82 ms, and disabling shared blank backgrounds (Paint) gave 51.50 ms. Neither control identified a consistent cause. The control is excluded from the three-way table.
