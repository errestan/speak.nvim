local speech = require("speak.speech")

local M = {}

M.config = {}

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})

  vim.api.nvim_create_user_command("Speak", function(cmd)
    speech.speak(cmd.args)
  end, { nargs = "+", desc = "Read text aloud via speech-dispatcher" })

  vim.api.nvim_create_user_command("SpeakStop", function()
    speech.stop()
  end, { desc = "Stop speech-dispatcher playback" })
end

return M
