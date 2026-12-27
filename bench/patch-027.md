# BoltTerm 0.2.7 latency and rendering

The clearest gains were in rendering and plain-text decoding. Compared with 0.2.6, the first full-canvas draw took **93.2% less time for repeated rows** and **6.0% less for distinct rows**. Processing 8 MB of plain ASCII took 27.1% less time in isolation. The same improvement was smaller in a live terminal, where the process also has to move bytes through a PTY and update the window.

These are measurements on one unlocked Apple M1 running macOS 27.2.1, December 27, 2026. The measured blocks started and ended on AC power with Low Power Mode off at the start. Other applications remained active. Values are medians unless labeled, and lower is better. Percent changes compare 0.2.7 with the named baseline using unrounded measurements.

## Live windows

| Measurement | 0.2.5 | 0.2.6 | 0.2.7 | vs 0.2.5 | vs 0.2.6 |
|---|---:|---:|---:|---:|---:|
| Grid ready (ms) | 18.706 | 17.778 | 18.029 | −3.6% | +1.4% |
| Idle reply (µs) | 79.688 | 72.791 | 75.125 | −5.7% | +3.2% |
| Rapid reply (µs) | 19.000 | 18.958 | 19.416 | +2.2% | +2.4% |
| Rapid reply p95 (µs) | 51.084 | 45.291 | 44.542 | −12.8% | −1.7% |
| Rapid reply p99 (µs) | 135.750 | 87.708 | 95.125 | −29.9% | +8.5% |
| Plain · 100k lines (ms) | 42.957 | 42.479 | 43.337 | +0.9% | +2.0% |
| Styled · 40k lines (ms) | 12.221 | 11.948 | 12.002 | −1.8% | +0.5% |
| Warm plain · 100k lines (ms) | 31.958 | 32.574 | 31.052 | −2.8% | −4.7% |
| Warm styled · 40k lines (ms) | 10.444 | 10.054 | 10.065 | −3.6% | +0.1% |
| Warm mixed · 12k lines (ms) | 5.065 | 3.119 | 3.097 | −38.8% | −0.7% |

The five targets from [the preceding comparison](patch-026.md) were grid readiness, idle replies, rapid replies, warmed plain output and full-canvas rendering. Compared with 0.2.5, four of the five point estimates improved. A short rapid reply took an additional 0.416 µs at the median. Compared with 0.2.6, the grid, idle reply and short rapid reply medians also took longer. The two 18-launch blocks disagreed about the direction of the startup and idle changes relative to 0.2.6. The grid medians for 0.2.6 and 0.2.7 were 22.95 and 20.55 ms in the first block, then 16.43 and 17.08 ms in the second. Small differences are inconclusive.

## Cursor latency in longer exchanges

| Measurement | 0.2.5 | 0.2.6 | 0.2.7 | vs 0.2.5 | vs 0.2.6 |
|---|---:|---:|---:|---:|---:|
| Moving cursor · p50 (µs) | 7.334 | 7.167 | 6.833 | −6.8% | −4.7% |
| Moving cursor · p95 (µs) | 23.583 | 35.000 | 23.750 | +0.7% | −32.1% |
| Moving cursor · p99 (µs) | 37.917 | 87.625 | 57.375 | +51.3% | −34.5% |
| Moving cursor · p99.9 (µs) | 77.625 | 775.958 | 119.875 | +54.4% | −84.6% |
| Moving cursor · max (µs) | 528.459 | 1449.791 | 5907.958 | +1018.0% | +307.5% |
| Idle reply p95 (µs) | 178.875 | 182.709 | 175.459 | −1.9% | −4.0% |
| Idle reply p99 (µs) | 229.708 | 394.792 | 495.042 | +115.5% | +25.4% |

The [changing-position workload](patch-027-positions.csv) uses the same coordinates as the [0.2.5 test](patch-025.md#changing-cursor-positions). Each of 12 launches discarded 16 warmups and checked 2,048 replies at changing coordinates. The table pools 24,576 readings per version. The per-launch file records nanoseconds. Request strings and expected positions are generated outside the timer. The final two rows in this table come from the separate idle workload above.

The sustained median improved against both versions, while the 0.2.5 p99 was still lower. Responses above 500 µs occurred once in 0.2.5, 45 times in 0.2.6 and three times in 0.2.7. The largest single stall in the new build was 5.91 ms. These measurements do not establish a universal responsiveness improvement.

## Isolated rendering, decoding and memory

| Measurement | 0.2.5 | 0.2.6 | 0.2.7 | vs 0.2.5 | vs 0.2.6 |
|---|---:|---:|---:|---:|---:|
| Full canvas · repeated (ms) | 6.340 | 6.418 | 0.434 | −93.2% | −93.2% |
| Full canvas · distinct (ms) | 6.354 | 6.346 | 5.963 | −6.2% | −6.0% |
| Sparse canvas · repeated (ms) | 9.599 | 3.454 | 0.364 | −96.2% | −89.4% |
| Plain decoder · 8 MB (ms) | 2.514 | 2.354 | 1.716 | −31.8% | −27.1% |
| Styled decoder · 7.6 MB (ms) | 11.306 | 10.847 | 10.814 | −4.4% | −0.3% |
| Repeated rows · peak (MiB) | 58.610 | 58.079 | 6.790 | −88.4% | −88.3% |
| Distinct rows · peak (MiB) | 58.594 | 58.071 | 54.516 | −7.0% | −6.1% |
| 4 mixed histories · peak (MiB) | 126.626 | 18.797 | 18.688 | −85.2% | −0.6% |
| 4 dense histories · peak (MiB) | 118.079 | 62.610 | 62.485 | −47.1% | −0.2% |

## How to read the results

All three versions ran on the same Apple M1 with Blood 0.0.23. Each group changed the order of the versions to spread out background work. The raw files call 0.2.5 `old`, 0.2.6 `prev` and 0.2.7 `new`. Earlier measurements in [0.2.6](patch-026.md) were collected under different load and power conditions.

- [Standard terminal runs](patch-027-standard.csv) used the unchanged [Blood driver](driver.blood) and [workload](main.blood) in real 100 × 30 windows. We ran two blocks with different starting orders, each with one discarded warmup and 18 scored launches per version. Rounds 1–18 are the first block and 19–36 the second. The tables include all 36 runs per version. Each launch contributed eight idle cursor replies and 128 rapid replies, giving 288 idle and 4,608 rapid readings per version. Percentiles use nearest rank over the individual replies. The timer ends at a verified response. Grid readiness and cursor response exclude compositor presentation.
- [Warmed output](patch-027-steady.csv) used nine separate launches per version. Each launch discarded one cycle and recorded seven cycles of plain, styled and mixed logs. Medians pool 63 bursts per workload per version. The launch column identifies the round across the three builds.
- [Engine diagnostics](patch-027-diagnostics.txt) used 12 fresh processes per workload per version. The initial paint timer includes layout, rasterization and frame submission. Memory is the macOS process peak footprint from `/usr/bin/time -l`. These offscreen canvases isolate rendering and exclude the rest of a live terminal window. The plain and styled decode tests exclude PTY I/O and graphics.
- The old applications ran unchanged for all existing built-in commands and live tests. For `--memory-bench` the old versions were rebuilt with the same [diagnostic](../memory_bench.blood) and its command dispatch. This also makes the new distinct-row workload available to the older engines.

## Implementation and checks

AppKit loads on the UI thread when the first AppKit class is needed. This lets the first shell and terminal parser start earlier. Profile validation runs once per shell launch. The reader requests interactive scheduling only during its task and releases the override on exit. After an idle wake it can service more reports on the live grid for up to 1.25 ms. A UI event signals the reader to return. A pending write retains its position ahead of subsequent input. Bounded retries trade some CPU time during active exchanges for fewer trips through the event loop.

A full scrollback ring can consume complete printable CRLF rows using a 64-lane SIMD scan. Partial records, non-ASCII input, insert mode and nonstandard scroll regions still use the general decoder. New tests compare every mask lane with scalar classification and compare repeated ring rotations with individual records.

Adjacent rows can share an immutable image only if all displayed cells, the caret and the selection agree. A later edit gets its own writable surface. Both dense canvas tests draw 60 lines of 125 characters at 2× scale. The varied case changes the first four characters on every row. It shows how much the rendering change helps when no adjacent images can be shared. Longer ASCII lines also use smaller width increments.

Both release and AddressSanitizer runs passed 100 tests. Packaging verified the archive, code signature, tab completion, copy boundaries, suggestions, split navigation, zoom, search, settings, Vim and persistent history using a disposable home.

## Reproduce a run

Run these commands from the repo root on a Mac with the desktop unlocked. For live comparisons, keep the helper binary fixed and point `app` at each version in turn. Each launch needs a new result file.

```sh
export BLOOD_TOOLCHAIN=0.0.23
make check test
BLOOD_NO_VERDICT_CACHE=1 blood test --asan
make package
(cd bench && blood build --release --opt 3 -o ../build/bench)
app="$PWD/dist/BoltTerm.app/Contents/MacOS/BoltTerm"
out=$(mktemp -d)
build/bench --launch new 1 "$out/standard" "$app" --grid 100x30 --quiet -e
"$app" --grid 100x30 --quiet -e "$PWD/build/bench" "$out/warm" --steady
"$app" --grid 100x30 --quiet -e "$PWD/build/bench" "$out/replies" --positions
for mode in full varied render mixed dense
do
  /usr/bin/time -l "$app" --memory-bench "$mode"
done
"$app" --bench >/dev/null
"$app" --bench
"$app" --frame-bench
```
