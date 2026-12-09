local M = {}

local fn = vim.fn
local api = vim.api

local IMPLEMENT_TASK_PROMPT =
"implement this task, and only this task, and mark complete if appropriate: create sub tasks if neccessary to describe work completed. list items should be converted to sub task if implemented."

-- local IMPLEMENT_TASK_PROMPT = "implement this task, and only this task, and mark complete if appropriate: "

local POLL_MS = 200
local STARTUP_TIMEOUT_MS = 30000
-- Time between Claude connecting and its input box accepting text
local READY_DELAY_MS = 1000

-- Type text into the Claude Code terminal and submit it, starting Claude first if needed
local function submit_to_claude(text)
  local terminal = require("claudecode.terminal")
  local running = terminal.get_active_terminal_bufnr() ~= nil

  local function submit()
    if not terminal.send_to_terminal(vim.trim(text)) then
      vim.notify("Could not send to Claude, prompt is still on the clipboard", vim.log.levels.WARN)
    end
  end

  -- Opens or reveals the terminal without leaving the current window
  terminal.ensure_visible()

  if running then
    submit()
    return
  end

  local waited = 0
  local function wait_for_claude()
    if require("claudecode").is_claude_connected() then
      vim.defer_fn(submit, READY_DELAY_MS)
    elseif waited < STARTUP_TIMEOUT_MS then
      waited = waited + POLL_MS
      vim.defer_fn(wait_for_claude, POLL_MS)
    else
      vim.notify("Claude did not connect, prompt is still on the clipboard", vim.log.levels.WARN)
    end
  end
  wait_for_claude()
end

-- Copy a prompt to the clipboard and submit it to Claude Code
local function send(content, msg)
  fn.setreg("+", content)
  vim.notify(msg, vim.log.levels.INFO)
  submit_to_claude(content)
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

  send(content, "Implement simple plan copied")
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

-- If the Claude terminal is not visible, open (or reveal) and focus it.
-- If it is visible, clear the chat and hide it; the process keeps running so reopening is instant.
function M.open_or_clear()
  local terminal = require("claudecode.terminal")
  local bufnr = terminal.get_active_terminal_bufnr()
  local visible = bufnr ~= nil and api.nvim_buf_is_valid(bufnr) and fn.bufwinid(bufnr) ~= -1

  if not visible then
    terminal.open()
    return
  end

  if not terminal.send_to_terminal("/clear") then
    vim.notify("Could not clear Claude chat", vim.log.levels.WARN)
  end
  -- Hides the visible terminal window without killing the process
  terminal.simple_toggle()
end

return M
