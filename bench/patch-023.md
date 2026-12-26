# BoltTerm 0.2.3 startup and sustained output

## What changed

- The PTY, terminal grid and parser start working while AppKit constructs the window. The worker owns the first pane until the UI takes it back. The main thread never waits for shell output during window construction. Initial header and footer canvases are reused, and menu creation runs after first paint and before event dispatch.
- The sustained reader passes up to 192 KiB per packet. It checks a 950 µs delivery target every 16 reads. Six queued packets provide about 1.1 MiB of headroom. A continuous single-pane transfer can wait up to 1 ms for more data after handing over at least 96 KiB. A partial packet is handed over first.
- The foreground single-pane reader requests interactive scheduling priority for each active slice. It releases the request on exit, including cancellation. There are no changes to shell profiles, terminal modes or machine-wide settings.

## Results on the M1

In 16 rounds per application, both target medians were lower than in 0.2.1 and 0.2.2. Compared with 0.2.2, the terminal answered the first grid query 87.6% sooner and completed the plain stream 15.6% sooner. The separately measured first frame with text improved by 5.0%.

Times are **median / p95 / p99**. Lower is better.

| Workload | 0.2.1 | 0.2.2 | 0.2.3 | Ghostty 1.4.0 |
|---|---:|---:|---:|---:|
| Grid ready (ms) | 153.17 / 161.76 / 161.76 | 157.14 / 168.93 / 168.93 | 19.48 / 25.59 / 25.59 | 235.34 / 293.74 / 293.74 |
| 100,000 plain lines (ms) | 52.95 / 56.61 / 56.61 | 53.64 / 66.27 / 66.27 | 45.25 / 55.41 / 55.41 | 52.58 / 59.73 / 59.73 |
| 40,000 styled lines (ms) | 12.97 / 15.58 / 15.58 | 13.20 / 19.85 / 19.85 | 12.25 / 16.64 / 16.64 | 14.95 / 17.74 / 17.74 |
| Idle reply (µs) | 103.67 / 175.17 / 353.92 | 102.63 / 161.21 / 206.92 | 94.75 / 194.88 / 1190.63 | 173.21 / 378.92 / 756.13 |
| Rapid reply (µs) | 23.75 / 38.13 / 60.13 | 26.13 / 40.79 / 66.08 | 27.94 / 43.54 / 86.75 | 55.50 / 99.04 / 143.92 |

The 0.2.3 grid was ready first in all 16 rounds. For plain output it finished ahead of 0.2.1 in 12 rounds and ahead of both 0.2.2 and Ghostty in 13 rounds each. Its two plain-stream medians were 46.10 and 43.73 ms. The raw stream varied between rounds.

**Tradeoffs.** The rapid reply median increased by 1.81 µs compared with 0.2.2. Idle replies had a lower median but a slower tail, with p99 reaching 1.19 ms. In [six alternating pairs of PTY tests](patch-023-replies.txt), the median of the per-run medians for 24 KiB replies went from 416 to 423 µs and 64 KiB went from 952 to 978 µs. Small 128 B to 12 KiB replies had unchanged medians.

## First frame and launch timing

An early response tells a terminal program that it can proceed. It does not mean a window has appeared. We timed a separate set of 24 launches per build with a 100 × 30 grid and a clean zsh printing a marker. The clock started on entry to the desktop routine before spawning the shell. The two endpoints are the return from window presentation and completion of the first frame submission. Every run checked that the visible grid held the marker. Timings exclude process launch, display scanout and physical input latency.

| BoltTerm | Window submitted, median | First frame with text, median | First frame p95 | First frame range |
|---|---:|---:|---:|---:|
| 0.2.1 | 143.08 ms | 159.66 ms | 172.04 ms | 147.93–190.58 ms |
| 0.2.2 | 148.54 ms | 161.97 ms | 170.85 ms | 142.80–177.86 ms |
| 0.2.3 | 140.65 ms | 153.84 ms | 160.13 ms | 134.74–182.38 ms |

The [instrumented runs](patch-023-frames.txt) list the build, presentation and frame times in microseconds, then the marker check. The labels prior, old and exact correspond to 0.2.1, 0.2.2 and 0.2.3. Six initial measurements per build were followed by 18 more to check variation. Each group used all six launch orders. These results are separate from the packaged launch figures.

## Measurement conditions

[Run A](patch-023-a.csv) and [run B](patch-023-b.csv) used Apple M1, AC power, Low Power Mode off, unlocked at the start and end of each run with the display awake. Earlier development trials that crossed a screen lock were excluded. Both final runs used Blood 0.0.23 release builds with optimization level 3. The packaged builds correspond to `d1d07e6`, `53ff043` and `c29235f` (Previous, Stable and BoltTerm).

Each pass used one discarded warmup per app and eight rounds, rotating Previous, Stable, BoltTerm and Ghostty. All 64 scored trials passed without retries. The [driver](driver.blood), [workload](main.blood) and [launch arguments](compare.zsh) were unchanged. The local runner replaced the Alacritty and kitty slots with the two older BoltTerm builds using the same BoltTerm flags. CSV times are in nanoseconds. Statistics pool all individual samples with nearest-rank percentiles. Per app there are 16 launch and stream samples, 128 idle replies and 2,048 rapid replies. With 16 samples p95 and p99 both equal the maximum. See [timer boundaries](README.md#what-is-measured).
