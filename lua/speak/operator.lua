local speech = require("speak.speech")

local M = {}

-- Extract buffer text for a selection kind between two positions. Rows are
-- 1-based; columns are 0-based byte offsets, matching what nvim_buf_get_mark
-- returns for the '[' ']' and '< '> marks.
local function extract_text(kind, srow, scol, erow, ecol)
  if kind == "line" then
    local lines = vim.api.nvim_buf_get_lines(0, srow - 1, erow, false)
    return table.concat(lines, " ")
  elseif kind == "block" then
    local lines = {}
    for row = srow, erow do
      local line = vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1] or ""
      -- :sub clamps out-of-range indices, so a '$'-extended block (ecol set to
      -- v:maxcol) reads to end-of-line. Byte-indexed: best-effort for multibyte.
      table.insert(lines, line:sub(scol + 1, ecol + 1))
    end
    return table.concat(lines, " ")
  else -- char
    local last = vim.api.nvim_buf_get_lines(0, erow - 1, erow, false)[1] or ""
    -- The end mark is inclusive; clamp to the line's byte length so motions
    -- ending at end-of-line (or reporting v:maxcol) don't overrun the buffer.
    local endcol = math.min(ecol + 1, #last)
    local lines = vim.api.nvim_buf_get_text(0, srow - 1, scol, erow - 1, endcol, {})
    return table.concat(lines, " ")
  end
end

local function speak_region(kind, start, finish)
  local ok, text = pcall(extract_text, kind, start[1], start[2], finish[1], finish[2])
  if not ok then
    vim.notify("speak.nvim: could not read the selected text", vim.log.levels.ERROR)
    return
  end
  if text and text ~= "" then
    speech.speak(text)
  end
end

-- Called by operatorfunc after the user completes a motion.
function M.operator(type)
  speak_region(type, vim.api.nvim_buf_get_mark(0, "["), vim.api.nvim_buf_get_mark(0, "]"))
end

-- Speak the current visual selection. Map in visual mode via ":<C-u>" (not
-- <Cmd>) so Neovim leaves visual mode and updates the '< '> marks first.
function M.speak_visual()
  local mode = vim.fn.visualmode()
  local kind = (mode == "V") and "line" or (mode == "\22") and "block" or "char"
  speak_region(kind, vim.api.nvim_buf_get_mark(0, "<"), vim.api.nvim_buf_get_mark(0, ">"))
end

-- Set operatorfunc and return g@ so the mapping triggers motion-pending mode.
function M.operator_expr()
  _G.__speak_operator = M.operator
  vim.go.operatorfunc = "v:lua.__speak_operator"
  return "g@"
end

return M
