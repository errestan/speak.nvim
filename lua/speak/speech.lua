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

  local stderr = {}
  local job = vim.fn.jobstart(build_cmd(text), {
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
      if code ~= 0 then
        local msg = "speak.nvim: spd-say exited with code " .. code
        if #stderr > 0 then
          msg = msg .. "\n" .. table.concat(stderr, "\n")
        end
        vim.notify(msg, vim.log.levels.ERROR)
      end
    end,
    detach = false,
  })

  -- jobstart returns 0 (invalid args) or -1 (not executable) on failure.
  if job <= 0 then
    vim.notify("speak.nvim: failed to start spd-say (is it installed?)", vim.log.levels.ERROR)
  end
end

function M.stop()
  vim.fn.jobstart({ "spd-say", "--stop" }, { detach = false })
end

return M
