# Changelog

BoltTerm runs on Apple Silicon Macs with macOS 15 or later. The ZIPs on [GitHub Releases](https://github.com/umararshad4/boltterm/releases) are ad-hoc signed and have not been notarized by Apple. Each release includes a SHA-256 checksum for its ZIP.

## [Unreleased]

### Changed

- Small screen updates from terminal programs return to the event loop sooner. A finished reply no longer waits for an extra millisecond of output.
- Window and split resizing keep compact scrollback rows where possible. Sub-cell drags reuse existing text layers.
- Faster ASCII and color parsing and a more compact Retina glyph cache reduce work during sustained redraws.
- Keystrokes can go straight to a writable shell. If it is busy, BoltTerm queues the remaining bytes in order.

### Added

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

[Unreleased]: https://github.com/umararshad4/boltterm/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/umararshad4/boltterm/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/umararshad4/boltterm/releases/tag/v0.1.0
