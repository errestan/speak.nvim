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
-- :Speak {text} speaks {text}; without {text} it speaks the lines in the range
-- (the current line by default), so :%Speak and :'<,'>Speak work.
vim.api.nvim_create_user_command("Speak", function(cmd)
  local text = cmd.args
  if text == "" then
    local parts = {}
    for _, line in ipairs(vim.api.nvim_buf_get_lines(0, cmd.line1 - 1, cmd.line2, false)) do
      line = vim.trim(line)
      if line ~= "" then
        table.insert(parts, line)
      end
    end
    text = table.concat(parts, " ")
    if text == "" then
      return
    end
  end
  require("speak.speech").speak(text)
end, { nargs = "*", range = true, desc = "Read text or lines aloud via speech-dispatcher" })

vim.api.nvim_create_user_command("SpeakStop", function()
  require("speak.speech").stop()
end, { desc = "Stop speech-dispatcher playback" })
