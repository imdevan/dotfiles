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
}
