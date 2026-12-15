-- Claude Code IDE integration: https://github.com/coder/claudecode.nvim

-- claude-tmux.nvim provider. claudecode calls provider.setup() again with its own terminal config, which drops
-- split_size/toggle_key (show-after-hide then runs `resize-pane -x nil%`), so this provider's options are kept on top.
local function tmux_provider()
  local own = {
    provider = "tmux",
    toggle_key = false,
    split_side = "right",
    split_size = 30,
  }
  local provider = require("claudecode-providers").setup(own)
  local setup = provider.setup
  provider.setup = function(config)
    setup(vim.tbl_extend("force", config or {}, own))
  end
  return provider
end

return {
  "coder/claudecode.nvim",
  dependencies = {
    "folke/snacks.nvim",
    -- Runs Claude in a tmux split instead of a nvim terminal: https://github.com/mr55p-dev/claude-tmux.nvim
    "mr55p-dev/claude-tmux.nvim",
  },
  -- command stubs so :ClaudeCode* work before any <leader>a mapping is pressed
  cmd = {
    "ClaudeCode",
    "ClaudeCodeFocus",
    "ClaudeCodeSelectModel",
    "ClaudeCodeAdd",
    "ClaudeCodeSend",
    "ClaudeCodeTreeAdd",
    "ClaudeCodeStatus",
    "ClaudeCodeStart",
    "ClaudeCodeStop",
    "ClaudeCodeOpen",
    "ClaudeCodeClose",
    "ClaudeCodeDiffAccept",
    "ClaudeCodeDiffDeny",
    "ClaudeCodeCloseAllDiffs",
  },
  opts = function()
    return {
      -- Server
      auto_start = true,
      log_level = "info",
      terminal_cmd = nil, -- uses `claude` from PATH

      -- Selection tracking
      track_selection = true,
      visual_demotion_delay_ms = 50,
      focus_after_send = false,

      -- Terminal
      terminal = {
        split_side = "right",
        split_width_percentage = 0.30,
        -- tmux split when nvim runs inside tmux; outside tmux claudecode falls back to its native terminal.
        -- The module is "claudecode-providers" (the README's require("claude-tmux") is stale).
        -- provider = "tmux" is forced: "auto" picks kitty first, and KITTY_WINDOW_ID leaks into tmux.
        -- toggle_key = false (nil would keep the default): the default <C-j> would replace the tmux C-j
        -- navigation binding in tmux.conf and `unbind -n C-j` on close; the existing C-hjkl tmux bindings
        -- already move out of the Claude pane.
        provider = tmux_provider(),
        auto_close = true,
        auto_insert = true,
      },

      -- Diffs
      diff_opts = {
        layout = "vertical", -- "vertical" | "horizontal" | "unified"
        open_in_new_tab = false,
        keep_terminal_focus = false,
      },
    }
  end,
  keys = {
    { "<leader>a", nil, desc = "AI/Claude Code" },
    { "<leader>ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude" },
    { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude" },
    { "<leader>ar", "<cmd>ClaudeCode --resume<cr>", desc = "Resume Claude" },
    { "<leader>aC", "<cmd>ClaudeCode --continue<cr>", desc = "Continue Claude" },
    { "<leader>am", "<cmd>ClaudeCodeSelectModel<cr>", desc = "Select Claude model" },
    { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add current buffer" },
    { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Send to Claude" },
    {
      "<leader>as",
      "<cmd>ClaudeCodeTreeAdd<cr>",
      desc = "Add file",
      ft = { "NvimTree", "neo-tree", "oil", "minifiles", "netrw", "snacks_picker_list" },
    },
    -- Diff management
    { "<leader>aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept diff" },
    { "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Deny diff" },
  },
}
