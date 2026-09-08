return {
  {
    "hat0uma/csvview.nvim",
    cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
    opts = { view = { display_mode = "border" } },
    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("csvview_auto_enable", { clear = true }),
        pattern = { "csv", "tsv" },
        callback = function(event)
          require("csvview").enable(event.buf)
        end,
      })
    end,
  },
}
