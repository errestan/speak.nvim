-- Integration tests that run inside a real Neovim (unlike the busted specs,
-- which use a vim mock). Run with:
--   nvim --headless -u NONE -i NONE -l tests/nvim_integration.lua
-- Exits non-zero if any check fails.

vim.opt.runtimepath:append(vim.fn.getcwd())

-- Write lines directly rather than with print(), which in headless mode does
-- not always end a message with a newline.
local function say(line)
  io.stdout:write(line, "\n")
end

local failures = 0
local function check(name, cond)
  if cond then
    say("ok   - " .. name)
  else
    failures = failures + 1
    say("FAIL - " .. name)
  end
end

local function feed(keys)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "x", false)
end

-- A fake spd-say on PATH so the real job/queue code runs without audio. Each
-- invocation appends its arguments (separated by \1) and a \0 to the log.
-- SPEAK_FAKE_SLEEP makes speaking calls block, to test stopping mid-speech;
-- SPEAK_FAKE_STOP_SLEEP delays --stop before it is logged.
local fake_dir = vim.fn.tempname()
vim.fn.mkdir(fake_dir, "p")
local fake_log = fake_dir .. "/log"
vim.fn.writefile({
  "#!/bin/sh",
  'if [ "$1" = "--list-output-modules" ]; then printf "espeak-ng\\ndummy\\n"; exit 0; fi',
  'if [ "$1" = "--stop" ] && [ -n "$SPEAK_FAKE_STOP_SLEEP" ]; then sleep "$SPEAK_FAKE_STOP_SLEEP"; fi',
  'for a in "$@"; do printf "%s\\001" "$a" >> "$SPEAK_FAKE_LOG"; done',
  'printf "\\000" >> "$SPEAK_FAKE_LOG"',
  'if [ "$1" != "--stop" ] && [ -n "$SPEAK_FAKE_SLEEP" ]; then sleep "$SPEAK_FAKE_SLEEP"; fi',
}, fake_dir .. "/spd-say")
vim.fn.setfperm(fake_dir .. "/spd-say", "rwx------")
vim.env.PATH = fake_dir .. ":" .. vim.env.PATH
vim.env.SPEAK_FAKE_LOG = fake_log

-- Return the logged invocations as lists of arguments, and clear the log.
local function fake_calls()
  local f = io.open(fake_log, "rb")
  local calls = {}
  if f then
    local data = f:read("*a")
    f:close()
    os.remove(fake_log)
    for call in data:gmatch("([^%z]*)%z") do
      local args = {}
      for a in call:gmatch("([^\1]*)\1") do
        table.insert(args, a)
      end
      table.insert(calls, args)
    end
  end
  return calls
end

local notifications = {}
local real_notify = vim.notify
vim.notify = function(msg, level)
  table.insert(notifications, { msg = msg, level = level })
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

local speech = require("speak.speech")
local function wait_idle()
  return vim.wait(10000, function()
    return not speech.is_speaking()
  end, 10)
end

-- :Speak goes through the real job with text after the -- marker.
vim.cmd("Speak --stop is spoken")
wait_idle()
local calls = fake_calls()
check(":Speak runs spd-say once", #calls == 1)
check(
  ":Speak passes text after --",
  calls[1] and calls[1][#calls[1]] == "--stop is spoken" and calls[1][#calls[1] - 1] == "--"
)

-- Text longer than the kernel's 128 KiB argument limit is spoken in chunks.
local long = string.rep("lorem ipsum dolor sit amet ", 12000) -- ~320 KB
notifications = {}
local ok_long = pcall(speech.speak, long)
check("long text does not raise", ok_long)
check("long text finishes", wait_idle())
calls = fake_calls()
local spoken, within = {}, true
for _, args in ipairs(calls) do
  table.insert(spoken, args[#args])
  within = within and #args[#args] <= speech.max_chunk
end
check("long text is split into several calls", #calls > 1)
check("every chunk is within the limit", within)
check("chunks reassemble to the original text", table.concat(spoken, " ") == vim.trim(long))
check("long text raises no notifications", #notifications == 0)

-- :SpeakStop stops the current chunk and drops the rest of the queue.
vim.env.SPEAK_FAKE_SLEEP = "5"
notifications = {}
speech.speak(string.rep("x ", speech.max_chunk)) -- two chunks
vim.wait(2000, function()
  local f = io.open(fake_log, "rb")
  if f then
    f:close()
  end
  return f ~= nil
end, 10)
vim.cmd("SpeakStop")
check("nothing is queued after :SpeakStop", not speech.is_speaking())
vim.wait(500, function()
  return false
end)
calls = fake_calls()
local texts, stops = 0, 0
for _, args in ipairs(calls) do
  if args[1] == "--stop" then
    stops = stops + 1
  else
    texts = texts + 1
  end
end
check(":SpeakStop sends spd-say --stop", stops == 1)
check(":SpeakStop prevents the second chunk", texts == 1)
check("killed job reports no error", #notifications == 0)
vim.env.SPEAK_FAKE_SLEEP = nil

-- Speech started right after :SpeakStop must reach spd-say after the --stop,
-- or the daemon would stop it too. A slow --stop makes a race show up.
fake_calls()
vim.env.SPEAK_FAKE_STOP_SLEEP = "0.3"
vim.cmd("SpeakStop")
speech.speak("after the stop")
wait_idle()
vim.env.SPEAK_FAKE_STOP_SLEEP = nil
calls = fake_calls()
check(
  "speech after :SpeakStop is sent after spd-say --stop",
  #calls == 2 and calls[1][1] == "--stop" and calls[2][#calls[2]] == "after the stop"
)

-- :checkhealth reports a configured output module as available or missing.
-- Call the check directly and capture what it reports: since Neovim 0.13,
-- :checkhealth fills its buffer asynchronously, so reading it is unreliable.
local function health_report()
  local lines = {}
  local saved = {}
  for _, kind in ipairs({ "start", "ok", "info", "warn", "error" }) do
    saved[kind] = vim.health[kind]
    vim.health[kind] = function(msg)
      table.insert(lines, kind:upper() .. " " .. msg)
    end
  end
  local ok, err = pcall(require("speak.health").check)
  for kind, fn in pairs(saved) do
    vim.health[kind] = fn
  end
  assert(ok, err)
  return table.concat(lines, "\n")
end
local config = require("speak.config")
config.setup({ output_module = "espeak-ng" })
local report = health_report()
check("health finds spd-say", report:find("spd%-say found") ~= nil)
check("health accepts an installed module", report:find("OK configured output_module 'espeak%-ng' is available") ~= nil)
config.setup({ output_module = "nonexistent" })
report = health_report()
check(
  "health warns about a missing module",
  report:find("WARN configured output_module 'nonexistent' is not in the daemon's module list") ~= nil
)
speak.setup()

vim.notify = real_notify

-- Capture what would be spoken instead of shelling out to spd-say.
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

-- a count on the line mapping speaks that many lines
vim.api.nvim_win_set_cursor(0, { 1, 0 })
captured = nil
feed("2gss")
check("2gss speaks two lines", captured == "hello world second line")

-- "." repeats the line mapping (with its count) and the operator
vim.api.nvim_win_set_cursor(0, { 3, 0 })
feed("gss")
vim.api.nvim_win_set_cursor(0, { 1, 0 })
captured = nil
feed(".")
check(". repeats gss", captured == "hello world")

vim.api.nvim_win_set_cursor(0, { 2, 0 })
feed("gsiw")
vim.api.nvim_win_set_cursor(0, { 3, 0 })
captured = nil
feed(".")
check(". repeats gsiw", captured == "third")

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

-- multibyte text: whole characters only, and blocks use screen columns
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "un thé noir", "ab", "日本語 テキスト" })

vim.api.nvim_win_set_cursor(0, { 3, 0 })
captured = nil
feed("gsl")
check("gsl on a multibyte character speaks the whole character", captured == "日")

vim.api.nvim_win_set_cursor(0, { 1, 3 })
captured = nil
feed("vllgs")
check("visual selection ending on a multibyte character includes it", captured == "thé")

vim.o.selection = "exclusive"
vim.api.nvim_win_set_cursor(0, { 1, 3 })
captured = nil
feed("gse")
check("operator ignores 'selection'=exclusive", captured == "thé")
captured = nil
feed("vllgs")
check("visual selection respects 'selection'=exclusive", captured == "th")
vim.o.selection = "inclusive"

-- Block from screen column 4 ("t" in line 1) to column 6 (the end of the
-- double-width 語 in line 3): "thé", nothing from the short line 2, and 語
-- but not 本 (columns 3-4, only half inside the block).
vim.api.nvim_win_set_cursor(0, { 1, 3 })
captured = nil
feed("<C-v>")
vim.api.nvim_win_set_cursor(0, { 3, 6 }) -- byte 6 is the first byte of 語
feed("gs")
check("blockwise selection uses screen columns", captured == "thé 語")

vim.api.nvim_win_set_cursor(0, { 1, 3 })
captured = nil
feed("<C-v>jj$gs")
check("$-extended block reads to each line's end without padding", captured == "thé noir 語 テキスト")

vim.api.nvim_buf_set_lines(0, 0, -1, false, { "    indented", "", "  text" })
vim.api.nvim_win_set_cursor(0, { 1, 0 })
captured = nil
feed("gs2j")
check("linewise speech drops indentation and blank lines", captured == "indented text")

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
  say(failures .. " check(s) failed")
  vim.cmd("cquit 1")
end
say("all integration checks passed")
