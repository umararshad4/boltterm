# BoltTerm 0.2.6 memory and performance

In a real 100 × 30 window receiving 12,000 mixed log lines, median peak memory fell **94.64 → 67.73 MiB**. All eight paired launches used less memory. After warmup the same stream took **5.31 → 3.18 ms**, with faster medians in all six paired windows. Results varied for plain and styled output. Startup and median cursor round trips took longer.

Measured on an Apple M1 running macOS 27.2.1 on December 27, 2026. Both builds used Blood 0.0.23. The Mac was unlocked with Low Power Mode off. Other applications were active. The standard and mixed-window tests started and ended on AC. The power source switched between AC and battery during later tests. Treat small timing differences as inconclusive. The comparison covers these two versions on one machine.

## Real windows

| Workload | 0.2.5 | 0.2.6 |
|---|---:|---:|
| Peak footprint, mixed window (MiB) | 94.64 | 67.73 |
| Maximum resident size, mixed window (MiB) | 161.81 | 135.55 |
| First mixed burst, 12k lines (ms) | 37.53 | 27.48 |
| Warm mixed burst, 12k lines (ms) | 5.31 | 3.18 |
| Warm plain burst, 100k lines (ms) | 29.55 | 31.69 |
| Warm styled burst, 40k lines (ms) | 11.12 | 10.98 |
| Standard grid ready (ms) | 29.18 | 33.62 |
| Standard plain output, 100k lines (ms) | 47.32 | 45.39 |
| Standard styled output, 40k lines (ms) | 14.78 | 16.11 |
| Idle reply (µs) | 59.42 | 72.54 |
| Rapid reply (µs) | 11.46 | 16.50 |
| Rapid reply p99 (µs) | 56.50 | 53.96 |

Values are medians except where labeled. Times end at a checked cursor reply. They exclude final display presentation. The [mixed window results](patch-026-live.csv) include eight launches per version, ordered in alternating pairs. macOS `/usr/bin/time -l` measured the terminal process. The child rechecked the grid after 200 ms. This timing varied widely. The new build completed the first burst sooner in five of eight pairs.

The [steady-state results](patch-026-steady.csv) pool 42 readings per workload and version. Each of six windows ran one discarded pass followed by seven cycles of plain, styled and mixed logs. The [standard results](patch-026-standard.csv) use the [standard protocol](README.md#what-is-measured), one discarded warmup and ten measured launches per version. Each version contributed 80 idle replies and 1,280 rapid replies. The p99 uses nearest rank. In these files Previous or old means 0.2.5 and BoltTerm or new means 0.2.6.

## Isolated measurements

Each figure below is the median of [eight runs per version](patch-026-diagnostics.txt). Synthetic screens isolate the grid and scrollback. Offscreen canvases include native graphics allocations. These figures do not predict the entire application's RAM use.

| Peak process footprint (MiB) | 0.2.5 | 0.2.6 |
|---|---:|---:|
| 24 empty 240 × 72 screens | 19.64 | 2.27 |
| 12 screens, 700 short lines each | 6.94 | 3.53 |
| 4 short histories | 13.45 | 8.26 |
| 4 plain histories | 13.53 | 11.42 |
| 4 styled histories | 22.13 | 14.48 |
| 4 mixed histories | 126.66 | 18.80 |
| 4 dense Unicode histories | 118.13 | 62.59 |
| Sparse canvas, 220 × 75 | 98.18 | 33.95 |
| Full canvas, 160 × 60 | 58.64 | 58.10 |

Each filled history had 12,000 input lines, 10,000 scrollback rows and a 120 × 30 grid. The sparse canvas drew 36 characters on each row and the full canvas drew 125. Both drew at 2× scale.

| Operation | 0.2.5 | 0.2.6 |
|---|---:|---:|
| Build 4 mixed histories (ms) | 37.15 | 15.24 |
| Decode 8 MB plain (µs) | 2853.5 | 2950.5 |
| Decode 7.6 MB styled (µs) | 12491.0 | 11902.5 |
| Mixed history, absent ASCII term (µs) | 2506.5 | 135.5 |
| Mixed history, absent Chinese term (µs) | 2335.0 | 65.0 |
| Mixed history, copy all (µs) | 1793.5 | 579.0 |
| Resize 124 → 112 columns (µs) | 238.0 | 36.0 |
| Resize 124 → 58 columns (µs) | 1609.5 | 380.5 |
| Allocations for resize to 58 columns | 20064 | 5 |
| Sparse canvas first draw (µs) | 10989.5 | 4001.0 |
| Full canvas first draw (µs) | 7066.0 | 8358.0 |
| Scroll one row, 75-row view (ns) | 20614.5 | 8677.0 |
| Synthetic key to frame submission (µs) | 447.5 | 438.0 |

Search and resize use 10,030 rows. Each run reports a median of 11 searches or 16 resizes. The synthetic key test uses 32 samples per launch. Dense Unicode reduced peak memory but increased allocation count from 80,416 to 120,424. Keep this tradeoff in mind for sustained multilingual output.

## What changed

- New screens allocate cell storage only when needed. Scrollback sizes the next row from the previous row. Compact rows store one byte per column and keep occasional non-Latin characters with their style runs. Dense text, combining sequences and edits can still use full cells.
- A complete row can stay in the ring during a resize. The fast path counts the excess rows first and drops the oldest ones before writing. Wrapped lines and splits within wide characters fall back to general reflow.
- Search skips impossible matches without building UTF-8 for every row. Copy reconstructs Unicode, including selections starting on a wide continuation. Tests cover concealed text.
- Empty rows use the pane background. Short ASCII lines use smaller images with space for the cursor and selection. Complex rows use the full canvas.
- The decoder batches complete printable CRLF lines when history is full. It handles simple RGB commands directly and falls back to incremental parsing for longer, compound or split commands.
- The desktop run exposed an intermittent Copy Last Output failure. A zsh redraw could clear a fresh OSC 133 boundary. The regression test replays the redraw at every possible two-chunk split and checks that an explicit full-screen clear still removes boundaries.

## Correctness checks

All 96 tests passed in release and AddressSanitizer builds. Each of the 16 desktop runs passed, as did the installed copy. A separate deterministic probe performed 78,000 operations across 120 screens, including edits, control sequences, Unicode, split input and resizes at widths from 4 to 320 columns. It sampled state every 17 operations. The 25,467,210-byte results matched exactly for cells, cursor state, row metadata, replies, search and copied text. Both versions in this correctness comparison included the same zsh marker fix so its intentional behavior change would not mask other differences.

## Reproduce

Run on macOS with the desktop available. The two live commands open windows, write results to new files and exit. Use the same helper binary for both versions.

```sh
export BLOOD_TOOLCHAIN=0.0.23
make check test
BLOOD_NO_VERDICT_CACHE=1 blood test --asan
make package
(cd bench && blood build --release --opt 3 -o ../build/bench)
app="$PWD/dist/BoltTerm.app/Contents/MacOS/BoltTerm"
out=$(mktemp -d)
/usr/bin/time -l "$app" --quiet --grid 100x30 -e "$PWD/build/bench" "$out/mixed" --mixed-history
"$app" --quiet --grid 100x30 -e "$PWD/build/bench" "$out/repeated" --steady
for mode in idle partial short plain styled mixed dense render full
do
  /usr/bin/time -l "$app" --memory-bench "$mode"
done
for mode in --bench --frame-bench --resize-bench --search-bench --scroll-bench
do
  "$app" "$mode"
done
```

The installed 0.2.5 binary provided the baseline for all existing commands. For the new `--memory-bench` command only, the baseline used the source at `c8d5ce5` with [memory_bench.blood](../memory_bench.blood) and its dispatch block from [main.blood](../main.blood), built with the same compiler and release options. Each run keeps all screens alive through validation. Blood's allocation counts and total allocated bytes describe work over the run. The macOS peak footprint describes the process high-water mark and includes other allocations.
