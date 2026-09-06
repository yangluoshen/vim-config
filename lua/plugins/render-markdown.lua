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
    config = function(_, opts)
      local root = LazyVim.root
      root.detectors.markdown_source = function(buf)
        local source = require("config.source-file").buffer(buf)
        return source and source ~= buf and root.get({ buf = source }) or {}
      end
      local spec = vim.g.root_spec or root.spec
      if not vim.tbl_contains(spec, "markdown_source") then
        vim.g.root_spec = vim.list_extend({ "markdown_source" }, spec)
      end
      require("markdown-table-wrap").setup(opts)
    end,
    opts = {
      auto_preview = true,
      reader = { auto_open = "always" },
      mappings = {
        reader = { passthrough = { H = "previous_buffer", L = "next_buffer" } },
      },
    },
  },
}
