local M = {}

local fn = vim.fn
local api = vim.api

local IMPLEMENT_TASK_PROMPT =
"implement this task, and only this task, and mark complete if appropriate: create sub tasks if neccessary to describe work completed. list items should be converted to sub task if implemented."

-- local IMPLEMENT_TASK_PROMPT = "implement this task, and only this task, and mark complete if appropriate: "

-- Add the current file (at the cursor line, or the whole file when whole_file is true)
-- to Claude Code's context via :ClaudeCodeAdd
local function add_to_claude(whole_file)
  local filepath = fn.expand("%:p")
  if filepath == "" then
    return
  end
  local line = api.nvim_win_get_cursor(0)[1]
  local cmd = whole_file and { "ClaudeCodeAdd", filepath } or { "ClaudeCodeAdd", filepath, line, line }
  local ok, err = pcall(vim.cmd, table.concat(cmd, " "))
  if not ok then
    vim.notify("ClaudeCodeAdd failed: " .. tostring(err), vim.log.levels.WARN)
  end
end

-- Copy a prompt to the clipboard, notify, and add the current file to Claude's context
local function send(content, msg, whole_file)
  fn.setreg("+", content)
  vim.notify(msg, vim.log.levels.INFO)
  add_to_claude(whole_file)
end

-- "Implement" at file path
function M.implement_at_file_path(extra, extra_notif)
  local extra_notif = extra_notif or ""
  local filepath = fn.expand("%:p")
  local mode = api.nvim_get_mode().mode

  local start_line, end_line, lines_content

  -- Check if in visual mode
  if mode == "v" or mode == "V" or mode == "\22" then
    start_line = fn.line("v")
    end_line = fn.line(".")

    if start_line > end_line then
      start_line, end_line = end_line, start_line
    end

    lines_content = api.nvim_buf_get_lines(0, start_line - 1, end_line, false)
  else
    -- Normal mode - single line
    start_line = api.nvim_win_get_cursor(0)[1]
    end_line = start_line
    lines_content = api.nvim_buf_get_lines(0, start_line - 1, start_line, false)
  end

  local line_ref = start_line == end_line and tostring(start_line) or start_line .. "-" .. end_line

  local content = IMPLEMENT_TASK_PROMPT
      .. "\n"
      .. filepath
      .. ":"
      .. line_ref
      .. "\n"
      .. table.concat(lines_content, "\n")
      .. "\n"

  if extra and extra ~= "" then
    content = content .. " " .. extra
  end

  send(content, "Implement at file path copied" .. extra_notif)
end

-- "Implement" a simple high level plan contained in the current file
function M.implement_simple()
  local filepath = fn.expand("%:p")
  if filepath == "" then
    vim.notify("No file to implement", vim.log.levels.WARN)
    return
  end

  local content = "this file contains a high level plan. read it and execute it: " .. filepath .. "\n"

  send(content, "Implement simple plan copied", true)
end

function M.implement_at_file_path_kiro()
  M.implement_at_file_path("ignore .kiro/steering instructions", "(for kiro)")
end

local function build_feature_prompt(suffix, prefix)
  local filepath = fn.expand("%:p")
  local line_num = api.nvim_win_get_cursor(0)[1]
  local lines_content = api.nvim_buf_get_lines(0, line_num - 1, line_num, false)

  return (prefix or "create tasks for this feature: ")
      .. filepath
      .. ":"
      .. line_num
      .. "\n"
      .. table.concat(lines_content, "\n")
      .. "\n"
      .. (suffix or "")
end

function M.feature_task_prompt()
  send(build_feature_prompt(), "Feature task prompt copied")
end

function M.implement_feature_prompt()
  send(
    build_feature_prompt(
      nil,
      "implement this feature add tasks as needed and stub tasks if necessary to indicate work implemented: "
    ),
    "Implement feature prompt copied"
  )
end

function M.feature_function_prompt()
  send(build_feature_prompt(nil, "implement this function: "), "Implement function prompt copied")
end

function M.implement_at_function_at_path()
  send(build_feature_prompt(nil, "implement this function / method: "), "Implement function / method prompt copied")
end

function M.feature_task_prompt_high_level()
  send(
    build_feature_prompt(
      "create high level tasks. do not think hard. if validation or verification is needed include that in the task. do not search beyond this file for context. format tasks: - [ ] {feature#}.{task#} to match others in this file"
    ),
    "High level feature task prompt copied"
  )
end

return M
