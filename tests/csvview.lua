-- Run: nvim --headless -i NONE '+luafile ~/.config/nvim/tests/csvview.lua'
local fixture = vim.fn.tempname()
vim.fn.mkdir(fixture, "p")
local ok, err = pcall(function()
  for _, ext in ipairs({ "csv", "tsv", "txt" }) do
    local delimiter = ext == "tsv" and "\t" or ","
    local path = fixture .. "/sample." .. ext
    local lines = { "name" .. delimiter .. "value", "Alice" .. delimiter .. "42" }
    vim.fn.writefile(lines, path)
    vim.cmd.edit(vim.fn.fnameescape(path))
    local csv = require("csvview")
    if ext == "txt" then
      assert(not csv.is_enabled(0), "plain text must stay disabled")
    else
      assert(vim.bo.filetype == ext, "filetype detection failed: " .. ext)
      assert(csv.is_enabled(0), "auto-enable failed: " .. ext)
      assert(require("csvview.view").get(0).opts.view.display_mode == "border", "border mode missing")
      assert(vim.b.csvview_info.delimiter.text == delimiter, "wrong delimiter")
      assert(vim.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), lines), "contents changed")
      vim.cmd.CsvViewToggle()
      assert(not csv.is_enabled(0), "manual toggle failed")
    end
  end
end)
vim.fn.delete(fixture, "rf")
if not ok then
  print(err)
  vim.cmd("cquit 1")
end
print("csvview: CSV/TSV auto-enable, border mode, delimiters and manual toggle OK")
vim.cmd("qa!")
