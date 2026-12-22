local config = require("speak.config")

local M = {}

-- Text is passed to spd-say as a single argv entry, and Linux caps one argument
-- at 128 KiB (MAX_ARG_STRLEN). Longer text is split into chunks well below that
-- and spoken one after another.
M.max_chunk = 8192

-- Chunks waiting to be spoken, in order, and the job currently speaking. Only
-- one spd-say runs at a time, so speech-dispatcher holds at most one of our
-- messages and :SpeakStop can stop everything by clearing the queue and
-- stopping that one message.
local queue = {}
local current = nil

-- Number of `spd-say --stop` processes still running. New speech waits for
-- them: started earlier, it could reach the daemon first and be stopped too.
local stopping = 0

local function build_cmd(text)
  local opts = config.options
  local cmd = { "spd-say", "--wait" }

  if opts.rate then
    table.insert(cmd, "--rate=" .. opts.rate)
  end
  if opts.pitch then
    table.insert(cmd, "--pitch=" .. opts.pitch)
  end
  if opts.volume then
    table.insert(cmd, "--volume=" .. opts.volume)
  end
  if opts.language then
    table.insert(cmd, "--language=" .. opts.language)
  end
  if opts.output_module then
    table.insert(cmd, "--output-module=" .. opts.output_module)
  end
  if opts.voice then
    table.insert(cmd, "--voice-type=" .. opts.voice)
  end
  if opts.synthesis_voice then
    table.insert(cmd, "--synthesis-voice=" .. opts.synthesis_voice)
  end
  if opts.punctuation then
    table.insert(cmd, "--punctuation-mode=" .. opts.punctuation)
  end

  -- End-of-options marker so text starting with '-' (comments, list items,
  -- diff lines, ':Speak --stop') is treated as speech, not as spd-say flags.
  table.insert(cmd, "--")
  table.insert(cmd, text)
  return cmd
end

-- Split text into chunks of at most `max` bytes, breaking at the last
-- whitespace before the limit. A run with no whitespace is cut at the limit,
-- backing off so a multibyte UTF-8 character is never split.
function M.split(text, max)
  max = max or M.max_chunk
  local chunks = {}
  local i, n = 1, #text

  local function add(s)
    s = s:match("^%s*(.-)%s*$")
    if s ~= "" then
      table.insert(chunks, s)
    end
  end

  while n - i + 1 > max do
    local seg = text:sub(i, i + max - 1)
    local cut = seg:match(".*()%s")
    if cut and cut > 1 then
      cut = i + cut - 1
    else
      cut = i + max - 1
      -- Bytes 0x80-0xBF continue a UTF-8 sequence; don't end a chunk before one.
      while cut > i do
        local b = text:byte(cut + 1)
        if not b or b < 0x80 or b > 0xBF then
          break
        end
        cut = cut - 1
      end
    end
    add(text:sub(i, cut))
    i = cut + 1
  end
  add(text:sub(i))
  return chunks
end

local function fail(msg)
  -- Later chunks would fail the same way; drop them rather than repeat the error.
  queue = {}
  vim.notify(msg, vim.log.levels.ERROR)
end

local function run_next()
  if current or stopping > 0 or #queue == 0 then
    return
  end

  local text = table.remove(queue, 1)
  local entry = { cancelled = false }
  local stderr = {}

  local ok, job = pcall(vim.fn.jobstart, build_cmd(text), {
    on_stderr = function(_, data)
      -- Buffer stderr; spd-say can emit non-fatal warnings, so only surface it
      -- if the process actually fails (checked in on_exit).
      for _, line in ipairs(data) do
        if line ~= "" then
          table.insert(stderr, line)
        end
      end
    end,
    on_exit = function(_, code)
      if current == entry then
        current = nil
      end
      if entry.cancelled then
        return
      end
      if code ~= 0 then
        local msg = "speak.nvim: spd-say exited with code " .. code
        if #stderr > 0 then
          msg = msg .. "\n" .. table.concat(stderr, "\n")
        end
        fail(msg)
        return
      end
      run_next()
    end,
  })

  if not ok then
    -- jobstart raises (rather than returning -1) for errors such as E903.
    fail("speak.nvim: failed to start spd-say: " .. tostring(job))
    return
  end
  -- jobstart returns 0 (invalid args) or -1 (not executable) on failure.
  if job <= 0 then
    fail("speak.nvim: failed to start spd-say (is it installed?)")
    return
  end

  entry.job = job
  current = entry
end

function M.speak(text)
  if not text or text == "" then
    return
  end
  for _, chunk in ipairs(M.split(text)) do
    table.insert(queue, chunk)
  end
  run_next()
end

function M.stop()
  queue = {}
  if current then
    current.cancelled = true
    -- Kill our client too, in case it has not handed its message to the daemon
    -- yet (in which case --stop below would have nothing to stop).
    pcall(vim.fn.jobstop, current.job)
    current = nil
  end
  stopping = stopping + 1
  local ok, job = pcall(vim.fn.jobstart, { "spd-say", "--stop" }, {
    on_exit = function()
      stopping = stopping - 1
      run_next()
    end,
  })
  if not ok or job <= 0 then
    stopping = stopping - 1
  end
end

-- Forget all queue and job state. For tests only.
function M._reset()
  queue = {}
  current = nil
  stopping = 0
end

-- True while speech from this plugin is playing or queued.
function M.is_speaking()
  return current ~= nil or #queue > 0
end

return M
