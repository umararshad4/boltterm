# BoltTerm 0.2.7

A native macOS terminal for Apple Silicon. The terminal emulator, PTY manager, input handling, renderer, window and benchmark workload are written in [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23). Shell profiles are zsh configuration. The app draws through AppKit, Core Text, Core Graphics and Core Animation. No web view or resident server.

[Download the latest release](https://github.com/umararshad4/boltterm/releases/latest) · [Changelog](CHANGELOG.md)

**0.2.7** reduces memory use in long terminal sessions and speeds up plain-text decoding. It also fixes Copy Last Output after a zsh prompt redraw. The [three-version comparison](bench/patch-027.md) covers rendering, startup and differences between short and sustained cursor queries.

[0.2.7 latency and rendering](bench/patch-027.md) · [0.2.6 memory and speed](bench/patch-026.md) · [0.2.5 tail latency](bench/patch-025.md) · [0.2.4 cursor replies](bench/patch-024.md) · [0.2.3 startup and throughput](bench/patch-023.md) · [0.2.2 performance notes](bench/patch-022.md) · [0.2.1 performance notes](bench/patch-021.md) · [0.2.0 comparison with Ghostty, Alacritty and kitty](bench/results.md) · [Reproduce the benchmark](bench/README.md)

In the 0.2.0 comparison with 0.1.0, using a small history, median time from a synthetic keystroke to frame submission fell from 981.5 µs to 391.5 µs. Searching for absent text in 10,030 styled rows fell from 3,688.5 µs to 122 µs. The installed build had the lowest median time on all five workloads on this M1. For 100,000 plain lines BoltTerm took 48.23 ms and Ghostty took 54.29 ms. For 40,000 styled lines they took 11.88 ms and 15.27 ms. Plain output varied enough for the order to change between comparisons.

![BoltTerm command palette over two test shells](docs/actions.png)

[See the profile and font settings](docs/settings.png)

## Start

Open BoltTerm.app or launch a session from a terminal.

```sh
boltterm
boltterm --profile personal
boltterm --profile omz
boltterm --quiet --grid 100x30
boltterm -e /usr/bin/vim
```

The default profile is **Fast**. Press ⌘P for actions, ⇧⌘P to filter tabs by folder or number, and ⌘, for settings. The profile, font size and startup shortcuts save locally. Click the profile in the footer to change the default for new tabs. The startup shortcuts disappear when you type and stay out of scrollback. An explicit launch profile takes precedence.

| Profile | Startup behavior |
|---|---|
| Fast | Lightweight zsh prompt, history suggestions, Tab completion initialized on first use, and zoxide when installed |
| Personal | Your interactive login zsh, including your own startup files, prompt, aliases and history configuration |
| Oh My Zsh | Oh My Zsh with the Git plugin, compact prompt and separate BoltTerm history |

Fast and Oh My Zsh share up to 40,000 saved entries in `~/Library/Application Support/BoltTerm/history`. Start a command with a space to omit it from these profiles’ history. All profiles load the user's .zshenv. The app does not overwrite the user's startup files. The local settings, completion dump and zoxide hook cache live in the same application support folder.

## Keyboard and mouse

| Task | Shortcut |
|---|---|
| Complete a word or file | Tab · Shift-Tab to move back in a menu |
| Accept a suggestion | → at the end of the line or Ctrl-F |
| Search command history | Ctrl-R |
| Jump to a frequent directory | `z part-of-name` · `zi` for the interactive chooser |
| New tab | ⌘T · ⇧⌘T for Personal · ⌥⌘T for Oh My Zsh |
| Switch tabs | ⌘1–9 · Ctrl-Tab · ⇧Ctrl-Tab |
| Find a tab | ⇧⌘P · type a folder or tab number |
| Split right or below | ⌘D · ⇧⌘D |
| Focus a pane | Click in it or use ⌘[ and ⌘] |
| Zoom or restore the focused pane | ⌘Return |
| Change split ratio | Drag the divider · double-click to reset |
| Search scrollback | ⌘F, type, Enter or Shift-Enter, Esc |
| Jump between prompts | ⌘↑ and ⌘↓ |
| Copy, paste, select all | ⌘C · ⌘V · ⌘A |
| Copy the last completed command’s output | ⇧⌘C |
| Copy the local working folder | ⌥⌘C |
| Font size | ⌘+ · ⌘− · ⌘0 |
| Full screen | Ctrl-⌘F |
| Clear scrollback and request redraw | ⌘K |
| Close current pane or tab | ⌘W |
| Quit all sessions | ⌘Q |

The trackpad scrolls in device pixels. BoltTerm keeps already-drawn rows and paints text as it enters the viewport. A mouse wheel scrolls by line. Full-screen programs can take over scrolling. In the palette, scroll or use the arrow keys, Page Up and Page Down. In Find, use ↑ and ↓ or click the arrow controls. Both input fields support ⌘A, paste and Unicode-aware cursor movement.

Scrolling over a pane keeps keyboard focus where you left it. Drag past a pane’s edge to extend a selection into scrollback. The last-output shortcut uses OSC 133 command boundaries and requires both ends of the completed output in history. If the range is incomplete the clipboard is left alone. The local folder shortcut uses the shell process on this Mac, including when connected over SSH.

Double-click a word or triple-click a row. Drag to select. Hold Shift to select while a full-screen program owns the mouse. Multiline paste asks first. The app ignores OSC clipboard operations and uses the local shell process to infer the working directory for new sessions. Incoming terminal titles cannot set that directory.

## Setup and development

Use macOS 15 or later, Xcode Command Line Tools, the macOS SDK and the pinned Blood toolchain. JetBrains Mono Nerd Font is preferred, with Menlo as the fallback. The app uses system zsh. The optional integrations expect zoxide on PATH, fzf for zi and zsh-autosuggestions in the user's zsh plugin directory or Homebrew's share directory. Oh My Zsh is discovered via ZSH, ~/.oh-my-zsh, or ~/.local/share/boltterm/oh-my-zsh. The latter is an isolated installation location. The terminal itself does not download plugins. Use only trusted shell configuration.

```sh
make check test
make desktop
make report
make package
make install
```

The terminal reads the focused PTY on an interruptible Blood task while AppKit waits for input. During bursts, a bounded pool of reusable buffers lets reading overlap with parsing and drawing. The renderer reuses one viewport and detects small changes within each row. Regular Retina text uses cached glyphs with Core Text fallback for overhangs. Shaped Unicode lines use a bounded per-surface cache. The tests compare actual pixel buffers at 1× and 2×. Compact rows share style information and can hold occasional wide characters. Dense scripts, combining marks and cursor edits can expand to full cells. Background panes have shorter read budgets. The render diagnostic checks row reuse and the desktop test checks cancellation while switching split panes.

Use `/usr/bin/time -l build/boltterm --memory-bench mixed` to measure peak process memory with four full scrollback histories. Compare `--memory-bench full` with `--memory-bench varied` to measure repeated and distinct rows at the same size. Use `build/boltterm --scroll-bench` to measure scrolling and `build/boltterm --session-bench` for pane dispatch. Run `build/boltterm --resize-bench` to time full-history reflow and `build/boltterm --burst-bench` for short PTY exchanges. Use `build/boltterm --frame-bench` for the redraw and allocation checks and `build/boltterm --search-bench` for scrollback search and copy. The [benchmark notes](bench/README.md) explain each timer.

The desktop test requires zoxide and zsh-autosuggestions. It opens real PTYs with a temporary home, tests completion, suggestion acceptance, navigation and history, creates splits and tabs, searches the screen and edits a fixture in Vim. Packaging runs this again on the extracted ZIP. Installation is scoped to ~/Applications and ~/.local/bin. It does not change the system default terminal.

The local package is ad-hoc signed. Apple notarization and a Developer ID signature are separate distribution steps. Respect macOS security controls when moving the app to another machine.

## Scope

Up to 24 tabs and two panes per tab. The main screen keeps 10,000 scrollback rows per pane. Find matches displayed rows using ASCII case folding. The renderer handles truecolor, ANSI, UTF-8, wide and combining glyphs, alternate screens, mouse reporting, bracketed paste and synchronized updates. Compatibility with every xterm escape sequence, bidirectional text, IME composition, graphics extensions and screen reader workflows has not been established. Large scrollbacks, rapid resizing and many busy sessions can cost memory and frame time.
