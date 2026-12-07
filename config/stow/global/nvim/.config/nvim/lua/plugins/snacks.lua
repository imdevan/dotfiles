-- https://github.com/folke/snacks.nvim/tree/main/docs
-- https://github.com/folke/snacks.nvim/blob/main/docs/styles.md

-- additional snacks
return {
  "folke/snacks.nvim",
  opts = function(_, opts)
    opts.picker = {
      -- Side bar options
      hidden = true, -- for hidden files
      ignored = false, -- for .gitignore files

      sources = {
        -- Explorer
        explorer = {
          auto_close = true,
          -- Picker defaults use <C-j>/<C-k> to move the list; use them to leave for the tmux pane below/above.
          -- Calls tmux directly: tmux.nvim treats a sidebar picker as bordering only its own side,
          -- and the sidebar is full height, so there is no nvim window below or above it anyway.
          actions = {
            -- <C-l>: back to the file you were in, keeping the tree open
            focus_file = function(picker)
              vim.cmd.stopinsert()
              -- auto_close would shut the tree as soon as it loses focus, so pause it until we come back
              picker.opts.auto_close = false
              vim.api.nvim_set_current_win(picker.main)
              vim.api.nvim_create_autocmd("WinEnter", {
                callback = function()
                  if picker.closed then
                    return true -- remove this autocmd
                  end
                  if picker:is_focused() then
                    picker.opts.auto_close = true
                    return true
                  end
                end,
              })
            end,
            tmux_down = function()
              local pane = vim.env.TMUX_PANE
              if pane then
                vim.system({ "tmux", "if", "-F", "-t", pane, "#{pane_at_bottom}", "", "select-pane -D -t " .. pane })
              end
            end,
            tmux_up = function()
              local pane = vim.env.TMUX_PANE
              if pane then
                vim.system({ "tmux", "if", "-F", "-t", pane, "#{pane_at_top}", "", "select-pane -U -t " .. pane })
              end
            end,
          },
          win = {
            input = {
              keys = {
                ["<c-j>"] = { "tmux_down", mode = { "i", "n" } },
                ["<c-k>"] = { "tmux_up", mode = { "i", "n" } },
                ["<c-l>"] = { "focus_file", mode = { "i", "n" } },
              },
            },
            list = {
              keys = {
                ["<c-j>"] = "tmux_down",
                ["<c-k>"] = "tmux_up",
                ["<c-l>"] = "focus_file",
              },
            },
          },
          -- focus = "input",
          -- todo: fix sort, reverts back after first load
          -- sort = {
          -- fields = { "type:asc", "score:desc" },
          -- },
        },

        -- Grep search settings
        -- Show hidden files
        -- Ignore .gitignore and the like
        grep = {
          hidden = true,
          ignored = false,
        },
      },
    }

    opts.terminal = {
      win = {
        style = "float",
        -- width = math.floor(vim.o.columns * 0.5),
        -- height = math.floor(vim.o.lines * 0.5),
        -- height = 1,
        -- height = 10,

        -- large layout
        height = vim.o.lines - 8,
        width = vim.o.columns - 16,

        -- height = 15,
        -- height = 20,
        -- width = math.max(45, math.floor(vim.o.columns * 0.5)),
        border = "rounded",
      },
      -- Suppress exit notifications
      notify_on_exit = false,
    }

    opts.lazygit = {
      win = {
        border = false,
        height = math.floor(vim.o.lines),
        width = math.floor(vim.o.columns),
      },
    }

    -- Disable indent guide lines
    opts.indent = { enabled = false }

    -- Zen Mode options
    -- https://github.com/folke/snacks.nvim/blob/main/docs/styles.md#zen
    opts.zen = {
      -- You can add any `Snacks.toggle` id here.
      -- Toggle state is restored when the window is closed.
      -- Toggle config options are NOT merged.
      ---@type table<string, boolean>
      toggles = {
        dim = false,
        git_signs = true,
        mini_diff_signs = true,
        -- diagnostics = false,
        -- inlay_hints = false,
      },
      wo = {},
      win = {
        height = math.floor(vim.o.lines - 6),
        width = 120,
        backdrop = {
          transparent = false,
          blend = 99,
        },
      },
      on_open = function()
        vim.wo.number = false
        vim.wo.wrap = false
        vim.wo.relativenumber = false
      end,
      on_close = function()
        vim.wo.number = true
        vim.wo.wrap = true
        vim.wo.relativenumber = true
      end,
    }
  end,
}
