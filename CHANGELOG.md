# Changelog

BoltTerm runs on Apple Silicon Macs with macOS 15 or later. The ZIPs on [GitHub Releases](https://github.com/umararshad4/boltterm/releases) are ad-hoc signed and have not been notarized by Apple. Each release includes a SHA-256 checksum for its ZIP.

## [Unreleased]

## [0.6.1] - 2026-12-30

### Changed

- Smart History reuses complete results as you type. If another shell records a command, the next search checks the updated history. Changing filters or deleting text also refreshes results.
- Personal starts faster on Macs without custom zsh startup files. The first Tab builds the completion registry. Existing shell configurations keep their own bindings.

## [0.6.0] - 2026-12-30

### Added

- Optional hidden launch for opted-in macOS login sessions. The first window can reuse a prepared shell.

### Changed

- Focus brings compact tabs, a moving mint pane indicator, a Smart History shortcut, and a quieter footer to the native window.
- Smart History opens over your terminal. Select a command with a click or Enter to edit it before running.
- Fast shows a compact folder and branch prompt. Personal keeps your existing zsh prompt.

## [0.5.0] - 2026-12-30

### Added

- A clickable Update indicator appears when a newer stable release is available. Checks run in the background once a day.
- Search local command history with Ctrl+R or ↑, filter by folder, project, session or exit status, and optionally import Atuin history.
- Paste files and folders copied in Finder as shell-quoted paths with ⌘V or Paste.

### Fixed

- The red window button now works after reopening and with a panel open. Drag off the button to cancel.

## [0.4.0] - 2026-12-29

### Added

- An optional `keep_ready=on` preference prepares a fresh shell after the last window closes. Reopen from the Dock or with ⌘T. Press ⌘Q to quit fully.

### Fixed

- ⌘Q works while the command palette, tab picker or settings are open.

## [0.3.0] - 2026-12-29

### Added

- Right-click or Control-click a pane to split right, split below, zoom, copy a selection, paste or close it. Hold Shift to open the menu when a terminal program captures the mouse.
- Split an existing pane again while space allows. Drag each divider independently, double-click to center it, or close a pane to expand its sibling.
- Cycle through panes with ⌘[ and ⌘]. The footer shows the current pane and total.

## [0.2.9] - 2026-12-29

### Fixed

- Prevent repeated “malloc: Maximum magazines set to 1” messages when opening shells or running commands from a memory-tuned BoltTerm process.

### Changed

- Release builds now use profile-guided optimization and full link-time optimization. The Fast profile sets up autosuggestion bindings with fewer subprocesses.

## [0.2.8] - 2026-12-27

### Added

- Smart cd is on by default in BoltTerm's interactive shells. `cd` and `z` can find previously visited directories by name or ordered keywords. `zi` and `cdi` open a chooser, and `z --import` can bring over existing zoxide scores.
- The bundled Blood helper shares a bounded directory history across panes. Normal path changes use shell built-ins. Set `BOLTTERM_SMART_CD=0` to keep your current shell navigation.

## [0.2.7] - 2026-12-27

### Changed

- The first shell can run while macOS loads AppKit. The foreground reader can answer consecutive requests after an idle wait, with a 1.25 ms limit and cancellation on UI events.
- Plain output uses 64-byte SIMD scans and batches scrollback updates. Adjacent rows can reuse a rendered image when their text, styles, selection and cursor match. The [0.2.7 benchmarks](bench/patch-027.md) measure both repeated and distinct rows.
- Large histories use less memory. BoltTerm allocates cell arrays on demand, stores sparse Unicode directly in compact rows and reuses eligible rows during resize. Search can skip rows without decoding their text.
- Blank rows share the pane background. For short ASCII lines the renderer sizes its backing images to cover the text, cursor and selection. See the [0.2.6 memory and speed measurements](bench/patch-026.md).
- The decoder processes batches of plain lines and handles complete RGB color sequences directly. Partial sequences still work across reads.
- The terminal can answer repeated cursor queries while AppKit draws a snapshot. The [0.2.5 measurements](bench/patch-025.md) cover slow replies, stalls and the p95 latency tradeoff.
- Terminal programs can get cursor positions sooner during rapid exchanges. The foreground pane checks for the next request after a successful reply, with a short time limit. A blocked reply keeps its place behind queued input. See the [0.2.4 measurements](bench/patch-024.md).
- During startup the first pane can process shell output while AppKit creates the window. BoltTerm reuses the first header and footer and installs the menu after the first frame, before handling input.
- Sustained output uses larger read batches with a time limit for handing data back to the UI. The reader requests interactive priority only for foreground work in a single pane. See the [0.2.3 measurements](bench/patch-023.md).
- Large redraws from terminal programs finish sooner. In sessions with three or more tabs, BoltTerm checks which panes have output ready before reading them.
- Scrolling moves the viewport as a group and redraws the rows that enter it. Blank rows share a background, and small edits can update just the affected cells.
- Faster mixed-script search and copy in scrollback. The decoder scans longer runs of plain text at once.
- Small screen updates from terminal programs return to the event loop sooner. A finished reply no longer waits for an extra millisecond of output.
- Window and split resizing keep compact scrollback rows where possible. Sub-cell drags reuse existing text layers.
- Faster ASCII and color parsing and a more compact Retina glyph cache reduce work during sustained redraws.
- Keystrokes can go straight to a writable shell. If it is busy, BoltTerm queues the remaining bytes in order.

### Fixed

- Copy Last Output keeps the shell prompt boundary when zsh clears to the end of the line or screen before redrawing the prompt.

### Added

- The `--memory-bench varied` workload changes each line on a dense 160 × 60 canvas.
- The Blood benchmark includes peak memory workloads and repeated output bursts in a single terminal window.
- `boltterm --session-bench` and `boltterm --scroll-bench` measure pane dispatch and scrolling. The [0.2.2 results](bench/patch-022.md) also cover larger PTY replies, mixed-script history and a locked-screen comparison with Ghostty.
- `boltterm --burst-bench` and `boltterm --resize-bench` measure short PTY exchanges and full-history resizing. See the [patch measurements](bench/patch-021.md).

## [0.2.0] - 2026-12-26

### Added

- Find an open tab by folder name or number with **⇧⌘P**.
- Zoom the focused pane with **⌘Return**. Switch between panes while zoomed, then press **⌘Return** again to restore the split. Double-click the divider to reset its position.
- Copy the last completed command’s output with **⇧⌘C**. If the output is incomplete or has scrolled out of history, BoltTerm leaves the clipboard unchanged.
- Copy the local working folder with **⌥⌘C**, including during an SSH session.
- Open Settings with **⌘,** or click the profile in the footer to change the default shell profile, font size and startup shortcuts.

### Changed

- Startup shortcuts are clickable and disappear when you type. They stay out of search, copied text and scrollback.
- The Fast profile avoids starting a suggestion process on every keystroke for small histories. Large histories still use asynchronous suggestions.
- Typing, scrollback search and copying are faster. On an M1, median synthetic key-to-frame submission fell from 982 to 392 µs. A search for absent text across 10,030 styled rows took 122 µs, down from 3.69 ms. See the [measurements and limits](https://github.com/umararshad4/boltterm/blob/v0.2.0/bench/results.md).
- The command palette shows shortcuts and asks for confirmation before clearing a pane, closing a session or quitting.

### Fixed

- Scrolling another pane keeps keyboard focus in the pane you selected.
- Mouse gestures in Settings and the command palette no longer reach the shell or change the clipboard underneath.
- Saving one preference preserves unrelated defaults, even after launching with `--quiet` or `--profile`.
- Folder labels update reliably after directory changes, including when the shell sends the path and prompt separately.

## [0.1.0] - 2026-12-26

### Added

- First native Apple Silicon release, built with Blood 0.0.23 and macOS frameworks.
- Fast, Personal and Oh My Zsh profiles with Tab completion, history suggestions, persistent command history and optional zoxide navigation.
- Up to 24 tabs, two resizable panes per tab, full-screen mode and a keyboard-driven command palette.
- Searchable 10,000-row scrollback per pane, trackpad scrolling, text selection and prompt navigation.
- Truecolor text, Unicode, alternate screens, mouse reporting and bracketed paste for terminal applications.
- Confirmation before multiline paste and protection against accidentally closing foreground jobs.

[Unreleased]: https://github.com/umararshad4/boltterm/compare/v0.6.1...HEAD
[0.6.1]: https://github.com/umararshad4/boltterm/compare/v0.6.0...v0.6.1
[0.6.0]: https://github.com/umararshad4/boltterm/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/umararshad4/boltterm/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/umararshad4/boltterm/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/umararshad4/boltterm/compare/v0.2.9...v0.3.0
[0.2.9]: https://github.com/umararshad4/boltterm/compare/v0.2.8...v0.2.9
[0.2.8]: https://github.com/umararshad4/boltterm/compare/v0.2.7...v0.2.8
[0.2.7]: https://github.com/umararshad4/boltterm/compare/v0.2.0...v0.2.7
[0.2.0]: https://github.com/umararshad4/boltterm/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/umararshad4/boltterm/releases/tag/v0.1.0
