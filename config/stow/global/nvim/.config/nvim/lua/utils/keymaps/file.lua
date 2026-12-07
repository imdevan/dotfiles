local M = {}

local fn = vim.fn
local api = vim.api

local IMPLEMENT_TASK_PROMPT =
"implement this task, and only this task, and mark complete if appropriate: create sub tasks if neccessary to describe work completed. list items should be converted to sub task if implemented."

-- local IMPLEMENT_TASK_PROMPT = "implement this task, and only this task, and mark complete if appropriate: "

-- Get current file path and line number
-- @param relative boolean: if true, returns relative path; if false, returns absolute path
-- @return string, number: filepath and line number
function M.get_file_path_and_line(relative)
  local filepath = relative and fn.expand("%:.") or fn.expand("%:p")
  local line_num = api.nvim_win_get_cursor(0)[1]
  return filepath, line_num
end

-- Copy file path and line number
function M.copy_file_path()
  local filepath, line_num = M.get_file_path_and_line(true)
  local content = filepath .. ":" .. line_num
  fn.setreg("+", content)
  vim.notify("File and line copied", vim.log.levels.INFO)
end

-- Copy full file path and line number
function M.copy_full_file_path()
  local filepath, line_num = M.get_file_path_and_line(false)
  local content = filepath .. ":" .. line_num
  fn.setreg("+", content)
  vim.notify("Full file and line copied", vim.log.levels.INFO)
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

  fn.setreg("+", content)
  vim.notify("Implement at file path copied" .. extra_notif, vim.log.levels.INFO)
end

-- "Implement" a simple high level plan contained in the current file
function M.implement_simple()
  local filepath = fn.expand("%:p")
  if filepath == "" then
    vim.notify("No file to implement", vim.log.levels.WARN)
    return
  end

  local content = "this file contains a high level plan. read it and execute it: " .. filepath .. "\n"

  fn.setreg("+", content)
  vim.notify("Implement simple plan copied", vim.log.levels.INFO)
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
  fn.setreg("+", build_feature_prompt())
  vim.notify("Feature task prompt copied", vim.log.levels.INFO)
end

function M.implement_feature_prompt()
  fn.setreg(
    "+",
    build_feature_prompt(
      nil,
      "implement this feature add tasks as needed and stub tasks if necessary to indicate work implemented: "
    )
  )
  vim.notify("Implement feature prompt copied", vim.log.levels.INFO)
end

function M.feature_function_prompt()
  fn.setreg("+", build_feature_prompt(nil, "implement this function: "))
  vim.notify("Implement function prompt copied", vim.log.levels.INFO)
end

function M.implement_at_function_at_path()
  fn.setreg("+", build_feature_prompt(nil, "implement this function / method: "))
  vim.notify("Implement function / method prompt copied", vim.log.levels.INFO)
end

function M.feature_task_prompt_high_level()
  fn.setreg(
    "+",
    build_feature_prompt(
      "create high level tasks. do not think hard. if validation or verification is needed include that in the task. do not search beyond this file for context. format tasks: - [ ] {feature#}.{task#} to match others in this file"
    )
  )
  vim.notify("High level feature task prompt copied", vim.log.levels.INFO)
end

-- Copy file path and line range (for visual selection)
function M.copy_file_path_range()
  local filepath = fn.expand("%:.")
  local start_line = fn.line("v")
  local end_line = fn.line(".")

  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end

  local content = start_line == end_line and filepath .. ":" .. start_line
      or filepath .. ":" .. start_line .. "-" .. end_line

  fn.setreg("+", content)
  vim.notify("File and lines copied", vim.log.levels.INFO)
end

-- Delete file
function M.delete_file()
  local file = vim.fn.expand("%:p")
  if file == "" then
    return
  end

  vim.fn.delete(file)
  vim.cmd("bdelete!")
end

-- Delete file and close
function M.delete_file_and_close()
  local file = vim.fn.expand("%:p")
  if file == "" then
    return
  end

  vim.fn.delete(file)
  vim.cmd("qa!")
end

-- Open justfile
function M.open_justfile()
  local current_file = api.nvim_buf_get_name(0)
  local start_dir = current_file ~= "" and fn.fnamemodify(current_file, ":h") or fn.getcwd()

  local justfiles = vim.fs.find({ "justfile", "Justfile", ".justfile" }, {
    upward = true,
    stop = (vim.uv or vim.loop).os_homedir(),
    path = start_dir,
  })

  if #justfiles > 0 then
    vim.cmd("edit " .. fn.fnameescape(justfiles[1]))
  else
    -- Try current working directory as fallback
    local cwd = fn.getcwd()
    local cwd_justfile = cwd .. "/justfile"
    if fn.filereadable(cwd_justfile) == 1 then
      vim.cmd("edit " .. fn.fnameescape(cwd_justfile))
    else
      vim.notify("No justfile found", vim.log.levels.WARN)
    end
  end
end

return M
