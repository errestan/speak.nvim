local config = require("speak.config")

local M = {}

-- Parse `spd-say --list-output-modules` output into a lookup of module names.
-- The command prints one module per line (some versions append a description),
-- so index both the whole line and its leading token.
local function parse_modules(output)
  local modules = {}
  for line in output:gmatch("[^\r\n]+") do
    modules[line] = true
    local name = line:match("^(%S+)")
    if name then
      modules[name] = true
    end
  end
  return modules
end

function M.check()
  vim.health.start("speak.nvim")

  if vim.fn.executable("spd-say") == 1 then
    vim.health.ok("spd-say found in PATH")
  else
    vim.health.error(
      "spd-say not found in PATH",
      "Install speech-dispatcher: apt install speech-dispatcher  /  dnf install speech-dispatcher"
    )
    return
  end

  local modules_output = vim.fn.system({ "spd-say", "--list-output-modules" })
  if vim.v.shell_error == 0 then
    vim.health.ok("speech-dispatcher daemon is reachable")
  else
    vim.health.warn(
      "speech-dispatcher daemon may not be running",
      "Start it with: speech-dispatcher  (or let spd-say launch it on first use)"
    )
    return
  end

  -- Validate a requested output module against the daemon's list; a module that
  -- is configured but not installed is a common cause of silent failure.
  local output_module = config.options.output_module
  if output_module then
    if parse_modules(modules_output)[output_module] then
      vim.health.ok(("configured output_module '%s' is available"):format(output_module))
    else
      vim.health.warn(
        ("configured output_module '%s' is not in the daemon's module list"):format(output_module),
        "Available modules:\n" .. modules_output
      )
    end
  else
    vim.health.ok("output_module: using the speech-dispatcher default")
  end
end

return M
