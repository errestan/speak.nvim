local speech = require("speak.speech")

local M = {}

-- getregion() region types for each operatorfunc / visualmode() kind.
local region_type = { char = "v", line = "V", block = "\22" }

-- Read the text between two marks as one line for speech. getregion() handles
-- multibyte characters, screen columns for blocks (including '$'-extended
-- blocks) and 'selection'. Lines are trimmed, which drops indentation and the
-- padding getregion() adds to short lines in a block, and empty ones skipped.
local function region_text(kind, start_mark, end_mark, opts)
  opts = vim.tbl_extend("force", { type = region_type[kind] or "v" }, opts or {})
  local parts = {}
  for _, line in ipairs(vim.fn.getregion(vim.fn.getpos(start_mark), vim.fn.getpos(end_mark), opts)) do
    line = vim.trim(line)
    if line ~= "" then
      table.insert(parts, line)
    end
  end
  return table.concat(parts, " ")
end

local function speak_region(...)
  local ok, text = pcall(region_text, ...)
  if not ok then
    vim.notify("speak.nvim: could not read the selected text", vim.log.levels.ERROR)
    return
  end
  if text and text ~= "" then
    speech.speak(text)
  end
end

-- Called by operatorfunc after the user completes a motion. The '] mark is
-- always inclusive here, whatever 'selection' is set to.
function M.operator(type)
  speak_region(type, "'[", "']", { exclusive = false })
end

-- Speak the current visual selection. Map in visual mode via ":<C-u>" (not
-- <Cmd>) so Neovim leaves visual mode and updates the '< '> marks first.
function M.speak_visual()
  local mode = vim.fn.visualmode()
  local kind = (mode == "V") and "line" or (mode == "\22") and "block" or "char"
  speak_region(kind, "'<", "'>")
end

-- Set operatorfunc and return g@ so the mapping triggers motion-pending mode.
function M.operator_expr()
  _G.__speak_operator = M.operator
  vim.go.operatorfunc = "v:lua.__speak_operator"
  return "g@"
end

return M
