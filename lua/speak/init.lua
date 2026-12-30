local config = require("speak.config")
local operator = require("speak.operator")

local M = {}

-- { mode, lhs } pairs mapped by the most recent setup() call, so a reconfigure
-- can remove them before mapping the new key (otherwise a changed keymap would
-- leave the old one dangling and still shadowing whatever it clobbered).
local mapped_keys = {}

local function clear_keymaps()
  for _, m in ipairs(mapped_keys) do
    pcall(vim.keymap.del, m[1], m[2])
  end
  mapped_keys = {}
end

function M.setup(opts)
  config.setup(opts)

  clear_keymaps()

  local key = config.options.keymap
  -- keymap = false (or any non-string) opts out of keymaps entirely; the
  -- :Speak / :SpeakStop commands remain available via plugin/speak.lua.
  if type(key) ~= "string" then
    return
  end

  vim.keymap.set("n", key, operator.operator_expr, {
    expr = true,
    desc = "Speak motion text",
  })

  -- ":<C-u>" (not <Cmd>) so Neovim leaves visual mode and updates '< '> before
  -- speak_visual() reads them.
  vim.keymap.set("x", key, ":<C-u>lua require('speak.operator').speak_visual()<CR>", {
    silent = true,
    desc = "Speak selection",
  })

  -- Double the final character to speak the current line, matching the
  -- gcc/gqq convention (e.g. "gs" -> "gss"). Going through the operator with
  -- the "_" motion makes a count speak that many lines (3gss) and lets "."
  -- repeat it.
  local line_key = key .. key:sub(-1)
  vim.keymap.set("n", line_key, function()
    return operator.operator_expr() .. "_"
  end, { expr = true, desc = "Speak current line" })

  mapped_keys = { { "n", key }, { "x", key }, { "n", line_key } }
end

return M
