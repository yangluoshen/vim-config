return {
  "h3pei/copy-file-path.nvim",
  config = function()
    -- The plugin has no source-buffer resolver hook. Keep all its commands
    -- consistent here, including ranges and batch copies of scratch views.
    local source = require("config.source-file")
    local function copy(value)
      if not value then
        vim.notify("No source file path available", vim.log.levels.WARN)
        return
      end
      vim.fn.setreg("+", value)
      vim.notify("Copied: " .. value, vim.log.levels.INFO)
    end
    local formats = {
      RelativeFilePath = ":.",
      AbsoluteFilePath = ":p",
      RelativeFilePathFromHome = ":~",
      FileName = ":t",
    }
    local function current(mods, opts)
      local path = source.path()
      if not path then
        return copy(nil)
      end
      path = vim.fn.fnamemodify(path, mods)
      if opts.range > 0 then
        local first, last = source.range(opts.line1, opts.line2)
        path = path .. ":" .. first .. (first ~= last and ("-" .. last) or "")
      end
      copy(path)
    end
    for name, mods in pairs(formats) do
      vim.api.nvim_create_user_command("Copy" .. name, function(opts)
        current(mods, opts)
      end, { range = true, force = true, desc = "Copy source " .. name })
      vim.api.nvim_create_user_command(
        "CopyAll" .. name:gsub("FilePath", "FilePaths"):gsub("FileName", "FileNames"),
        function(opts)
          local paths, seen = {}, {}
          for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(buf) then
              local path = source.path(buf)
              if path and not seen[path] then
                seen[path] = true
                paths[#paths + 1] = vim.fn.fnamemodify(path, mods)
              end
            end
          end
          local separators = { ["\\n"] = "\n", ["\\t"] = "\t" }
          local separator = opts.args ~= "" and (separators[opts.args] or opts.args) or " "
          copy(#paths > 0 and table.concat(paths, separator) or nil)
        end,
        { nargs = "?", force = true, desc = "Copy all source " .. name .. "s" }
      )
    end
    vim.api.nvim_create_user_command("CopyFilePath", function(opts)
      current(":.", opts)
    end, { range = true, force = true, desc = "Copy relative source file path" })
  end,
}
