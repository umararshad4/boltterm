# Measuring BoltTerm

[Smart cd in 0.2.8](patch-028.md) · [BoltTerm 0.2.7 vs Ghostty 1.4.0](ghostty-027/README.md)

[0.2.7 latency and rendering](patch-027.md) · [0.2.6 memory and speed](patch-026.md) · [0.2.5 measurements](patch-025.md) · [0.2.4 measurements](patch-024.md) · [0.2.3 measurements](patch-023.md) · [0.2.2 measurements](patch-022.md) · [0.2.1 measurements](patch-021.md) · [0.2.0 results](results.md) · [Desktop run A](desktop-a.csv) · [Desktop run B](desktop-b.csv) · [Interactive samples](interactive.txt)

Historical measurements are kept separately for the [locked session](locked-results.md) and [earlier release](earlier-results.md).

The [workload](main.blood) and [launcher](driver.blood) are Blood programs. Use the comparison script on macOS from the repo root. Close unrelated terminal windows first and avoid typing during the run. It launches a separate window per trial. No component changes competitor preferences.

```sh
make
/bin/zsh -f bench/compare.zsh 8 > local-a.csv
/bin/zsh -f bench/compare.zsh 8 > local-b.csv
make report
build/report local-a.csv local-b.csv
```

`make report` checks and summarizes the two committed CSVs. The [Blood report tool](report/main.blood) also accepts one or more independent runs. It checks the header, positive samples, complete rounds and unique trial numbers within each file. It rejects identical input files, combines individual samples for medians and pairs BoltTerm with Ghostty by file and round number. Ties count as neither terminal winning. For desktop results, keep the screen unlocked throughout both passes and record the power and display state.

The runner accepts absolute paths in BOLTTERM_BIN, GHOSTTY_BIN, ALACRITTY_BIN and KITTY_BIN. Default paths are build/boltterm plus the three standard application paths under /Applications. Supply trusted local binaries. The script does not download or install anything.

## What is measured

- One discarded warmup per terminal, then eight measured rounds in rotating order. The raw CSV uses nanoseconds. A trial whose size or cursor responses do not validate is rejected and retried once with an r suffix.
- The runner uses the same clock on both sides of process launch. **Child start** ends when the benchmark reaches main. **Grid ready** includes startup through the first correct cursor-position reply from a 100-column, 30-row grid. Some programs report a placeholder size before their first resize. The probe waits for the requested size and verifies it again after 250 ms.
- **Idle response** measures eight cursor-position round trips per trial, each after a 40 ms pause. **Burst response** measures 128 rapid round trips after 16 discarded warmup requests. Each request writes one character and checks the reply. Aggregate medians and nearest-rank p95 values use all individual requests for a terminal.
- **Plain output** streams 100,000 rows. **Styled output** streams 40,000 rows with truecolor and indexed SGR, text and a non-ASCII glyph. A group of 250 rows includes changing text at both ends of every line. Both workloads time through a validated final cursor position.
- Tests use direct child execution, no interactive shell, clean configuration flags and native rendering defaults. Fonts, scrollback strategies, process scheduling and refresh policies can differ. No terminal is instructed to turn rendering off.

## Limits

A cursor reply confirms terminal processing, not compositor presentation. It does not guarantee the user has seen the frame. The script does not measure keystroke-to-photon latency or guarantee identical pixels. Eight warm launches on one Mac are not evidence of a worldwide ranking. Different font sizes, devices, terminal versions, plugins and battery conditions can change ordering.

## Other checks

```sh
build/boltterm --probe fast
build/boltterm --probe omz
build/boltterm --probe personal
build/boltterm --bench
build/boltterm --frame-bench
build/boltterm --resize-bench
build/boltterm --burst-bench
build/boltterm --search-bench
build/boltterm --scroll-bench
build/boltterm --session-bench
/usr/bin/time -l build/boltterm --memory-bench mixed
/usr/bin/time -l build/boltterm --memory-bench full
/usr/bin/time -l build/boltterm --memory-bench varied
make desktop
```

The scroll test moves a 120-column viewport in both directions and records 600 updates per step size after warmup. It measures offscreen layer work, excluding display presentation. The session test exercises the desktop dispatcher with one readable socket and up to 47 idle sockets. It records 1,000 dispatches per configuration after 100 warmups. The burst test uses a real zsh PTY, including the background reader for large replies. The search test includes mixed-script queries and copy timings for 10,030 rows.

The shell probe measures from PTY setup to a precmd hook. This omits window creation and work done by later prompt callbacks. The decoder benchmark has no PTY, window or renderer. Neither metric belongs in the terminal comparison. The desktop test sends synthetic input to its own AppKit handler and times through ZLE echo, grid decoding and Core Animation submission in a temporary home. It exercises a test event pump and may run with an off-screen window.
