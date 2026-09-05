return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    cmd = { "RenderMarkdown" },
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.icons" },
    opts = { pipe_table = { enabled = false } },
  },
  {
    "ice345/markdown-table-wrap.nvim",
    ft = { "markdown" },
    cmd = { "MarkdownTableReader", "MarkdownTableToggleReader", "MarkdownTableFloatPreview" },
    keys = {
      { "<leader>um", "<cmd>MarkdownTableToggleReader<cr>", desc = "Markdown Reader" },
    },
    opts = {
      auto_preview = true,
      reader = { auto_open = "always" },
      mappings = {
        reader = { passthrough = { H = "previous_buffer", L = "next_buffer" } },
      },
    },
  },
}
