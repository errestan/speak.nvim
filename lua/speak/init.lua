local config = require("speak.config")
local speech = require("speak.speech")
local operator = require("speak.operator")

local M = {}

function M.setup(opts)
  config.setup(opts)

  local key = config.options.keymap

  vim.keymap.set("n", key, operator.operator_expr, {
    expr = true,
    desc = "Speak motion text",
  })

  vim.keymap.set("n", key .. key, function()
    speech.speak(vim.api.nvim_get_current_line())
  end, { desc = "Speak current line" })

  pcall(vim.api.nvim_del_user_command, "Speak")
  vim.api.nvim_create_user_command("Speak", function(cmd)
    speech.speak(cmd.args)
  end, { nargs = "+", desc = "Read text aloud via speech-dispatcher" })

  pcall(vim.api.nvim_del_user_command, "SpeakStop")
  vim.api.nvim_create_user_command("SpeakStop", function()
    speech.stop()
  end, { desc = "Stop speech-dispatcher playback" })
end

return M
