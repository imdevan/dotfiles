-- Seamless Ctrl+hjkl navigation between nvim windows and tmux panes
-- https://github.com/aserowy/tmux.nvim
-- tmux side: TPM plugin aserowy/tmux.nvim in ~/.config/tmux/tmux.conf
-- <C-hjkl> keymaps live in config/keymaps.lua (LazyVim's defaults would override them here)
return {
  "aserowy/tmux.nvim",
  event = "VeryLazy",
  opts = {
    copy_sync = { enable = false },
    navigation = {
      cycle_navigation = false, -- at the edge of nvim, hand off to tmux instead of wrapping
      enable_default_keybindings = false,
      persist_zoom = false,
    },
    swap = {
      cycle_navigation = false,
      enable_default_keybindings = false, -- remapped to Ctrl+Alt+Shift+hjkl in config/keymaps.lua
    },
    resize = {
      -- Default is <M-hjkl>, which collides with tmux window switching (M-h / M-l)
      enable_default_keybindings = false, -- remapped to Ctrl+Shift+hjkl in config/keymaps.lua
      resize_step_x = 5,
      resize_step_y = 2,
    },
  },
  config = function(_, opts)
    require("tmux").setup(opts)
    -- Hand off to tmux with select-pane (no -Z) so leaving a zoomed tmux pane unzooms it
    local tmux = require("tmux.wrapper.tmux")
    local dirs = { h = "L", j = "D", k = "U", l = "R" }
    tmux.change_pane = function(direction)
      tmux.execute({ "select-pane", "-t", os.getenv("TMUX_PANE"), "-" .. dirs[direction] })
      vim.o.laststatus = vim.o.laststatus
    end
  end,
}
