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

    -- Swap keeps focus in place (L|R* -> R|L*): the neighbour moves in, the cursor doesn't follow.
    -- Matches the Ctrl+Alt+Shift+hjkl swap binds in tmux.conf.
    local swap_dirs = { h = "left", j = "down", k = "up", l = "right" }
    tmux.swap = function(direction)
      tmux.execute({ "swap-pane", "-d", "-t", os.getenv("TMUX_PANE"), "-s", "{" .. swap_dirs[direction] .. "-of}" })
    end
    local nvim = require("tmux.wrapper.nvim")
    nvim.swap = function(direction, count)
      local cur_win = vim.api.nvim_get_current_win()
      local target_win = vim.fn.win_getid(vim.fn.winnr(count .. direction))
      local cur_buf = vim.api.nvim_win_get_buf(cur_win)
      vim.api.nvim_win_set_buf(cur_win, vim.api.nvim_win_get_buf(target_win))
      vim.api.nvim_win_set_buf(target_win, cur_buf)
    end
  end,
}
