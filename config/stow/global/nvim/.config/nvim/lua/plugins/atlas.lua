-- Review PRs / manage issues (GitHub, GitLab, Bitbucket, Azure DevOps, Jira)
-- https://github.com/emrearmagan/atlas.nvim
return {
  "emrearmagan/atlas.nvim",
  cmd = "Atlas",
  dependencies = {
    "nvim-mini/mini.icons",
    "sindrets/diffview.nvim", -- PR diffs
  },
  keys = {
    { "<leader>Aa", "<cmd>Atlas<cr>", desc = "Atlas" },
    { "<leader>Ap", "<cmd>Atlas pulls .<cr>", desc = "Atlas pull requests" },
    { "<leader>Ai", "<cmd>Atlas issues .<cr>", desc = "Atlas issues" },
    { "<leader>Ar", "<cmd>Atlas review .<cr>", desc = "Atlas review current PR" },
  },
  ---@type AtlasConfig
  opts = {},
}
