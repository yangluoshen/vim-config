-- Resolve Markdown scratch views without changing their buffer names.
local M = {}

function M.buffer(buf)
  buf = (not buf or buf == 0) and vim.api.nvim_get_current_buf() or buf
  local plugin = package.loaded["markdown-table-wrap"]
  if plugin and (vim.b[buf].markdown_table_wrap_reader or plugin.state.buf == buf) then
    return plugin.resolve_source_buffer(buf)
  end
  return buf
end

function M.path(buf)
  local source = M.buffer(buf)
  if not source or not vim.api.nvim_buf_is_valid(source) or vim.bo[source].buftype ~= "" then
    return nil
  end
  local path = vim.api.nvim_buf_get_name(source)
  return path ~= "" and not path:match("^%a[%w+.-]*://") and path or nil
end

function M.range(first, last)
  local buf = vim.api.nvim_get_current_buf()
  local plugin = package.loaded["markdown-table-wrap"]
  local lines
  if plugin and vim.b[buf].markdown_table_wrap_reader then
    -- Only range operations need the complete row map; path-only copies do not.
    local state = require("markdown-table-wrap.reader").get_state(buf)
    lines = state and state.reader_to_source
  elseif plugin and plugin.state.buf == buf then
    lines = plugin.state.float_rendered and plugin.state.float_rendered.source_lnums
  end
  if lines then
    first, last = assert(lines[first], "Missing source row"), assert(lines[last], "Missing source row")
  end
  return math.min(first, last), math.max(first, last)
end

-- Run file actions with the source buffer and cursor, then return to the Reader.
function M.call(action)
  local view = vim.api.nvim_get_current_buf()
  local source = M.buffer(view)
  if not source then
    vim.notify("Markdown source buffer is no longer available", vim.log.levels.WARN)
    return
  end
  if source == view then
    return action()
  end
  local context = require("markdown-table-wrap").get_state(view)
  local visual = vim.fn.mode():match("[vV\22]") ~= nil
  local first, last = vim.fn.line("."), vim.fn.line(".")
  if visual then
    first = vim.fn.line("v")
  end
  first, last = M.range(first, last)
  if visual then
    vim.cmd("normal! " .. string.char(27))
  end
  local ok, result = pcall(vim.api.nvim_buf_call, source, function()
    local win, saved = vim.api.nvim_get_current_win(), vim.fn.winsaveview()
    vim.api.nvim_win_set_cursor(win, { context.cursor.source_lnum, context.cursor.source_col })
    local success, ret = pcall(action, first, last)
    if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == source then
      vim.api.nvim_win_call(win, function()
        vim.fn.winrestview(saved)
      end)
    end
    if not success then
      error(ret)
    end
    return ret
  end)
  if visual and vim.api.nvim_get_current_buf() == view then
    vim.cmd("normal! gv")
  end
  if not ok then
    error(result)
  end
  return result
end

return M
