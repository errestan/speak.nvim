local speech = require("speak.speech")
local operator = require("speak.operator")

local M = {}

M.config = {
  keymap = "gs",
}

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})

  local key = M.config.keymap

  -- Operator: gs<motion> speaks the covered text.
  vim.keymap.set("n", key, operator.operator_expr, {
    expr = true,
    desc = "Speak motion text",
  })

  -- Convenience: gss speaks the current line (mirrors dd/yy/cc pattern).
  vim.keymap.set("n", key .. key, function()
    speech.speak(vim.api.nvim_get_current_line())
  end, { desc = "Speak current line" })

  vim.api.nvim_create_user_command("Speak", function(cmd)
    speech.speak(cmd.args)
  end, { nargs = "+", desc = "Read text aloud via speech-dispatcher" })

  vim.api.nvim_create_user_command("SpeakStop", function()
    speech.stop()
  end, { desc = "Stop speech-dispatcher playback" })
end

return M
