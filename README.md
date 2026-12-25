# BoltTerm

A native macOS terminal for Apple Silicon. The terminal emulator, PTY manager, input handling, renderer, window and benchmark workload are written in [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23). Shell profiles are zsh configuration. The app draws through AppKit, Core Text, Core Graphics and Core Animation. No web view or resident server.

[Measured comparison with Ghostty, Alacritty and kitty](bench/results.md) · [Reproduce the benchmark](bench/README.md)

On an Apple M1 on battery with the screen locked, BoltTerm processed 100,000 plain rows in 50.83 ms and 40,000 styled rows in 13.64 ms at the median. Ghostty measured 56.45 ms and 17.97 ms in the same two runs. These are PTY processing times. Display latency is excluded.

## Start

Open BoltTerm.app or launch a session from a terminal.

```sh
boltterm
boltterm --profile personal
boltterm --profile omz
boltterm --quiet --grid 100x30
boltterm -e /usr/bin/vim
```

The default profile is **Fast**. Press ⌘P for the command palette and ⌘, for settings. Select the profile to use by default, save the current font size or toggle the opening shortcut hints. Settings apply to new launches. An explicit profile flag takes precedence.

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
| Split right or below | ⌘D · ⇧⌘D |
| Focus a pane | Click in it or use ⌘[ and ⌘] |
| Change split ratio | Drag the divider |
| Search scrollback | ⌘F, type, Enter or Shift-Enter, Esc |
| Jump between prompts | ⌘↑ and ⌘↓ |
| Copy, paste, select all | ⌘C · ⌘V · ⌘A |
| Zoom | ⌘+ · ⌘− · ⌘0 |
| Full screen | Ctrl-⌘F |
| Clear scrollback and request redraw | ⌘K |
| Close current pane or tab | ⌘W |
| Quit all sessions | ⌘Q |

The trackpad scrolls in device pixels. BoltTerm keeps already-drawn rows and paints text as it enters the viewport. A mouse wheel scrolls by line. Full-screen programs can take over scrolling. In the palette, scroll or use the arrow keys, Page Up and Page Down. In Find, use ↑ and ↓ or click the arrow controls. Both input fields support ⌘A, paste and Unicode-aware cursor movement.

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

The terminal reads the focused PTY on an interruptible Blood task while AppKit waits for input. During bursts, a bounded pool of reusable buffers lets reading overlap with parsing and drawing. The renderer receives a snapshot of the visible rows. Common single-column text shares style information, while wide glyphs, combining marks and cursor edits expand to full cells. Background panes have shorter read budgets. The render diagnostic checks row reuse and the desktop test checks cancellation while switching split panes.

The desktop test requires zoxide and zsh-autosuggestions. It opens real PTYs with a temporary home, tests completion, suggestion acceptance, navigation and history, creates splits and tabs, searches the screen and edits a fixture in Vim. Packaging runs this again on the extracted ZIP. Installation is scoped to ~/Applications and ~/.local/bin. It does not change the system default terminal.

The local package is ad-hoc signed. Apple notarization and a Developer ID signature are separate distribution steps. Respect macOS security controls when moving the app to another machine.

## Scope

Up to 24 tabs and two panes per tab. The main screen keeps 10,000 scrollback rows per pane. Find matches displayed rows using ASCII case folding. The renderer handles truecolor, ANSI, UTF-8, wide and combining glyphs, alternate screens, mouse reporting, bracketed paste and synchronized updates. Compatibility with every xterm escape sequence, bidirectional text, IME composition, graphics extensions and screen reader workflows has not been established. Large scrollbacks, rapid resizing and many busy sessions can cost memory and frame time.
