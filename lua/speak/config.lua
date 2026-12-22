local M = {}

M.defaults = {
  keymap = "gs",
  rate = nil, -- speech rate: -100 (slowest) to 100 (fastest)
  pitch = nil, -- voice pitch: -100 (lowest) to 100 (highest)
  volume = nil, -- output volume: -100 (quietest) to 100 (loudest)
  language = nil, -- language code, e.g. "en", "fr", "de"
  output_module = nil, -- speech-dispatcher output module, e.g. "espeak-ng"
  voice = nil, -- voice type, e.g. "male1", "female1" (see M.voices)
  interrupt = false, -- stop current speech when new speech starts, instead of queueing
}

-- Voice types spd-say accepts. It compares them case-sensitively in lower
-- case, so "MALE1" is rejected with "Invalid voice"; setup() lower-cases.
M.voices = { "male1", "male2", "male3", "female1", "female2", "female3", "child_male", "child_female" }

M.options = vim.deepcopy(M.defaults)

local function validate_range(name, value)
  if value == nil then
    return true
  end
  if type(value) ~= "number" then
    vim.notify(("speak.nvim: '%s' must be a number"):format(name), vim.log.levels.ERROR)
    return false
  end
  if value < -100 or value > 100 then
    vim.notify(("speak.nvim: '%s' must be between -100 and 100"):format(name), vim.log.levels.ERROR)
    return false
  end
  return true
end

function M.setup(opts)
  -- Copy so validation never mutates the caller's table.
  opts = vim.deepcopy(opts or {})

  for _, name in ipairs({ "rate", "pitch", "volume" }) do
    if not validate_range(name, opts[name]) then
      opts[name] = nil
    end
  end

  if opts.voice ~= nil then
    local voice = type(opts.voice) == "string" and opts.voice:lower() or nil
    if voice and vim.tbl_contains(M.voices, voice) then
      opts.voice = voice
    else
      vim.notify(("speak.nvim: 'voice' must be one of: %s"):format(table.concat(M.voices, ", ")), vim.log.levels.ERROR)
      opts.voice = nil
    end
  end

  if opts.interrupt ~= nil and type(opts.interrupt) ~= "boolean" then
    vim.notify("speak.nvim: 'interrupt' must be true or false", vim.log.levels.ERROR)
    opts.interrupt = nil
  end

  if opts.keymap ~= nil and type(opts.keymap) ~= "string" and opts.keymap ~= false then
    vim.notify("speak.nvim: 'keymap' must be a string or false", vim.log.levels.ERROR)
    opts.keymap = nil
  end

  M.options = vim.tbl_deep_extend("force", M.defaults, opts)
end

return M
