-- Omarchy (Linux): use the theme omarchy currently has active.
-- Anywhere else (macOS): use the default theme picked in colorscheme.lua.
-- Live theme switching is handled in omarchy-theme-hotreload.lua.
local omarchy_theme = vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")

if vim.uv.fs_stat(omarchy_theme) then
  return dofile(omarchy_theme)
end

return require("plugins.colorscheme")
