# BoltTerm 0.2.1 performance notes

On the M1 test Mac the largest improvements were in short redraws from interactive programs and resizing a full scrollback buffer. Launch and bulk output times were close to 0.2.0, with a small startup regression.

## Short replies and frame rendering

| Workload | Old p50 | New p50 | Old p95 | New p95 | Old p99 | New p99 |
|---|---:|---:|---:|---:|---:|---:|
| 128 B reply | 13.5 | 13 | 19.5 | 18.5 | 23.5 | 25 |
| 768 B reply | 1,178 | 27 | 1,193 | 33 | 1,200.5 | 40.5 |
| 4 KiB reply | 1,323 | 91 | 1,436 | 114 | 1,477.5 | 128 |
| 12 KiB reply | 1,643.5 | 191 | 1,834 | 265 | 1,904.5 | 289.5 |
| Single-row edit | 15 | 11 | 17.5 | 13 | 25 | 18 |
| Changing counters | 682 | 670.5 | 1,076 | 1,028.5 | 1,139 | 1,122 |
| Styled logs | 1,526 | 1,392.5 | 2,091.5 | 1,841 | 2,190.5 | 1,946 |
| Dense text | 1,660 | 1,448.5 | 2,252 | 1,896 | 2,368 | 2,038 |

Times in microseconds, lower is better. Old is 0.2.0 and new is 0.2.1. Each cell is the median of four run-level percentiles in ABBA ABBA order. [Individual run summaries](patch-interaction.txt).

- **Replies** use a real pseudo-terminal and a disposable zsh child. The timer starts before sending one input byte and ends after the complete response has been decoded and the read loop returns. The payload size excludes four control bytes. Each size has 100 measured exchanges after warmup. This test excludes rendering and screen presentation. The speedup at 768 B comes mostly from eliminating a timed wait for more output. A 128 B reply did not incur that wait.
- **Frames** include viewport capture, comparison, rasterization and Core Animation submission. Each scenario measures 100 frames at 120 × 30 and 2× scale. The tests check changed rows. These timings omit physical display latency.

## Resizing 10,000 rows of history

| Width change | Old median | New median | Old allocations | New allocations |
|---|---:|---:|---:|---:|
| 124 → 112 columns | 3,955 µs | 188 µs | 10,066 | 4 |
| 124 → 58 columns | 4,920 µs | 1,238.5 µs | 20,097 | 20,064 |

The [resize diagnostic](../resize_bench.blood) builds a fresh full history for each sample, resizes the grid and checks its tail text and cursor. The table takes the median of four 16-sample medians. Allocation counters cover only the measured reflow and use the last sample of each run. Moving intact rows avoids rebuilding their character arrays. Narrowing to 58 columns splits the lines and still allocates storage for new row fragments. Window layout, PTY I/O and rendering are timed separately.

For a fair baseline, the two new diagnostic commands were built against the v0.2.0 source with only [the PTY probe](../burst_bench.blood), the resize probe and CLI dispatch added. Frame runs used the actual packaged executables. The decoder-only timings in the raw log follow the PTY test, so CPU warmup differs between builds. They do not predict end-to-end throughput.

## Head-to-head on the installed build

[Raw data for 12 rotating rounds](patch-desktop.csv) · [Test harness](main.blood) · [Method](README.md)

| Workload | 0.2.0 median | 0.2.1 median | Ghostty median | 0.2.1 p95 | 0.2.1 wins vs Ghostty |
|---|---:|---:|---:|---:|---:|
| Grid ready (ms) | 149.47 | 154.63 | 232.04 | 168.20 | 12/12 |
| Rapid replies (µs) | 25.65 | 26.04 | 52.13 | 46.08 | 12/12 |
| After idle (µs) | 97.46 | 100.79 | 176.52 | 187.83 | 10/12 |
| Plain lines (ms) | 53.81 | 52.92 | 52.56 | 56.68 | 4/12 |
| Styled lines (ms) | 13.37 | 13.34 | 15.65 | 16.42 | 11/12 |

The comparison ran on an unlocked Apple M1 with macOS 27.2.1, AC power and Low Power Mode off. It used Blood 0.0.23, Ghostty 1.4.0 and [the 0.2.1 code](https://github.com/umararshad4/boltterm/tree/98ecd95ad928b21012fff49912b82cc4abf09d03). The CSV identifies 0.2.0 as `Previous` and 0.2.1 as `BoltTerm`. One warmup per program was discarded. Each app went first four times. The launcher rotated these three executables using the existing grid, flags and workloads. All 36 measured launches passed their cursor and size checks with no retry.

Per app there were 12 grid and output samples, 1,536 rapid requests and 96 requests after 40 ms idle intervals. The table pools individual observations for the median and nearest-rank p95. Round wins compare that round’s medians. For 12 observations p95 is the maximum. A cursor response verifies terminal processing. It does not time keyboard hardware or monitor scanout.

0.2.1 took about 5 ms longer to reach the grid than 0.2.0. Ghostty completed the 100,000 plain lines 0.36 ms sooner at the median. For 40,000 styled lines 0.2.1 took 2.31 ms less than Ghostty. Bulk measurements varied under competing workloads. Two earlier development runs ([set A](patch-stress-a.csv) and [set B](patch-stress-b.csv)) before the final snapshot optimization, under higher system load, showed a different ordering, so the differences do not establish a universal ranking.

## Run the diagnostics

```sh
make
build/boltterm --burst-bench
build/boltterm --resize-bench
build/boltterm --frame-bench
build/boltterm --bench
```
