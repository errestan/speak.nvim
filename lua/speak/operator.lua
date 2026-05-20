local speech = require("speak.speech")

local M = {}

local function get_motion_text(type)
  local start = vim.api.nvim_buf_get_mark(0, "[")
  local finish = vim.api.nvim_buf_get_mark(0, "]")

  if type == "line" then
    local lines = vim.api.nvim_buf_get_lines(0, start[1] - 1, finish[1], false)
    return table.concat(lines, " ")
  elseif type == "char" then
    local lines = vim.api.nvim_buf_get_text(
      0,
      start[1] - 1, start[2],
      finish[1] - 1, finish[2] + 1,
      {}
    )
    return table.concat(lines, " ")
  elseif type == "block" then
    local lines = {}
    for row = start[1], finish[1] do
      local line = vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1] or ""
      table.insert(lines, line:sub(start[2] + 1, finish[2] + 1))
    end
    return table.concat(lines, " ")
  end
end

-- Called by operatorfunc after the user completes a motion.
function M.operator(type)
  local text = get_motion_text(type)
  if text and text ~= "" then
    speech.speak(text)
  end
end

-- Set operatorfunc and return g@ so the mapping triggers motion-pending mode.
function M.operator_expr()
  _G.__speak_operator = M.operator
  vim.go.operatorfunc = "v:lua.__speak_operator"
  return "g@"
end

return M
