local M = {}

local fn = vim.fn
local api = vim.api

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
