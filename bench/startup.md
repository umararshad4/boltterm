# Fast profile startup on Apple M1

On December 28, 2026, with macOS 27.2.1 on battery, the Fast profile with zsh-autosuggestions 0.7.1 reached its first prompt in 28.77 ms versus 36.09 ms before the change. It won 31 of 32 paired trials. The p95 fell from 48.99 to 43.37 ms. Without the plugin, the median rose from 25.78 to 27.50 ms and the new build won 12 of 32 pairs. These results cover a temporary home with no personal history. They do not establish a faster first visible window.

Both builds use the same Blood 0.0.23 PGO and full LTO executable based on d75f9edd1188b9c3b9c814c606cd5d5be3b620c3. Fast uses the in-process ZLE widget registry, aliases builtins and keeps the plugin's own binding path for custom widgets. Personal and Oh My Zsh retain their normal setup. The test compares the resulting action and original-widget name for 190 widgets and verifies a custom prefix uses the plugin's own hook.

## Measurement

Run each build's `build/boltterm --probe fast` with HOME set to the same new temporary directory and ZDOTDIR unset. Discard one warmup. Alternate the two builds in shuffled pairs with reversed order in every second round. Repeat 32 times with a clean home, then with the plugin linked under .config/zsh/plugins/zsh-autosuggestions. The built-in timer starts before launching zsh and ends when the shell writes the first prompt marker. [Raw paired samples and percentiles](startup.json) use milliseconds.

A separate 16-pair negative control ran the direct PTY benchmark. It executes no shell startup script. With identical executable code, heavily varying machine load produced grid medians of 65.42 and 40.65 ms, including a 1.61 s outlier. The original eight-run command also varied from 22.77 ms before to 28.66 ms after. Neither difference can be attributed to this shell change. To repeat that command, build the existing bench driver and run the following with a fresh temporary HOME, discarding round 0 and taking the median of column four in nanoseconds.

```sh
out=$(mktemp -d)
for i in {0..8}; do
  env -u ZDOTDIR HOME="$out" build/bench --launch BoltTerm "$i" "$out/$i" "$PWD/build/boltterm" --grid 100x30 --quiet -e
done
```

The native directory lookup experiment did not improve grid readiness and was removed. The previous PTY implementation remains intact. Validation included make check test, tests/fast-startup.zsh and the package's desktop and archive checks.
