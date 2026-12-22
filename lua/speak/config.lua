local M = {}

M.defaults = {
  keymap = "gs",
  rate = nil, -- speech rate: -100 (slowest) to 100 (fastest)
  pitch = nil, -- voice pitch: -100 (lowest) to 100 (highest)
  volume = nil, -- output volume: -100 (quietest) to 100 (loudest)
  language = nil, -- language code, e.g. "en", "fr", "de"
  output_module = nil, -- speech-dispatcher output module, e.g. "espeak-ng"
  voice = nil, -- voice type, e.g. "male1", "female1" (see M.voices)
  synthesis_voice = nil, -- a specific synthesiser voice, e.g. "English (Great Britain)" (spd-say -L)
  punctuation = nil, -- how much punctuation to read: see M.punctuation_modes
}

-- Voice types spd-say accepts. It compares them case-sensitively in lower
-- case, so "MALE1" is rejected with "Invalid voice"; setup() lower-cases.
M.voices = { "male1", "male2", "male3", "female1", "female2", "female3", "child_male", "child_female" }

-- Punctuation modes spd-say accepts, also lower case only.
M.punctuation_modes = { "none", "some", "most", "all" }

-- Every option setup() accepts; most default to nil, so M.defaults can't tell.
local known = {
  keymap = true,
  rate = true,
  pitch = true,
  volume = true,
  language = true,
  output_module = true,
  voice = true,
  synthesis_voice = true,
  punctuation = true,
}

-- Options passed to spd-say as free-form strings.
local string_options = { "language", "output_module", "synthesis_voice" }

M.options = vim.deepcopy(M.defaults)

local function err(msg, ...)
  vim.notify("speak.nvim: " .. msg:format(...), vim.log.levels.ERROR)
end

-- spd-say reads only the integer part ("20.5" quietly becomes 20), so require
-- a whole number rather than silently using a different value.
local function valid_range(name, value)
  if type(value) ~= "number" or value % 1 ~= 0 then
    err("'%s' must be a whole number", name)
    return false
  end
  if value < -100 or value > 100 then
    err("'%s' must be between -100 and 100", name)
    return false
  end
  return true
end

-- Accept any case of a value from `allowed`, returning the lower-case form.
local function one_of(name, value, allowed)
  local lower = type(value) == "string" and value:lower() or nil
  if lower and vim.tbl_contains(allowed, lower) then
    return lower
  end
  err("'%s' must be one of: %s", name, table.concat(allowed, ", "))
  return nil
end

function M.setup(opts)
  -- Copy so validation never mutates the caller's table.
  opts = vim.deepcopy(opts or {})

  -- Catch typos such as `speed = 20`, which would otherwise be ignored.
  for key in pairs(opts) do
    if not known[key] then
      vim.notify(("speak.nvim: unknown option '%s' ignored"):format(tostring(key)), vim.log.levels.WARN)
      opts[key] = nil
    end
  end

  for _, name in ipairs({ "rate", "pitch", "volume" }) do
    if opts[name] ~= nil and not valid_range(name, opts[name]) then
      opts[name] = nil
    end
  end

  for _, name in ipairs(string_options) do
    if opts[name] ~= nil and (type(opts[name]) ~= "string" or opts[name] == "") then
      err("'%s' must be a non-empty string", name)
      opts[name] = nil
    end
  end

  if opts.voice ~= nil then
    opts.voice = one_of("voice", opts.voice, M.voices)
  end
  if opts.punctuation ~= nil then
    opts.punctuation = one_of("punctuation", opts.punctuation, M.punctuation_modes)
  end

  if opts.keymap ~= nil and type(opts.keymap) ~= "string" and opts.keymap ~= false then
    err("'keymap' must be a string or false")
    opts.keymap = nil
  end

  M.options = vim.tbl_deep_extend("force", M.defaults, opts)
end

return M
