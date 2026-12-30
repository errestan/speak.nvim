if vim.g.loaded_speak then
  return
end
vim.g.loaded_speak = true

if vim.fn.has("nvim-0.10") == 0 then
  vim.notify("speak.nvim requires Neovim 0.10 or later", vim.log.levels.ERROR)
  return
end

-- Commands are always available, even without calling setup(). They require the
-- Lua core lazily so merely being on the runtimepath costs nothing at startup.
vim.api.nvim_create_user_command("Speak", function(cmd)
  require("speak.speech").speak(cmd.args)
end, { nargs = "+", desc = "Read text aloud via speech-dispatcher" })

vim.api.nvim_create_user_command("SpeakStop", function()
  require("speak.speech").stop()
end, { desc = "Stop speech-dispatcher playback" })
