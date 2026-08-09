-- Integration tests that run inside a real Neovim (unlike the busted specs,
-- which use a vim mock). Run with:
--   nvim --headless -u NONE -i NONE -l tests/nvim_integration.lua
-- Exits non-zero if any check fails.

vim.opt.runtimepath:append(vim.fn.getcwd())

local failures = 0
local function check(name, cond)
  if cond then
    print("ok   - " .. name)
  else
    failures = failures + 1
    print("FAIL - " .. name)
  end
end

local function feed(keys)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "x", false)
end

-- Simulate the plugin being sourced from the runtimepath (-u NONE skips this).
vim.cmd("runtime! plugin/speak.lua")

-- Commands must exist without ever calling setup().
check(":Speak exists before setup", vim.fn.exists(":Speak") == 2)
check(":SpeakStop exists before setup", vim.fn.exists(":SpeakStop") == 2)

local speak = require("speak")
speak.setup()

check("health module exposes check()", type(require("speak.health").check) == "function")

check("gs operator mapped (n)", vim.fn.maparg("gs", "n") ~= "")
check("gss line mapped (n)", vim.fn.maparg("gss", "n") ~= "")
check("gs selection mapped (x)", vim.fn.maparg("gs", "x") ~= "")

-- Capture what would be spoken instead of shelling out to spd-say.
local speech = require("speak.speech")
local captured
speech.speak = function(text)
  captured = text
end

vim.api.nvim_buf_set_lines(0, 0, -1, false, { "hello world", "second line", "third line" })

-- charwise motion (inner word)
vim.api.nvim_win_set_cursor(0, { 1, 0 })
captured = nil
feed("gsiw")
check("gsiw speaks the word", captured == "hello")

-- linewise motion (operator over two lines, joined by space)
vim.api.nvim_win_set_cursor(0, { 1, 0 })
captured = nil
feed("gsj")
check("gsj joins two lines", captured == "hello world second line")

-- current-line convenience mapping
vim.api.nvim_win_set_cursor(0, { 2, 0 })
captured = nil
feed("gss")
check("gss speaks the current line", captured == "second line")

-- visual selection
vim.api.nvim_win_set_cursor(0, { 3, 0 })
captured = nil
feed("viwgs")
check("visual gs speaks the selection", captured == "third")

-- charwise ending at end-of-line must not error (clamped end column)
vim.api.nvim_win_set_cursor(0, { 1, 0 })
captured = nil
local ok = pcall(feed, "gs$")
check("gs$ to end-of-line does not error", ok and captured == "hello world")

-- keymap = false disables keymaps but keeps the commands
speak.setup({ keymap = false })
check("keymap=false removes gs (n)", vim.fn.maparg("gs", "n") == "")
check("keymap=false removes gs (x)", vim.fn.maparg("gs", "x") == "")
check("keymap=false removes gss (n)", vim.fn.maparg("gss", "n") == "")
check("commands survive keymap=false", vim.fn.exists(":Speak") == 2)

-- reconfiguring the keymap cleans up the previous mapping
speak.setup({ keymap = "gs" })
speak.setup({ keymap = "<localleader>z" })
check("old gs removed after rebind", vim.fn.maparg("gs", "n") == "")
check("new keymap mapped after rebind", vim.fn.maparg("<localleader>z", "n") ~= "")

if failures > 0 then
  print(failures .. " check(s) failed")
  vim.cmd("cquit 1")
end
print("all integration checks passed")
