# Smart cd in BoltTerm 0.2.8

On December 27, 2026, the installed Blood helper and zoxide 0.9.8 were compared on one Apple M1 Mac in isolated zsh shells. Values are the medians of [five batch averages](patch-028.csv), in milliseconds per command. Lower is better.

| Command | BoltTerm Smart cd | zoxide with `--cmd cd` |
|---|---:|---:|
| Existing directory | 0.131 | 9.230 |
| History shortcut | 4.226 | 20.925 |

The [benchmark](navigation.zsh) seeds 100 directories in a temporary home and imports the same entries into Smart cd. The two methods alternate order between rounds. Each measured round includes 60 changes between existing paths and 40 jumps between two learned names. Setup and warmup are excluded. Timing includes the directory change and its history hook.

The common existing-path case records a visit through zsh built-ins. History queries run the bundled Blood helper. The results cover a small, warm directory history on a single machine and depend on process launch cost, filesystem activity and shell configuration. They do not measure terminal rendering.

To reproduce, install BoltTerm 0.2.8 in `~/Applications` and put zoxide on PATH for the comparison. Run `/bin/zsh -f bench/navigation.zsh` from the repository root. The script uses temporary histories for both tools.
