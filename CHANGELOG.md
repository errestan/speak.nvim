# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `gss` accepts a count (`3gss` speaks three lines) and can be repeated with
  `.`, like `gcc`.
- Visual-mode `gs` mapping to speak the current selection (charwise,
  linewise, and blockwise).
- Neovim integration test suite run in CI against stable and nightly.
- `:checkhealth speak` now validates a configured `output_module` against the
  daemon's available modules and reports when the default is in use.

### Fixed

- Motions and selections over multibyte text no longer cut characters in
  half (e.g. `gsl` on `日`, or a selection ending on `é`). Blockwise
  selections now use screen columns, so double-width characters and `$`
  blocks are read correctly, and visual selections respect `'selection'`.
  Text is now read with `getregion()`.
- Spoken text no longer includes indentation, blank lines or the padding of
  short lines in a block selection.
- Speaking more than 128 KiB of text (e.g. `gsG` on a large file) no longer
  fails with a Lua error (`E903: argument list too long`). Long text is split
  at whitespace into chunks and spoken in order.
- `:SpeakStop` now stops everything the plugin has queued, not just the
  message currently being spoken. Speech is queued inside the plugin and sent
  to `spd-say` one message at a time.
- An error raised by `jobstart` is reported as a notification instead of an
  uncaught Lua error.
- The minimum Neovim version is now stated as 0.10; `:checkhealth speak`
  already relied on 0.10 APIs. The plugin reports an error on older versions
  and CI tests v0.10.0.
- `voice` values are lower-cased and checked against the voice types
  `spd-say` accepts. The documented `"FEMALE1"` style was rejected by
  `spd-say` with "Invalid voice", so speech failed.
- Added the missing `LICENSE` file (GPL-2.0) that the README links to.
- Text starting with `-` (comments, list items, diff lines, `:Speak --stop`)
  is now spoken instead of being parsed as `spd-say` options, by passing a
  `--` end-of-options marker before the text.
- The current-line mapping is now `gss` (doubling the final key) instead of
  `gsgs`, matching the documentation and the `gcc`/`gqq` convention.
- Reconfiguring `keymap` via `setup()` no longer leaves the previous keymap
  dangling.
- `setup()` no longer mutates the caller's options table.
- Charwise motions ending at end-of-line no longer risk an out-of-range
  error; the end column is clamped to the line length.
- `spd-say` output is only reported as an error when the process exits
  non-zero, instead of treating every stderr line (including warnings) as an
  error. A failure to launch `spd-say` is now reported explicitly.

### Changed

- `:Speak` and `:SpeakStop` are now defined at plugin load, so they work
  without calling `setup()`; `setup()` is only needed for keymaps.
- `keymap = false` disables all keymaps (commands still work), keeping the
  built-in `gs` intact.
- Non-string, non-`false` `keymap` values are rejected with a notification.
- The release workflow reuses the CI workflow and fails when the tagged
  version has no `CHANGELOG.md` entry, instead of publishing an empty release.
- README documents every option and the health check.
- CI pins the StyLua version, and `plugin/` is now linted and
  format-checked along with `lua/` and `tests/`.
- Shared `.codespellrc` so CI and pre-commit use the same spell-check config.

## [0.1.0] - 2026-05-20

### Added

- `gs{motion}` operator to speak text covered by any NeoVim motion.
- `gss` convenience mapping to speak the current line.
- `:Speak {text}` command to read an arbitrary string aloud.
- `:SpeakStop` command to cancel current speech-dispatcher playback.
- Speech Dispatcher integration via `spd-say` using async NeoVim jobs.
- Configuration options: `keymap`, `rate`, `pitch`, `volume`, `language`,
  `output_module`, and `voice`, with range validation for numeric options.
- `:checkhealth speak` to verify `spd-say` is installed and the
  speech-dispatcher daemon is reachable.
- Vim help documentation (`:help speak`).
- Pre-commit hooks: trailing whitespace, end-of-file, line endings,
  codespell, StyLua formatting, and luacheck linting.
- Busted unit test suite covering the config and speech modules.
- GitHub Actions CI running lint, formatting, spelling, and tests on
  every push and pull request.

[unreleased]: https://github.com/errestan/speak.nvim/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/errestan/speak.nvim/releases/tag/v0.1.0
