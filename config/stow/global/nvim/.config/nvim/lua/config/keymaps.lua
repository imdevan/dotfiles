-- Default keymaps
-- https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
--
-- Docs
-- http://www.lazyvim.org/keymaps
--
-- Custom keymaps

-- Cache frequently used modules
local open_in_editor = require("utils.keymaps.open_in_editor")
local js_console_log = require("utils.keymaps.js_console_log").js_console_log
local math_utils = require("utils.keymaps.math")
local markdown_utils = require("utils.keymaps.markdown")
local spell_utils = require("utils.keymaps.spell")
local text_utils = require("utils.keymaps.text")
local file_utils = require("utils.keymaps.file")
local ai_utils = require("utils.keymaps.ai")
local git_utils = require("utils.keymaps.git")
local todo_utils = require("utils.keymaps.todo")
local ui_utils = require("utils.keymaps.ui")
local terminal_utils = require("utils.keymaps.terminal")
local paragraph_utils = require("utils.keymaps.paragraph")
local bookmark_utils = require("utils.keymaps.bookmark")
local motions = require("utils.keymaps.motions")

-- Cache vim functions for better performance
local set = vim.keymap.set

-- Multi set util
local function multi_set(modes, keys, action, opts)
  -- Split by comma
  local seperator = ","
  local mode_list = vim.split(modes, seperator, { trimempty = true })
  local key_list = vim.split(keys, seperator, { trimempty = true })

  -- Set keymap for each mode and key combination
  for _, mode in ipairs(mode_list) do
    for _, key in ipairs(key_list) do
      set(mode, key, action, opts)
    end
  end
end

-- which-key group labels
-- Use vim.schedule to ensure keymaps are registered before counting
vim.schedule(function()
  pcall(function()
    local wk = require("which-key")

    wk.add({
      { "<leader>o",   group = " Open in editor" },
      { "<leader>p",   group = " Personal" },
      { "<leader>ph",  group = " Convert to header" },
      { "<leader>phh", group = " Copy headers" },
      { "<leader>po",  group = " Whole page commands" },
      { "<leader>pt",  group = " Toggle things" },
    })
  end)
end)

-- restore colon for normal mode
-- keep for restoring later if needed
-- set("n", ":", ":", { noremap = true })

-- output normal mode keymaps to file. keep for testing
-- vim.schedule(function()
--   local maps = vim.api.nvim_get_keymap("n")
--   local out = {}
--
--   for _, m in ipairs(maps) do
--     table.insert(out, string.format("lhs=%s rhs=%s expr=%s", m.lhs or "", m.rhs or "", tostring(m.expr)))
--   end
--
--   vim.fn.writefile(out, "/tmp/nmap_dump.txt")
-- end)

-- =====================================================================================================================
-- Global (escaped)
-- =====================================================================================================================
local silent_opts = { silent = true }

-- Exit insert mode
-- set("i", "jj", "<Esc>", { desc = "Exit insert mode" })

-- Save
set("n", "<M-s>", "<CMD>write<CR>", silent_opts)
set("i", "<M-s>", "<CMD>write<CR>", silent_opts)

-- Save & lazy commit
multi_set("n,i", "<M-g>", function()
  vim.cmd("write")
  git_utils.lazy_commit()
end, { desc = "Save & lazy commit", silent = true })
multi_set("n,i", "<M-G>", function()
  vim.cmd("write")
  git_utils.lazy_nested_commit()
end, { desc = "Save & lazy commit (nested)", silent = true })

set("i", "<C-n>", "<CMD>Nerdy<CR>", silent_opts)

-- Redo
set("n", "<C-u>", "<C-r>", { desc = "Redo" })

-- Newline at cursor
set("n", "<C-o>", "i<CR>", { desc = "Newline at cursor", silent = true })
set("i", "<C-o>", "<CR>", { desc = "Newline at cursor", silent = true })

-- Quit (consolidated duplicates)
multi_set("n,i", "<C-q>", "<CMD>quitall<CR>", silent_opts)
multi_set("n,i", "<M-q>", "<CMD>wqall<CR>", silent_opts)

-- Close current buffer
set("n", ";", "<CMD>bd<CR>", silent_opts)

-- Reload file
set("n", "<M-e>", "<CMD>e!<CR>", {
  desc = "Reload file from disk",
  remap = true,
})

-- Delete file
set("n", "<leader>fd", file_utils.delete_file, { desc = "Delete current file" })
set("n", "<leader>fD", file_utils.delete_file_and_close, { desc = "Delete file and close" })

-- =====================================================================================================================
-- Personal (p)
-- =====================================================================================================================

-- Navigation
-- =====================================================================================================================

-- Line navigation
-- multi_set("n,v", "H", "^", { desc = "Go to beginning of line", noremap = true })
multi_set("n,v", "H", motions.go_to_first_alpha, { desc = "Go to first alpha character on line", noremap = true })
multi_set("n,v", "L", motions.go_to_last, { desc = "Go to character on line, excluding \n", noremap = true })

-- Paragraph navigation
-- Note: We need to unmap K first to prevent LSP hover from triggering
multi_set("n,v", "K", paragraph_utils.jump_up, { desc = "Jump to paragraph up", noremap = true })
multi_set("n,v", "J", paragraph_utils.jump_down, { desc = "Jump to paragraph down", noremap = true })

-- Remap hover documentation (originally K)
set("n", "<leader>k", function()
  vim.lsp.buf.hover()
end, { desc = "Hover documentation", noremap = true })

-- Buffer navigation
-- Window/pane navigation via tmux.nvim (see plugins/tmux-nav.lua)
-- Set here so they override LazyVim's default <C-hjkl> window maps, which never hand off to tmux
set("n", "<C-h>", function() require("tmux").move_left() end, { desc = "Go to left window/pane" })
set("n", "<C-j>", function() require("tmux").move_bottom() end, { desc = "Go to lower window/pane" })
set("n", "<C-k>", function() require("tmux").move_top() end, { desc = "Go to upper window/pane" })
set("n", "<C-l>", function() require("tmux").move_right() end, { desc = "Go to right window/pane" })

-- Swap windows/panes with Ctrl+Alt+Shift+hjkl (<C-M-hjkl> resizes tmux panes)
set("n", "<C-M-S-h>", function() require("tmux").swap_left() end, { desc = "Swap window/pane left" })
set("n", "<C-M-S-j>", function() require("tmux").swap_bottom() end, { desc = "Swap window/pane down" })
set("n", "<C-M-S-k>", function() require("tmux").swap_top() end, { desc = "Swap window/pane up" })
set("n", "<C-M-S-l>", function() require("tmux").swap_right() end, { desc = "Swap window/pane right" })

-- Resize windows with Ctrl+Shift+hjkl (moves the border; resizes the tmux pane when there's no nvim split that way)
set("n", "<C-S-h>", function() require("tmux").resize_left() end, { desc = "Resize window left" })
set("n", "<C-S-j>", function() require("tmux").resize_bottom() end, { desc = "Resize window down" })
set("n", "<C-S-k>", function() require("tmux").resize_top() end, { desc = "Resize window up" })
set("n", "<C-S-l>", function() require("tmux").resize_right() end, { desc = "Resize window right" })

-- Same navigation from inside the claudecode.nvim terminal (in terminal mode every key goes to Claude).
-- Scoped to Claude's terminal so other terminal apps keep their <C-hjkl>.
vim.api.nvim_create_autocmd("TermOpen", {
  group = vim.api.nvim_create_augroup("claude_term_nav", { clear = true }),
  callback = function(ev)
    if not vim.api.nvim_buf_get_name(ev.buf):match("claude") then
      return
    end
    for key, move in pairs({ h = "move_left", j = "move_bottom", k = "move_top", l = "move_right" }) do
      set("t", "<C-" .. key .. ">", function()
        vim.cmd.stopinsert()
        vim.schedule(function() require("tmux")[move]() end)
      end, { buffer = ev.buf, desc = "Leave Claude terminal: " .. move })
    end
    -- Resize the Claude window without leaving terminal mode
    for key, resize in pairs({ h = "resize_left", j = "resize_bottom", k = "resize_top", l = "resize_right" }) do
      set("t", "<C-S-" .. key .. ">", function() require("tmux")[resize]() end,
        { buffer = ev.buf, desc = "Resize Claude window: " .. resize })
    end
  end,
})
set("n", "<Tab>", "<cmd>bnext<cr>", { desc = "Next buffer", noremap = true })
set("n", "<S-Tab>", "<cmd>bprevious<cr>", { desc = "Previous buffer", noremap = true })

-- Full page motions
-- =====================================================================================================================
-- Cursor needs time to travel across page
local delay = "<CMD>sleep 200m<CR>"
-- Full page operations
set("n", "<leader>poc", "gg" .. delay .. "VG" .. delay .. "d", { desc = "Clear whole page" })
set("n", "<leader>pop", "gg" .. delay .. "VG" .. delay .. '"0p', { desc = "Paste whole page", remap = true })
set("n", "<leader>poy", "gg" .. delay .. "VG" .. delay .. "y", { desc = "Yank whole page", remap = true })
set("n", "<M-a>", "gg" .. delay .. "VG", { desc = "Select whole page" })

-- Copy content under cursor to register o
set("n", "<M-o>", text_utils.copy_word_to_reg_o, { desc = "Copy word under cursor to register o" })
set("v", "<M-o>", text_utils.copy_selection_to_reg_o, { desc = "Copy selection to register o" })
multi_set("i,c", "<M-o>", "<C-r>o", { desc = "Paste from register o" })

-- Full word motions
-- =====================================================================================================================
-- Copy end of word to register e (same as bve"ey)
set("n", "<M-e>", 'bve"ey', { desc = "Copy word under cursor to register o" })

-- Copy / Paste full word
local word_opts = { remap = true }
set("n", "<leader>py", "gbvey", vim.tbl_extend("force", word_opts, { desc = "Copy word (from anywhere in word)" }))
set("n", "<leader>pp", "gbvep", vim.tbl_extend("force", word_opts, { desc = "Paste word" }))

-- To end of line
multi_set("n", "<leader>pY", "v$gey,<C-Y>", vim.tbl_extend("force", word_opts, { desc = "Yank to end of line" }))
multi_set("n", "<leader>pP,<C-P>", "v$gep", vim.tbl_extend("force", word_opts, { desc = "Paste to end of line" }))

-- Copy between `---`
set("n", "<leader>p-", text_utils.insert_seperator, { desc = "Insert --- with space" })
set("n", "<leader>p<M-y>", text_utils.yank_between_seperators, { desc = "Yank between seperators" })

-- Full line motions
-- =====================================================================================================================
set("n", "<leader>pd", "yygccp", { desc = "Duplicate and comment out line", remap = true })
-- set("v", "<leader>pd", "ygccp", { desc = "Duplicate and comment out line", remap = true })
set("v", "<leader>pd", text_utils.visual_dup_comment, { desc = "Multiline duplicate and comment", remap = true })

-- Todo comments
-- =====================================================================================================================

set("n", "]t", todo_utils.jump_next, { desc = "Next todo comment" })
set("n", "[t", todo_utils.jump_prev, { desc = "Previous todo comment" })
set("n", "]T", todo_utils.jump_next_error, { desc = "Next error/warning todo comment" })

-- Glance
-- =====================================================================================================================

-- Glance
-- https://github.com/dnlhc/glance.nvim
-- TODO: move to glance.lua
set("n", "gR", "<CMD>Glance references<CR>", silent_opts)
set("n", "gY", "<CMD>Glance type_definitions<CR>", silent_opts)
set("n", "gM", "<CMD>Glance implementations<CR>", silent_opts)

-- =====================================================================================================================
-- Markdown
-- =====================================================================================================================

-- Insert front matter
set("n", "<leader>pf", markdown_utils.insert_front_matter, { desc = "Insert front matter" })

-- Insert line (language-specific)
set(
  "n",
  "<leader>pl",
  text_utils.insert_line,
  { desc = "Insert line (80 dashes for Markdown/MDX, 80 equals + comment for others)" }
)

-- Copy markdown headers by level
for i = 1, 6 do
  set("n", "<leader>phh" .. i, function()
    markdown_utils.copy_headers_by_level(i)
  end, { desc = "Paste header level " .. i .. " content at cursor" })
end

-- Convert line/selection into markdown header (levels 0-9)
for i = 0, 9 do
  set("n", "<leader>ph" .. i, function()
    markdown_utils.convert_line_to_header(i)
  end, { desc = "Convert line to header (H" .. i .. ")" })

  set("v", "<leader>ph" .. i, function()
    markdown_utils.convert_selection_to_header(i)
  end, { desc = "Convert selection to header (H" .. i .. ")" })
end

-- Render markdown
set("n", "<leader>pR", markdown_utils.toggle_render_markdown, {
  desc = "Toggle render markdown",
})

-- Toggle checkbox
multi_set("n,x", "<leader>pc", markdown_utils.toggle_checkbox, { desc = "Toggle checkbox" })

-- Navigate unchecked checkboxes
set("n", "<leader>]", markdown_utils.jump_to_next_unchecked_checkbox, { desc = "Next unchecked checkbox" })
set("n", "<leader>[", markdown_utils.jump_to_prev_unchecked_checkbox, { desc = "Previous unchecked checkbox" })
set("n", "<leader>p[", "can[", { desc = "Change around next []", remap = true })
-- set("n", "<C-{>", "can[", { desc = "Change around next []", remap = true })

-- csv <-> list (toggle)
-- Convert comma seperated values seperated into list
multi_set("n,x", "<leader>pL", text_utils.csv_to_list, { desc = "Toggle comma seperated values <-> list" })

-- todo move to markdown only
-- Toggle boldness
-- multi_set("n,x", "<leader>pb,<C-b>", markdown_utils.toggle_bold, { desc = "Toggle boldness" })

-- Utils
-- =====================================================================================================================

-- Togglr
-- local togglr = require("togglr")
-- set("n", "<leader>ptt", togglr.toggle_word, { desc = "Togglr" })

-- Reset git hunk under cursor
multi_set("n", "<leader>pgd,<leader>gz", git_utils.reset_hunk, { desc = "Discard git hunk under cursor" })

-- Quick commit
set("n", "<leader>ga", git_utils.lazy_commit, { desc = "Lazy add & commit" })
set("n", "<leader>gA", git_utils.lazy_nested_commit, { desc = "Lazy add & commit (nested: parent dir + filename)" })

-- -- Calculator
-- set("n", "<leader>pm", math_utils.evaluate_and_insert, { desc = "Evaluate expression and insert result" })
--
-- -- Evaluate math expression from selected text
-- set("v", "<leader>pm", math_utils.evaluate_math_expression, { desc = "Evaluate math expression from selected text" })
--
-- -- Evaluate math expression on all numbers in selection
-- set("v", "<leader>pM", math_utils.apply_math_to_numbers, { desc = "Apply math expression to all numbers in selection" })

-- Case (toggle)
-- Removed: insert-mode <leader> maps make every typed <Space> wait for timeoutlen.
-- Toggle case in normal mode with `~` instead.
-- set("i", "<leader>pcc", "~", { desc = "Toggle case" })

-- Context-aware navigation

-- Logger
-- TODO: find a better logging solution similar to turbo console_log
set("n", "<leader>p<M-l>", js_console_log, { desc = "[C]onsole [L]og variable" })

-- Create space
-- TODO: fix
set("n", "<leader>ps", text_utils.create_space_below, { desc = "Create 5 lines below and move to the first" })
set("n", "<leader>pS", text_utils.create_space_above, { desc = "Create 5 lines above and move to the first" })

set("n", "gt", text_utils.line_to_title_case, {
  desc = "Convert line to title case",
})

-- Insert dash at beginning of line(s)
multi_set("n,v", "<leader>p_", text_utils.insert_dash_at_line_start, {
  desc = "Insert dash at beginning of line(s)",
})

-- New line with '- ' respecting indentation
multi_set("n", "oo", text_utils.new_dash_line, { desc = "New line with dash (respects indent)" })

-- Open justfile
set("n", "<leader>j", file_utils.open_justfile, { desc = "Open justfile" })


-- Ai tools
-- ========================================================================================================================
-- Imlement
set("n", "<leader>ii", ai_utils.implement_at_file_path, { desc = "implement task" })
set("n", "<leader>is", ai_utils.implement_simple, { desc = "implement simple plan" })


set(
  "n",
  "<leader>im",
  ai_utils.implement_at_function_at_path,
  { desc = "Implement function at cursor" }
)

set("n", "<leader>ig", ai_utils.implement_feature_prompt, { desc = "Implement feature with tasks" })
set("n", "<leader>if", ai_utils.feature_task_prompt, { desc = "Create tasks for feature" })
set("n", "<leader>i<M-f>", ai_utils.feature_function_prompt, { desc = "Implement function" })
set(
  "n",
  "<leader>iF",
  ai_utils.feature_task_prompt_high_level,
  { desc = "Create high level tasks for feature at cursor" }
)

-- Claude management
-- ctrl+shift+C
-- if claude is not open, open. if open, clear chat and close
-- Also mapped in terminal mode so it works from inside the Claude terminal
multi_set("n,t", "<C-M-a>", ai_utils.open_or_clear, { desc = "Open Claude, and clear chat and close" })

-- Copy file path and line number(s)
-- ========================================================================================================================
set("n", "<leader>fp", file_utils.copy_file_path, { desc = "Copy relative file path and line number" })
set("n", "<leader>fP", file_utils.copy_full_file_path, { desc = "Copy full file path and line number" })
multi_set("v", "<leader>fp", file_utils.copy_file_path_range, { desc = "Copy file path and line range" })

-- Spell checking
-- =====================================================================================================================

-- Autofix spelling
set("n", "<M-z>", "1z=", { desc = "Autofix spelling" })

-- Navigate to next spelling error and show suggestions
set("n", "<leader>pa", spell_utils.next_spelling_error, { desc = "Next spelling error and show suggestions" })

-- Navigate to previous spelling error and show suggestions
set("n", "<leader>sN", spell_utils.prev_spelling_error, { desc = "Previous spelling error and show suggestions" })

-- Show suggestions for word under cursor
set("n", "<leader>ss", spell_utils.show_suggestions, { desc = "Show spelling suggestions for word under cursor" })

-- Toggle spell checking
set("n", "<leader>st", spell_utils.toggle_spell, { desc = "Toggle spell checking" })

-- Word count
-- =====================================================================================================================
set("v", "<leader>pwc", text_utils.word_count, { desc = "Word and character count of selection" })

-- Wrap lines in double quotes with trailing comma
set("v", '<leader>pw"', [[:s/.*/"&",/<CR>]], { desc = 'Wrap selected lines: "line",' })
set("n", '<leader>pw"', [[vip<Esc>:'<,'>s/.*/"&",/<CR>]], { desc = 'Wrap paragraph lines: "line",' })

-- Open in
-- =====================================================================================================================

-- Open in external editor
local editors = {
  { key = "v", cmd = "code",        desc = "Open file and parent folder in VS Code" },
  { key = "c", cmd = "cursor",      desc = "Open in Cursor at line" },
  { key = "k", cmd = "kiro",        desc = "Open in Kiro at line" },
  { key = "g", cmd = "antigravity", desc = "Open in Antigravity at line" },
}

for _, editor in ipairs(editors) do
  set("n", "<leader>o" .. editor.key, function()
    open_in_editor.open_in_editor(editor.cmd)
  end, { desc = editor.desc })
end

-- Open parent folder in finder
set("n", "<leader>of", open_in_editor.open_parent_folder, { desc = "Open parent folder in Finder" })

-- Open file in Obsidian
set("n", "<leader>oo", open_in_editor.open_in_obsidian, { desc = "Open file in Obsidian" })

-- =====================================================================================================================
-- UI toggles (t)
-- =====================================================================================================================

-- Snacks setup
local snacks = require("snacks")

-- Toggle indent lines
-- Default disable line indention indicators cuz I'm weird like that
snacks.indent.disable()
set("n", "<leader>ptn", ui_utils.toggle_indent_lines, { desc = "Toggle indent lines", remap = true })

-- Toggle lazygit
multi_set("n,i", "<C-g>", function()
  vim.cmd("write")
  snacks.lazygit.open()
end, {
  desc = "Toggle lazygit",
})

-- Toggle rainbow delimiters
set("n", "<leader>ptd", ui_utils.toggle_rainbow_delimiters, { desc = "Toggle rainbow delimiters", remap = true })

-- Toggle highlight colors
set("n", "<leader>pth", ui_utils.toggle_highlight_colors, { desc = "Toggle highlight colors (background/foreground)" })

-- Toggle snacks ignored files
set("n", "<leader>ti", ui_utils.toggle_snacks_ignored, { desc = "Toggle Snacks ignored files" })

-- Toggle type hints
set("n", "<leader>pty", ui_utils.toggle_type_hints, { desc = "Toggle type hints", remap = true })

-- Toggle color column
set("n", "<leader>tu", ui_utils.toggle_colorcolumn, { desc = "Toggle colorcolumn" })

-- Toggle bufferline / tab bar
set("n", "<leader>tb", ui_utils.toggle_bufferline, { desc = "Toggle bufferline / tab bar" })

-- Toggle cursor
set("n", "<leader>ptc", ui_utils.toggle_cursor_style, {
  desc = "Toggle cursor underline | block ",
})

-- Toggle comment
-- Use LazyVim's default comment keymaps (gcc for line, gc for visual)
set("n", "<C-c>", "gcc", { desc = "Toggle comment", remap = true })
-- set("x", "<C-c>", "gc", { desc = "Toggle comment (visual)", remap = true })
multi_set("x,v", "<C-c>", text_utils.comment_swap, { desc = "Toggle comment (swap)", remap = true })

-- Toggle link (C-S-k, visual only; normal-mode <C-S-k> resizes windows)
-- Wrap selection in [<selection>](|), yank selection to default register
set("x", "<C-S-k>", markdown_utils.wrap_link, { desc = "Wrap selection in link" })

-- Zen mode
multi_set("n,x", "<M-CR>", snacks.zen.zen, { desc = "Toggle zen" })

-- Debugging
-- ================================================================================
-- set("n", "<Leader>dt", ":DapToggleBreakpoint<CR>")
-- set("n", "<Leader>dc", ":DapContinue<CR>")
-- set("n", "<Leader>dx", ":DapTerminate<CR>")
-- set("n", "<Leader>do", ":DapStepOver<CR>")

-- Terminal
-- ================================================================================
multi_set("n,t", "<C-x>", snacks.terminal.toggle, {
  desc = "Toggle multi Line Terminal",
})

set("t", "<C-t>", terminal_utils.toggle_terminal_size, { desc = "Toggle Terminal Size" })

-- Noice
-- ================================================================================
set("n", "<leader>pi", "<CMD>Noice history<CR>", { desc = "Noice history" })

-- Bookmark
-- ================================================================================
set("n", "<leader>pb", bookmark_utils.bookmark_file, { desc = "Bookmark file" })

-- Insert project URL
-- ================================================================================
set("n", "<leader>p<M-d>", function()
  local project = vim.fn.input("Project: ")
  if project and project ~= "" then
    local url = "https://devan.gg/" .. project .. "/"
    vim.api.nvim_put({ url }, "c", true, true)
  end
end, { desc = "Insert project URL" })
-- multi_set("n,v", "L", "$", { desc = "Go to end of line", noremap = true })
