local M = {}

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

  local result = vim.fn.system({ "spd-say", "--list-output-modules" })
  if vim.v.shell_error == 0 then
    vim.health.ok("speech-dispatcher daemon is reachable")
  else
    vim.health.warn(
      "speech-dispatcher daemon may not be running",
      "Start it with: speech-dispatcher  (or let spd-say launch it on first use)"
    )
  end
end

return M
