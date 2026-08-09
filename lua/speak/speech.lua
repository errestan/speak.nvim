local config = require("speak.config")

local M = {}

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

  -- End-of-options marker so text starting with '-' (comments, list items,
  -- diff lines, ':Speak --stop') is treated as speech, not as spd-say flags.
  table.insert(cmd, "--")
  table.insert(cmd, text)
  return cmd
end

function M.speak(text)
  if not text or text == "" then
    return
  end

  vim.fn.jobstart(build_cmd(text), {
    on_stderr = function(_, data)
      for _, line in ipairs(data) do
        if line ~= "" then
          vim.notify("speak.nvim: " .. line, vim.log.levels.ERROR)
        end
      end
    end,
    detach = false,
  })
end

function M.stop()
  vim.fn.jobstart({ "spd-say", "--stop" }, { detach = false })
end

return M
