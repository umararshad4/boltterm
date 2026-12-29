![BoltTerm — Native terminal for Apple Silicon](docs/boltterm.svg)

<p align="center">
  <a href="https://github.com/umararshad4/boltterm/releases/latest"><img alt="Download latest release" src="https://img.shields.io/github/v/release/umararshad4/boltterm?label=Download&amp;color=63e6ad&amp;labelColor=20262f&amp;style=flat-square"></a>
  <img alt="macOS 15 or later" src="https://img.shields.io/badge/macOS-15%2B-20262f?style=flat-square">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple_Silicon-arm64-20262f?style=flat-square">
</p>

**BoltTerm** is a native macOS terminal written in [Blood](https://github.com/anomalyco/blood). Jump to familiar folders, search past commands, and split panes without installing plugins.

## Install or update

Quit BoltTerm with **⌘Q**. Run this in Terminal with [GitHub CLI](https://cli.github.com/) signed in.

```sh
gh api repos/umararshad4/boltterm/contents/install.zsh --jq '.content | @base64d' | zsh -f -s -- --latest
```

The [installer](install.zsh) checks the ZIP checksum and app signature, then installs to `~/Applications`. Your settings and history stay in place.

Prefer a [manual download](https://github.com/umararshad4/boltterm/releases/latest)? Unzip and move **BoltTerm.app** to Applications. Builds are ad-hoc signed and not notarized by Apple.

## Try it

| Action | Shortcut or command |
| :--- | :--- |
| Search commands and edit before running | <kbd>Ctrl</kbd> + <kbd>R</kbd> or <kbd>↑</kbd> |
| Jump to a folder you’ve visited | `cd bolt` or `zi` to choose |
| Split right / below | <kbd>⌘D</kbd> / <kbd>⇧⌘D</kbd> |
| Paste a Finder path | <kbd>⌘V</kbd> |
| Open the command palette | <kbd>⌘P</kbd> |

**Update ↗** appears in the footer when a newer stable release is available. Click for release notes.

<details>
<summary>See the command palette and split panes</summary>

![Command palette over two BoltTerm panes](docs/actions.png)

</details>

[Guide](docs/guide.md) · [Import Atuin history](docs/guide.md#smart-history) · [Shortcuts](docs/guide.md#keyboard-and-mouse) · [Benchmarks](bench/README.md) · [Changelog](CHANGELOG.md)
