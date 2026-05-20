local M = {}

-- Speak text asynchronously via speech-dispatcher.
function M.speak(text)
  if not text or text == "" then
    return
  end

  vim.fn.jobstart({ "spd-say", "--wait", text }, {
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

-- Cancel any currently playing speech.
function M.stop()
  vim.fn.jobstart({ "spd-say", "--stop" }, { detach = false })
end

return M
