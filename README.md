# speak.nvim

![CI](https://github.com/errestan/speak.nvim/actions/workflows/ci.yaml/badge.svg)

A NeoVim plugin that reads buffer text aloud using [Speech Dispatcher](https://freebsoft.org/speechd).

## Requirements

- NeoVim 0.10+
- `spd-say` (part of the `speech-dispatcher` package)

```sh
# Debian / Ubuntu
sudo apt install speech-dispatcher

# Fedora
sudo dnf install speech-dispatcher
```

## Installation

Using [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "errestan/speak.nvim",
  config = function()
    require("speak").setup()
  end,
}
```

## Usage

### Operator

`speak.nvim` registers an operator that accepts any NeoVim motion.

| Keymap | Action |
|--------|--------|
| `gs<motion>` | Speak text covered by motion |
| `gss` | Speak current line |
| `gs` (visual) | Speak the current selection |

Examples:

| Key sequence | Speaks |
|--------------|--------|
| `gsiw` | current word |
| `gsap` | current paragraph |
| `gs3j` | next 3 lines |
| `gss` | current line |

### Commands

| Command | Action |
|---------|--------|
| `:Speak <text>` | Speak an arbitrary string |
| `:[range]Speak` | Speak the lines in `[range]` (default: current line), e.g. `:%Speak`, `:'<,'>Speak` |
| `:SpeakStop` | Stop current playback |

## Configuration

The `:Speak` and `:SpeakStop` commands work as soon as the plugin loads;
`setup()` is only needed to register the keymaps.

Pass options to `setup()` to override the defaults:

```lua
require("speak").setup({
  -- Key used as the speak operator (default: "gs").
  -- Doubling the final character speaks the current line (e.g. "gss").
  -- Set to false to register no keymaps (commands still work).
  keymap = "gs",
})
```

> **Note:** the default `gs` overrides NeoVim's built-in `gs` (sleep). Choose
> another key, or set `keymap = false`, to keep the built-in.

## License

[GNU General Public License v2.0](LICENSE)
