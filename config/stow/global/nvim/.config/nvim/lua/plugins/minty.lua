-- Paste the picked color whenever the picker closes (q, <Esc>, <C-s>, Save button).
-- If the cursor was on a hex color, that color is replaced; otherwise "#rrggbb" is
-- inserted after the cursor. <C-c> closes without pasting.

local cancelled = false

local function apply(ctx, s)
  if cancelled or not vim.api.nvim_win_is_valid(ctx.win) then
    return
  end
  local buf = vim.api.nvim_win_get_buf(ctx.win)
  local row, col = ctx.pos[1], ctx.pos[2]
  local new = s.new_hex

  if ctx.had_hex then
    if new == s.hex then
      return
    end
    -- replace the occurrence of the original hex that the cursor was on
    local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
    local init = 1
    while true do
      local from, to = line:find(s.hex, init, true)
      if not from then
        return -- already replaced (e.g. by minty's own save)
      end
      if col + 1 >= from - 1 and col + 1 <= to then
        vim.api.nvim_buf_set_text(buf, row - 1, from - 1, row - 1, to, { new })
        return
      end
      init = to + 1
    end
  else
    local line = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1] or ""
    local at = #line == 0 and 0 or math.min(col + 1, #line) -- after cursor, like `p`
    local text = "#" .. new
    vim.api.nvim_buf_set_text(buf, row - 1, at, row - 1, at, { text })
    vim.api.nvim_win_set_cursor(ctx.win, { row, at + #text - 1 })
  end
end

local function close_mappings(bufs)
  for _, b in ipairs(type(bufs) == "table" and bufs or { bufs }) do
    -- route save through the normal close so the paste only happens once
    vim.keymap.set("n", "<C-s>", function()
      require("volt").close()
    end, { buffer = b })
    vim.keymap.set("n", "<C-c>", function()
      cancelled = true
      require("volt").close()
    end, { buffer = b, desc = "Close without pasting" })
  end
end

return {
  { "nvzone/volt", lazy = true },
  {
    "nvzone/minty",
    cmd = { "Shades", "Huefy" },
    keys = {
      { "<leader>pC", "<cmd>Huefy<cr>", desc = "Color picker (Huefy)" },
      { "<leader>pK", "<cmd>Shades<cr>", desc = "Color shades (Shades)" },
    },
    opts = {
      huefy = { mappings = close_mappings },
      shades = { mappings = close_mappings },
    },
    config = function(_, opts)
      require("minty").setup(opts) -- must run before minty.shades is required

      for _, name in ipairs({ "huefy", "shades" }) do
        local mod = require("minty." .. name)
        local s = require("minty." .. name .. ".state")
        local open = mod.open

        mod.open = function()
          cancelled = false
          local ctx = {
            win = vim.api.nvim_get_current_win(),
            pos = vim.api.nvim_win_get_cursor(0),
            had_hex = require("minty.utils").hex_on_cursor() ~= nil,
          }
          open()
          vim.api.nvim_create_autocmd("BufWipeout", {
            buffer = name == "huefy" and s.palette_buf or s.buf,
            once = true,
            callback = function()
              vim.schedule(function()
                apply(ctx, s)
              end)
            end,
          })
        end
      end
    end,
  },
}
