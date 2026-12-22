-- Default themes, used by theme.lua whenever omarchy isn't managing the theme.
--
-- To switch: change `active` to any key in `themes`.
-- To add one: add an entry with the `colorscheme` name and the plugin's `spec`.
local active = "catppuccin" -- catppuccin | gruvbox | kanagawa | rose-pine | tokyonight
local transparent = true

-- lazy.nvim imports this file directly too, so stay out of the way on omarchy.
if vim.uv.fs_stat(vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua")) then
  return {}
end

-- Follow the macOS light/dark setting; dark everywhere else.
local function is_dark_mode()
  if vim.fn.has("mac") == 0 then
    return true
  end
  return vim.fn.system({ "defaults", "read", "-g", "AppleInterfaceStyle" }):match("Dark") ~= nil
end

-- Palette color names for markdown h1-h6: https://catppuccin.com/palette/
local function catppuccin_headings(names)
  return function(colors)
    local highlights = {}
    for level, name in ipairs(names) do
      local hl = { fg = colors[name], style = { "bold" } }
      highlights["@markup.heading." .. level .. ".markdown"] = hl
      highlights["markdownH" .. level] = hl -- without treesitter
    end
    return highlights
  end
end

local themes = {
  -- https://github.com/catppuccin/nvim
  catppuccin = {
    -- Not "catppuccin": Neovim ships a builtin colorscheme with that name.
    colorscheme = "catppuccin-nvim",
    spec = {
      "catppuccin/nvim",
      name = "catppuccin",
      opts = function(_, opts)
        return vim.tbl_deep_extend("force", opts, {
          flavour = is_dark_mode() and "macchiato" or "latte",
          transparent_background = transparent,
          float = { transparent = transparent, solid = false },
          highlight_overrides = {
            macchiato = catppuccin_headings({ "blue", "green", "peach", "red", "mauve", "rosewater" }),
            latte = catppuccin_headings({ "lavender", "mauve", "pink", "sky", "green", "rosewater" }),
          },
        })
      end,
    },
  },

  -- https://github.com/ellisonleao/gruvbox.nvim
  gruvbox = {
    colorscheme = "gruvbox",
    spec = {
      "ellisonleao/gruvbox.nvim",
      opts = { transparent_mode = transparent },
    },
  },

  -- https://github.com/rebelot/kanagawa.nvim
  kanagawa = {
    colorscheme = "kanagawa",
    spec = {
      "rebelot/kanagawa.nvim",
      opts = { transparent = transparent },
    },
  },

  -- https://github.com/rose-pine/neovim
  ["rose-pine"] = {
    colorscheme = "rose-pine",
    spec = {
      "rose-pine/neovim",
      name = "rose-pine",
      opts = { styles = { transparency = transparent } },
    },
  },

  -- https://github.com/folke/tokyonight.nvim
  tokyonight = {
    colorscheme = "tokyonight",
    spec = {
      "folke/tokyonight.nvim",
      opts = {
        transparent = transparent,
        styles = {
          sidebars = transparent and "transparent" or "dark",
          floats = transparent and "transparent" or "dark",
        },
      },
    },
  },
}

local theme = assert(themes[active], "colorscheme.lua: unknown theme '" .. active .. "'")

return {
  theme.spec,
  { "LazyVim/LazyVim", opts = { colorscheme = theme.colorscheme } },
}
