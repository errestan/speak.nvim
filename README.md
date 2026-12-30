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
| `gss` | Speak current line (`3gss` speaks three lines) |
| `gs` (visual) | Speak the current selection |

Examples:

| Key sequence | Speaks |
|--------------|--------|
| `gsiw` | current word |
| `gsap` | current paragraph |
| `gs3j` | next 3 lines |
| `gss` | current line |
| `3gss` | current line and the two below |

Like other operators, `.` repeats the last `gs` command.

### Commands

| Command | Action |
|---------|--------|
| `:Speak <text>` | Speak an arbitrary string |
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

Speech options are passed to `spd-say`; leave any of them unset to use the
Speech Dispatcher default.

| Option | Type | Description |
|--------|------|-------------|
| `rate` | number, -100 to 100 | Speech rate |
| `pitch` | number, -100 to 100 | Voice pitch |
| `volume` | number, -100 to 100 | Output volume |
| `language` | string | Language code, e.g. `"en"`, `"fr"` |
| `output_module` | string | Synthesiser, e.g. `"espeak-ng"` (see `spd-say -O`) |
| `voice` | string | `"male1"`–`"male3"`, `"female1"`–`"female3"`, `"child_male"`, `"child_female"` |

```lua
require("speak").setup({
  keymap = "<leader>s",
  rate = 20,
  language = "en",
  output_module = "espeak-ng",
  voice = "female1",
})
```

See `:help speak-config` for details.

## Health check

Run `:checkhealth speak` to check that `spd-say` is installed, the Speech
Dispatcher daemon is reachable, and any configured `output_module` exists.

## License

[GNU General Public License v2.0](LICENSE)
