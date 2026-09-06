-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- File actions must use the Markdown source, not the Reader scratch URI.
local source_file = require("config.source-file")
for _, key in ipairs({ "B", "Y" }) do
  vim.keymap.set({ "n", "x" }, "<leader>g" .. key, function()
    source_file.call(function(first, last)
      Snacks.gitbrowse({
        line_start = first,
        line_end = last,
        open = key == "Y" and function(url)
          vim.fn.setreg("+", url)
        end or nil,
        notify = key ~= "Y",
      })
    end)
  end, { desc = key == "Y" and "Git Browse (copy)" or "Git Browse (open)" })
end
vim.keymap.set("n", "<leader>gf", function()
  source_file.call(function()
    Snacks.picker.git_log_file()
  end)
end, { desc = "Git Current File History" })
vim.keymap.set("n", "<leader>gb", function()
  source_file.call(function()
    Snacks.picker.git_log_line()
  end)
end, { desc = "Git Blame Line" })
