-- Minimal vim global mock for running unit tests outside NeoVim.
local M = {}

local log_levels = { DEBUG = 0, INFO = 1, WARN = 2, ERROR = 3 }

local function deep_copy(orig)
  local copy
  if type(orig) == "table" then
    copy = {}
    for k, v in pairs(orig) do
      copy[deep_copy(k)] = deep_copy(v)
    end
    setmetatable(copy, getmetatable(orig))
  else
    copy = orig
  end
  return copy
end

local function tbl_deep_extend(behaviour, ...)
  assert(behaviour == "force", "only 'force' behaviour is mocked")
  local result = {}
  for _, tbl in ipairs({ ... }) do
    for k, v in pairs(tbl) do
      if type(v) == "table" and type(result[k]) == "table" then
        result[k] = tbl_deep_extend("force", result[k], v)
      else
        result[k] = v
      end
    end
  end
  return result
end

local function tbl_contains(tbl, value)
  for _, v in ipairs(tbl) do
    if v == value then
      return true
    end
  end
  return false
end

local next_job_id = 1

local function jobstart(cmd, opts)
  if M.jobstart_error then
    error(M.jobstart_error)
  end
  -- Like Neovim: an empty Lua table converts to a list, not a dictionary.
  if type(opts) == "table" and next(opts) == nil then
    error("Vim:E475: Invalid argument: expected dictionary")
  end
  M.last_jobstart = cmd
  M.last_jobstart_opts = opts
  M.jobstarts = M.jobstarts or {}
  table.insert(M.jobstarts, { cmd = cmd, opts = opts })
  if M.jobstart_return then
    return M.jobstart_return
  end
  next_job_id = next_job_id + 1
  return next_job_id
end

local function jobstop(id)
  M.jobstops = M.jobstops or {}
  table.insert(M.jobstops, id)
  return 1
end

local function notify(msg, level)
  -- Store notifications so tests can inspect them.
  M.notifications = M.notifications or {}
  table.insert(M.notifications, { msg = msg, level = level })
end

function M.install()
  _G.vim = {
    deepcopy = deep_copy,
    tbl_deep_extend = tbl_deep_extend,
    tbl_contains = tbl_contains,
    log = { levels = log_levels },
    notify = notify,
    fn = {
      jobstart = jobstart,
      jobstop = jobstop,
    },
  }
end

function M.reset()
  M.notifications = {}
  M.last_jobstart = nil
  M.last_jobstart_opts = nil
  M.jobstarts = {}
  M.jobstops = {}
  M.jobstart_return = nil
  M.jobstart_error = nil
  if _G.vim then
    _G.vim.fn.jobstart = jobstart
    _G.vim.fn.jobstop = jobstop
    _G.vim.notify = notify
  end
end

return M
