# BoltTerm 0.2.8 with profile feedback and full LTO

On an Apple M1, the tuned build spent about 29% less time on the two ASCII scrollback searches. Live output improved less consistently. Median time to a ready grid increased by 1.68 ms.

Both executables use the same application source at d75f9ed and Blood 0.0.23. The baseline uses release mode and optimization level 3. The tuned build adds full link-time optimization and a merged profile from the built-in decoder, search, frame and session workloads. Blood reported zero stale functions and 564 unprofiled live functions. The separate Smart cd helper uses its original build flags. No external search process was involved.

## Live windows

On December 28, 2026, two blocks of 12 paired trials ran on macOS 27.2.1 on battery with Low Power Mode off. Each block discarded one warmup per build and alternated launch order. The second block reversed the starting order. Each trial used the same Blood driver with a fresh 100 × 30 terminal, a temporary home and a direct PTY command. All 48 measured trials validated the grid and final cursor positions without retries. Times end at the terminal response and exclude physical display presentation.

| Median | Baseline | PGO + full LTO | Time change | Tuned wins |
|---|---:|---:|---:|---:|
| Grid ready | 21.22 ms | 22.90 ms | +7.9% | 9/24 |
| 100,000 plain lines | 48.94 ms | 45.81 ms | −6.4% | 14/24 |
| 40,000 styled lines | 14.24 ms | 13.09 ms | −8.1% | 14/24 |
| Rapid cursor reply, per-window median | 17.06 µs | 16.20 µs | −5.1% | 16/24 |

Styled output took 22.3% less time in the first block and 13.0% more time in the second. Startup was slower at the median in both blocks. Other applications remained active. Treat the live throughput differences as indicative. Across all 3,072 rapid replies per build, p95 rose from 38.21 to 43.42 µs and p99 rose from 69.71 to 81.29 µs.

## Built-in benchmarks

One discarded warmup and 12 alternating pairs. The first three rows reuse training workloads. The last three use different inputs that were held out of training. Search covers 10,030 rows. History creation includes four panes of 12,000 lines each.

| Median | Baseline | PGO + full LTO | Time change | Tuned wins |
|---|---:|---:|---:|---:|
| ASCII search, no match | 120.5 µs | 85 µs | −29.5% | 11/12 |
| ASCII search, oldest match | 197 µs | 140 µs | −28.9% | 12/12 |
| Styled decoding | 11.32 ms | 8.81 ms | −22.2% | 11/12 |
| Mixed text history | 13.19 ms | 11.44 ms | −13.2% | 11/12 |
| Dense Unicode history | 28.76 ms | 23.52 ms | −18.2% | 10/12 |
| Resize from 124 to 58 columns | 357.5 µs | 319 µs | −10.8% | 12/12 |

The main executable shrank from 1,155,198 bytes to 1,019,461 bytes (11.75%). These sizes exclude the app bundle, icon and helper. The build takes an extra compilation and four training runs.

[Live samples in nanoseconds](pgo-live.csv) · [Built-in samples in microseconds](pgo-native.csv) · [Summary and paired wins](pgo-stats.csv)

The summary uses medians and nearest-rank percentiles across rounds. Idle and rapid columns summarize each window's median. The separate pooled tail measurements above use individual requests. With 12 rounds p95 and p99 are both the maximum. For frame and PTY rows the metric name identifies which percentile the application emitted for each round. Negative changes mean less elapsed time.

## Reproduce

Run on an unlocked Mac. The comparison opens and closes test windows. Avoid typing into them.

```sh
make baseline release
/bin/zsh -f bench/pgo.zsh 12
```

The script prints a new directory under build. It saves native output per trial and a live CSV. Round zero in each block is a warmup. The second live block reverses the starting order and contributes rows numbered 13–24. The paired runs use the executables under build. The packaged app was tested separately with the project's extracted ZIP desktop and navigation checks.
