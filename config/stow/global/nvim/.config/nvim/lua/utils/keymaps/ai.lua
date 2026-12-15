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

-- Claude in a tmux pane (claude-tmux.nvim provider)
-- =====================================================================================================================
-- claudecode's send_to_terminal/get_active_terminal_bufnr only see in-nvim terminals, so the tmux pane is driven here.

-- The tmux pane id Claude runs in, or nil when the tmux provider isn't in use or the pane is gone
local function tmux_claude_pane()
  if not os.getenv("TMUX") then
    return nil
  end
  local ok, provider = pcall(require, "claudecode-providers.tmux")
  local pane = ok and provider._get_terminal_for_test() or nil
  if not pane then
    return nil
  end
  local res = vim.system({ "tmux", "display-message", "-p", "-t", pane, "#{pane_id}" }, { text = true }):wait()
  if res.code ~= 0 or vim.trim(res.stdout) ~= pane then
    return nil
  end
  return pane, provider
end

-- Paste text into the Claude pane (bracketed, so newlines don't submit early) and press Enter
local function tmux_send(pane, text)
  local buf = "claude-nvim-send"
  local steps = {
    { cmd = { "tmux", "load-buffer", "-b", buf, "-" }, stdin = text },
    { cmd = { "tmux", "paste-buffer", "-p", "-d", "-b", buf, "-t", pane } },
    { cmd = { "tmux", "send-keys", "-t", pane, "Enter" } },
  }
  for _, step in ipairs(steps) do
    if vim.system(step.cmd, { stdin = step.stdin }):wait().code ~= 0 then
      return false
    end
  end
  return true
end

-- Whether Claude is running (in a tmux pane or a nvim terminal)
local function claude_running()
  return tmux_claude_pane() ~= nil or require("claudecode.terminal").get_active_terminal_bufnr() ~= nil
end

-- Send text to Claude and submit it
local function send_text(text)
  local pane = tmux_claude_pane()
  if pane then
    return tmux_send(pane, text)
  end
  return require("claudecode.terminal").send_to_terminal(text)
end

-- Open or reveal Claude without moving focus away from nvim
local function ensure_claude_visible()
  local pane, provider = tmux_claude_pane()
  if pane and provider.is_hidden() then
    provider.show() -- show() also focuses the Claude pane
    vim.system({ "tmux", "select-pane", "-t", os.getenv("TMUX_PANE") }):wait()
    return
  end
  require("claudecode.terminal").ensure_visible()
end

-- Type text into the Claude Code terminal and submit it, starting Claude first if needed
local function submit_to_claude(text)
  local running = claude_running()

  local function submit()
    if not send_text(vim.trim(text)) then
      vim.notify("Could not send to Claude, prompt is still on the clipboard", vim.log.levels.WARN)
    end
  end

  -- Opens or reveals the terminal without leaving the current window
  ensure_claude_visible()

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

  local pane, provider = tmux_claude_pane()
  if pane then
    if provider.is_hidden() then
      provider.show()
    else
      if not tmux_send(pane, "/clear") then
        vim.notify("Could not clear Claude chat", vim.log.levels.WARN)
      end
      provider.hide()
      vim.system({ "tmux", "select-pane", "-t", os.getenv("TMUX_PANE") }):wait()
    end
    return
  end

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
