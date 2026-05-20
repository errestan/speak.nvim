# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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
