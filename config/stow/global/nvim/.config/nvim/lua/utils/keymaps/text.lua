local M = {}

local api = vim.api
local cmd = vim.cmd

-- Word and character count of selection
function M.word_count()
  cmd('normal! "zy')
  local text = vim.fn.getreg("z")
  local chars = vim.fn.strlen(text)
  local words = #vim.split(text, "%s+", { trimempty = true })
  print("Words: " .. words .. " | Characters: " .. chars)
end

-- Create 5 lines below and move to the first
function M.create_space_below()
  cmd("5normal o")
  local current_line = api.nvim_win_get_cursor(0)[1]
  api.nvim_win_set_cursor(0, { current_line - 5, 0 })
end

-- Create 5 lines above
function M.create_space_above()
  cmd("5normal O")
end

-- Insert line (language-specific)
function M.insert_line()
  local line_length = 120
  local filetype = vim.bo.filetype
  local current_line = api.nvim_win_get_cursor(0)[1]

  if filetype == "markdown" or filetype == "mdx" then
    -- Insert 80 dashes for Markdown/MDX
    local dash_line = string.rep("-", line_length)
    api.nvim_buf_set_lines(0, current_line, current_line, false, { dash_line })
    api.nvim_win_set_cursor(0, { current_line + 1, 0 })
  else
    -- Insert 80 equals and comment for other languages
    local equals_line = string.rep("=", line_length)
    api.nvim_buf_set_lines(0, current_line, current_line, false, { equals_line })
    -- Move to the new line and comment it
    api.nvim_win_set_cursor(0, { current_line + 1, 0 })
    -- Use schedule to ensure buffer update completes before commenting
    vim.schedule(function()
      cmd("normal gcc")
    end)
  end
end

-- Yank text between separator lines (e.g., ---, ===, etc.)
function M.yank_between_seperators()
  local current_line = api.nvim_win_get_cursor(0)[1]
  local total_lines = api.nvim_buf_line_count(0)

  -- Common separator patterns
  local separator_patterns = {
    "^%-%-%-+%s*$", -- --- (3 or more dashes)
    "^===+%s*$", -- === (3 or more equals)
    "^___+%s*$", -- ___ (3 or more underscores)
    "^%*%*%*+%s*$", -- *** (3 or more asterisks)
  }

  -- Function to check if a line is a separator
  local function is_separator(line_num)
    if line_num < 1 or line_num > total_lines then
      return false
    end
    local line = api.nvim_buf_get_lines(0, line_num - 1, line_num, false)[1]
    if not line then
      return false
    end
    for _, pattern in ipairs(separator_patterns) do
      if line:match(pattern) then
        return true
      end
    end
    return false
  end

  -- Find the separator above current line
  local start_line = nil
  for line_num = current_line - 1, 1, -1 do
    if is_separator(line_num) then
      start_line = line_num
      break
    end
  end

  -- Find the separator below current line
  local end_line = nil
  for line_num = current_line + 1, total_lines do
    if is_separator(line_num) then
      end_line = line_num
      break
    end
  end

  -- Check if we found at least one separator
  if not start_line and not end_line then
    print("Could not find any separator above or below cursor")
    return
  end

  -- Yank the content (excluding the separator lines)
  local content_start = start_line and (start_line + 1) or 1
  local content_end = end_line and (end_line - 1) or total_lines

  if content_start > content_end then
    print("No content to yank")
    return
  end

  -- Get the lines and yank them
  local lines = api.nvim_buf_get_lines(0, content_start - 1, content_end, false)

  if #lines == 0 then
    print("No content between separators")
    return
  end

  local text = table.concat(lines, "\n")

  -- Copy to multiple registers for maximum compatibility
  vim.fn.setreg("+", text, "l") -- System clipboard (linewise)
  vim.fn.setreg("*", text, "l") -- Selection clipboard (linewise)
  vim.fn.setreg('"', text, "l") -- Unnamed register (linewise)
  vim.fn.setreg("0", text, "l") -- Yank register (linewise)

  local line_count = #lines
  print("Yanked " .. line_count .. " line(s) to clipboard")
end

-- Toggle comment state for each line individually in visual selection
function M.comment_swap()
  local start_line = vim.fn.line("v")
  local end_line = vim.fn.line(".")

  -- Ensure start_line is always less than end_line (handles upward selection)
  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end

  -- Get comment string for current filetype
  local commentstring = vim.bo.commentstring
  if commentstring == "" then
    print("No comment string defined for this filetype")
    return
  end

  -- Extract comment prefix (remove %s placeholder and trim whitespace)
  local comment_prefix = commentstring:gsub("%%s.*", ""):gsub("^%s*", ""):gsub("%s*$", "")

  -- Get buffer line count to avoid accessing invalid lines
  local buf_line_count = api.nvim_buf_line_count(0)

  -- Process each line in the selection
  for line_num = start_line, math.min(end_line, buf_line_count) do
    local lines = api.nvim_buf_get_lines(0, line_num - 1, line_num, false)
    if #lines == 0 then
      goto continue
    end

    local line_content = lines[1]
    if not line_content then
      goto continue
    end

    -- Skip empty lines
    if line_content:match("^%s*$") then
      goto continue
    end

    -- Check if line is commented (comment prefix appears after whitespace)
    local leading_space = line_content:match("^%s*") or ""
    local content_after_space = line_content:sub(#leading_space + 1)
    local is_commented = content_after_space:find("^" .. vim.pesc(comment_prefix))

    if is_commented then
      -- Uncomment: remove comment prefix and optional following space
      local pattern = "^(%s*)" .. vim.pesc(comment_prefix) .. "%s?"
      local uncommented = line_content:gsub(pattern, "%1")
      api.nvim_buf_set_lines(0, line_num - 1, line_num, false, { uncommented })
    else
      -- Comment: add comment prefix after leading whitespace
      local commented = leading_space .. comment_prefix .. " " .. content_after_space
      api.nvim_buf_set_lines(0, line_num - 1, line_num, false, { commented })
    end

    ::continue::
  end
end

-- Convert entire line to title case, ignoring special characters
function M.line_to_title_case()
  local current_line_num = api.nvim_win_get_cursor(0)[1]
  local lines = api.nvim_buf_get_lines(0, current_line_num - 1, current_line_num, false)

  if #lines == 0 then
    return
  end

  local line = lines[1]

  -- Convert to title case: capitalize first letter of each word
  local title_cased = line:gsub("(%a)([%w_']*)", function(first, rest)
    return first:upper() .. rest:lower()
  end)

  api.nvim_buf_set_lines(0, current_line_num - 1, current_line_num, false, { title_cased })
end

-- Insert dash at the beginning of each line in selection
function M.insert_dash_at_line_start()
  -- Get visual selection range
  local start_line = vim.fn.line("v")
  local end_line = vim.fn.line(".")

  -- Ensure start_line is always less than end_line
  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end

  -- Get buffer line count to avoid accessing invalid lines
  local buf_line_count = api.nvim_buf_line_count(0)

  -- Process each line in the selection
  for line_num = start_line, math.min(end_line, buf_line_count) do
    local lines = api.nvim_buf_get_lines(0, line_num - 1, line_num, false)
    if #lines > 0 and lines[1] then
      local line_content = lines[1]
      -- Capture leading whitespace and insert "- " after it
      local leading_space = line_content:match("^%s*") or ""
      local content_after_space = line_content:sub(#leading_space + 1)
      local new_line = leading_space .. "- " .. content_after_space
      api.nvim_buf_set_lines(0, line_num - 1, line_num, false, { new_line })
    end
  end
end

-- Insert a new line below with '- ' respecting current line's indentation
function M.new_dash_line()
  local row = api.nvim_win_get_cursor(0)[1]
  local line = api.nvim_buf_get_lines(0, row - 1, row, false)[1] or ""
  local indent = line:match("^%s*") or ""
  local new_line = indent .. "- "
  api.nvim_buf_set_lines(0, row, row, false, { new_line })
  api.nvim_win_set_cursor(0, { row + 1, #new_line })
  vim.cmd("startinsert!")
end

-- Toggle between comma separated values and a markdown list
--   "a, b, c"  ->  "- a" / "- b" / "- c"
--   "- a" / "- b" / "- c"  ->  "a, b, c"
-- Normal mode: current line (or, on a list item, the surrounding list block
-- at the same indent). Visual mode: every line in the selection.
-- Indentation is preserved; empty values are dropped.
local list_item_pattern = "^(%s*)[-*+]%s+(.*)$"
local numbered_item_pattern = "^(%s*)%d+[.)]%s+(.*)$"

local function parse_list_item(line)
  local indent, text = line:match(list_item_pattern)
  if not indent then
    indent, text = line:match(numbered_item_pattern)
  end
  return indent, text
end

function M.csv_to_list()
  local start_line, end_line
  local mode = api.nvim_get_mode().mode
  if mode:match("^[vV\22]") then
    start_line, end_line = vim.fn.line("v"), vim.fn.line(".")
    if start_line > end_line then
      start_line, end_line = end_line, start_line
    end
    api.nvim_feedkeys(api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
  else
    start_line = api.nvim_win_get_cursor(0)[1]
    end_line = start_line

    -- On a list item: grow to the contiguous list block at the same indent
    local cur = api.nvim_buf_get_lines(0, start_line - 1, start_line, false)[1] or ""
    local cur_indent = parse_list_item(cur)
    if cur_indent then
      local total = api.nvim_buf_line_count(0)
      local function same_list(lnum)
        local l = api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1] or ""
        return parse_list_item(l) == cur_indent
      end
      while start_line > 1 and same_list(start_line - 1) do
        start_line = start_line - 1
      end
      while end_line < total and same_list(end_line + 1) do
        end_line = end_line + 1
      end
    end
  end

  local lines = api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

  -- List -> CSV when every non-blank line is a list item
  local items, list_indent, all_items = {}, nil, true
  for _, line in ipairs(lines) do
    if not line:match("^%s*$") then
      local indent, text = parse_list_item(line)
      if not indent then
        all_items = false
        break
      end
      list_indent = list_indent or indent
      text = vim.trim(text)
      if text ~= "" then
        table.insert(items, text)
      end
    end
  end

  if all_items and #items > 0 then
    api.nvim_buf_set_lines(0, start_line - 1, end_line, false, { list_indent .. table.concat(items, ", ") })
    api.nvim_win_set_cursor(0, { start_line, 0 })
    return
  end

  -- CSV -> list
  local result = {}
  for _, line in ipairs(lines) do
    local indent = line:match("^%s*") or ""
    for _, value in ipairs(vim.split(line, ",", { plain = true })) do
      value = vim.trim(value)
      if value ~= "" then
        table.insert(result, indent .. "- " .. value)
      end
    end
  end

  if #result == 0 then
    return
  end

  api.nvim_buf_set_lines(0, start_line - 1, end_line, false, result)
  api.nvim_win_set_cursor(0, { start_line, 0 })
end

-- Trim whitespace around selected text
function M.trim_whitespace()
  -- Yank the visual selection to register z
  vim.cmd('normal! "zy')
  local selected_text = vim.fn.getreg("z")

  -- Trim whitespace
  local trimmed = selected_text:match("^%s*(.-)%s*$")

  if not trimmed or trimmed == selected_text then
    return
  end

  -- Delete selection and paste trimmed text
  vim.fn.setreg("z", trimmed)
  vim.cmd('normal! gv"zp')
end

-- Copy word under cursor to register o
function M.copy_word_to_reg_o()
  cmd('normal! "oyiw')
end

-- Copy visual selection to register o
function M.copy_selection_to_reg_o()
  cmd('normal! "oy')
end

-- Insert separator block above current line
function M.insert_seperator()
  local row = api.nvim_win_get_cursor(0)[1]
  -- Determine insertion point (line above current, or start of file)
  local insert_pos = row - 1
  if insert_pos < 0 then
    insert_pos = 0
  end
  -- Lines to insert: three blanks, "---", one blank
  local lines = { "", "", "", "---", "" }
  api.nvim_buf_set_lines(0, insert_pos, insert_pos, false, lines)
  -- Move cursor to the second blank line (the middle of the three blanks above separator)
  local target_line = insert_pos + 2
  api.nvim_win_set_cursor(0, { target_line, 0 })
end

-- Duplicate visual selection, paste below, comment out the original block
function M.visual_dup_comment()
  -- Get the current visual selection range using 'v' (visual anchor) and '.' (cursor)
  -- since we are currently in visual mode.
  local start_line = vim.fn.line("v")
  local end_line = vim.fn.line(".")

  -- Ensure correct order
  if start_line > end_line then
    start_line, end_line = end_line, start_line
  end

  -- Exit visual mode to return to normal mode
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "x", true)

  -- Get the selected lines
  local lines = api.nvim_buf_get_lines(0, start_line - 1, end_line, false)

  -- Insert the duplicate below the selection
  api.nvim_buf_set_lines(0, end_line, end_line, false, lines)

  -- Comment out the original block using commentstring
  local commentstring = vim.bo.commentstring
  if not commentstring or commentstring == "" then
    commentstring = "-- %s" -- fallback
  end
  if not commentstring:find("%%s") then
    commentstring = commentstring .. " %s"
  end

  for line_num = start_line, end_line do
    local line_lines = api.nvim_buf_get_lines(0, line_num - 1, line_num, false)
    if #line_lines > 0 then
      local line_content = line_lines[1]
      -- Skip empty lines
      if not line_content:match("^%s*$") then
        local leading_space = line_content:match("^%s*") or ""
        local content_after_space = line_content:sub(#leading_space + 1)
        local commented = leading_space .. commentstring:format(content_after_space)
        api.nvim_buf_set_lines(0, line_num - 1, line_num, false, { commented })
      end
    end
  end

  -- Move cursor to start of the pasted (duplicate) block
  api.nvim_win_set_cursor(0, { end_line + 1, 0 })
end

return M
