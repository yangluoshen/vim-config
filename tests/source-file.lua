-- Run with the full config, using isolated XDG_CACHE_HOME and XDG_STATE_HOME:
-- nvim --headless -i NONE -c "lua vim.schedule(function() dofile(vim.fn.stdpath('config') .. '/tests/source-file.lua') end)"
-- Clipboard and browser calls are captured; only the temporary fixture is written.
local fixture = vim.fn.tempname()
local failures, checks = {}, 0
local function check(name, actual, expected)
  checks = checks + 1
  if not vim.deep_equal(actual, expected) then
    failures[#failures + 1] = { name = name, actual = actual, expected = expected }
  end
end
local ok, err = pcall(function()
  local dir = fixture .. "/project"
  vim.fn.mkdir(dir .. "/other", "p")
  local lines = {
    "# Reader path regression",
    "",
    "| 字段 | 描述 |",
    "| --- | --- |",
    "| name | 一段需要在窄窗口里折成多行的中文内容，一段需要在窄窗口里折成多行的中文内容。 |",
    "",
    "Paragraph after the table.",
  }
  vim.fn.writefile(lines, dir .. "/design.md")
  vim.fn.writefile(lines, dir .. "/other/design.md")
  vim.fn.writefile({ "ordinary file" }, dir .. "/notes.txt")
  local function git(args)
    local cmd = {
      "git",
      "-c",
      "core.hooksPath=/dev/null",
      "-c",
      "commit.gpgsign=false",
      "-c",
      "user.name=Regression Test",
      "-c",
      "user.email=test@example.invalid",
    }
    vim.list_extend(cmd, args)
    local result = vim.system(cmd, { cwd = dir, text = true }):wait()
    assert(result.code == 0, result.stderr)
  end
  git({ "init", "-q", "-b", "main" })
  git({ "add", "design.md", "other/design.md", "notes.txt" })
  git({ "commit", "-qm", "fixture" })
  git({ "remote", "add", "origin", "https://github.com/example/reader-path-regression.git" })
  vim.cmd.edit(vim.fn.fnameescape(dir .. "/design.md"))
  assert(
    vim.wait(5000, function()
      return vim.b.markdown_table_wrap_reader == true
    end, 20),
    "Reader not opened"
  )
  require("lazyvim.config").load("keymaps")
  local reader = vim.api.nvim_get_current_buf()
  local plugin = require("markdown-table-wrap")
  local source = plugin.resolve_source_buffer(reader)
  local path = vim.api.nvim_buf_get_name(source)
  local project = vim.fs.dirname(path)
  local copied
  vim.fn.setreg = function(register, value)
    assert(register == "+")
    copied = value
  end
  vim.notify = function() end
  local function copy(command)
    copied = "<unchanged>"
    vim.cmd(command)
    return copied
  end
  local formats = {
    CopyAbsoluteFilePath = ":p",
    CopyRelativeFilePath = ":.",
    CopyRelativeFilePathFromHome = ":~",
    CopyFileName = ":t",
    CopyFilePath = ":.",
  }
  for command, mods in pairs(formats) do
    check(command, copy(command), vim.fn.fnamemodify(path, mods))
  end
  local state = require("markdown-table-wrap.reader").get_state(reader)
  local prose, data
  for row, line in ipairs(state.lines) do
    if line:find("Paragraph after", 1, true) then
      prose = row
    end
    if state.reader_to_source[row] == 5 and not data then
      data = row
    end
  end
  assert(prose and prose ~= 7 and data, "Fixture must change displayed line numbers")
  for command, mods in pairs(formats) do
    local prefix = vim.fn.fnamemodify(path, mods)
    check(command .. " source line", copy(prose .. command), prefix .. ":7")
    check(command .. " source range", copy(data .. "," .. prose .. command), prefix .. ":5-7")
  end
  check(
    "wrapped row range collapses to source row",
    copy(data .. "," .. (data + 1) .. "CopyAbsoluteFilePath"),
    path .. ":5"
  )
  check("Reader remains selected", vim.api.nvim_get_current_buf(), reader)
  check("project root", LazyVim.root(), vim.uv.fs_realpath(project))
  local original_cwd = vim.fn.getcwd()
  vim.cmd.lcd(vim.fn.fnameescape(project))
  check("relative path in project cwd", copy("CopyRelativeFilePath"), "design.md")
  check("relative alias in project cwd", copy("CopyFilePath"), "design.md")
  vim.cmd.lcd(vim.fn.fnameescape(original_cwd))
  local extra = { project .. "/notes.txt", project .. "/other/design.md" }
  for _, name in ipairs(extra) do
    vim.fn.bufload(vim.fn.bufadd(name))
  end
  local scratch = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(scratch, "test://scratch")
  local batches = {
    CopyAllAbsoluteFilePaths = ":p",
    CopyAllRelativeFilePaths = ":.",
    CopyAllRelativeFilePathsFromHome = ":~",
    CopyAllFileNames = ":t",
  }
  for command, mods in pairs(batches) do
    local expected = {}
    for _, name in ipairs({ path, unpack(extra) }) do
      expected[#expected + 1] = vim.fn.fnamemodify(name, mods)
    end
    check(command, copy(command .. " \\n"), table.concat(expected, "\n"))
    check(command .. " separator", copy(command .. " ,"), table.concat(expected, ","))
  end
  vim.api.nvim_win_set_cursor(0, { prose, 0 })
  local mapping = vim.fn.maparg(" gY", "n", false, true)
  assert(mapping.callback, "Git copy mapping missing")
  copied = nil
  mapping.callback()
  check(
    "Git URL source file and line",
    copied,
    "https://github.com/example/reader-path-regression/blob/main/design.md#L7-L7"
  )
  check("Git copy preserves Reader", vim.api.nvim_get_current_buf(), reader)
  local opened
  vim.ui.open = function(url)
    opened = url
  end
  vim.fn.maparg(" gB", "n", false, true).callback()
  check("Git open source URL", opened, "https://github.com/example/reader-path-regression/blob/main/design.md#L7-L7")
  vim.api.nvim_win_set_cursor(0, { data, 0 })
  vim.cmd("normal! V")
  vim.api.nvim_win_set_cursor(0, { prose, 0 })
  local visual = vim.fn.maparg(" gY", "x", false, true)
  copied = nil
  visual.callback()
  check(
    "Git URL source selection",
    copied,
    "https://github.com/example/reader-path-regression/blob/main/design.md#L5-L7"
  )
  check("Git copy preserves visual mode", vim.fn.mode(), "V")
  vim.cmd("normal! " .. string.char(27))
  local proc = require("snacks.picker.source.proc")
  local run_proc = proc.proc
  local git_commands = {}
  proc.proc = function(opts, ctx)
    if opts.cmd == "git" then
      git_commands[#git_commands + 1] = vim.deepcopy(opts.args)
    end
    return run_proc(opts, ctx)
  end
  for _, key in ipairs({ "gf", "gb" }) do
    git_commands = {}
    vim.api.nvim_win_set_cursor(0, { prose, 0 })
    vim.fn.maparg(" " .. key, "n", false, true).callback()
    vim.wait(3000, function()
      local p = Snacks.picker.get()[1]
      return p and #p:items() > 0
    end, 20)
    local matched = false
    for _, args in ipairs(git_commands) do
      for index, arg in ipairs(args) do
        if key == "gb" and arg == "-L" and args[index + 1] == "7,+1:" .. path then
          matched = true
        end
        if key == "gf" and arg == "--" and args[index + 1] == path then
          matched = true
        end
      end
    end
    check(key .. " Git arguments use source position", matched, true)
    local pickers = Snacks.picker.get()
    check(key .. " opens picker", #pickers > 0, true)
    local p = pickers[1]
    if p then
      check(key .. " source buffer", p:filter().current_buf, source)
      local items = p:items()
      check(key .. " finds source history", #items > 0, true)
      p:close()
    end
    vim.wait(50, function()
      return false
    end, 10)
    check(key .. " preserves Reader", vim.api.nvim_get_current_buf(), reader)
  end
  proc.proc = run_proc
  -- Float preview has a separate scratch buffer and shares the same source.
  vim.api.nvim_win_set_cursor(0, { data, 0 })
  vim.cmd.MarkdownTableFloatPreview()
  vim.wait(500, function()
    return plugin.state.win and vim.api.nvim_win_is_valid(plugin.state.win)
  end, 20)
  assert(plugin.state.win, "Float not opened")
  vim.api.nvim_set_current_win(plugin.state.win)
  check("Float source path", copy("CopyAbsoluteFilePath"), path)
  local float_line = plugin.state.float_rendered.source_lnums[vim.fn.line(".")]
  check("Float source line", copy(".CopyAbsoluteFilePath"), path .. ":" .. float_line)
  vim.cmd.MarkdownTableToggleReader()
  local renamed = project .. "/renamed 中文.md"
  vim.api.nvim_buf_set_name(source, renamed)
  check("source rename while viewing", copy("CopyAbsoluteFilePath"), renamed)
  -- Plain buffers and non-file buffers retain sensible behavior.
  local plain = vim.fn.bufnr(extra[1])
  vim.api.nvim_set_current_buf(plain)
  check("ordinary file", copy("CopyAbsoluteFilePath"), extra[1])
  vim.api.nvim_set_current_buf(scratch)
  check("scratch does not copy URI", copy("CopyAbsoluteFilePath"), "<unchanged>")
  vim.cmd.enew()
  check("unnamed buffer does not copy cwd", copy("CopyAbsoluteFilePath"), "<unchanged>")
end)
if not ok then
  failures[#failures + 1] = { error = err }
end
vim.fn.delete(fixture, "rf")
print(vim.json.encode({ checks = checks, failures = failures }))
vim.cmd(#failures > 0 and "cquit 1" or "qa!")
