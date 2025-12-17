-- nvim-lint compatible linter definition for gostructs
-- Usage with nvim-lint:
--   require('lint').linters.gostructs = require('gostructs.linter')
--   require('lint').linters_by_ft.go = { 'gostructs' }

local severity_map = {
  error = vim.diagnostic.severity.ERROR,
  warning = vim.diagnostic.severity.WARN,
  info = vim.diagnostic.severity.INFO,
  hint = vim.diagnostic.severity.HINT,
}

return {
  cmd = "gostructs",
  stdin = false,
  append_fname = false,
  args = { "-json", "./..." },
  stream = "stdout",
  ignore_exitcode = true,
  parser = function(output, bufnr)
    local diagnostics = {}
    local bufname = vim.api.nvim_buf_get_name(bufnr)
    local abs_bufname = vim.fn.fnamemodify(bufname, ":p")

    local ok, decoded = pcall(vim.json.decode, output)
    if not ok or not decoded or not decoded.diagnostics then
      return diagnostics
    end

    -- Handle empty arrays (vim.json returns userdata for empty arrays)
    if type(decoded.diagnostics) ~= "table" or vim.tbl_isempty(decoded.diagnostics) then
      return diagnostics
    end

    for _, diag in ipairs(decoded.diagnostics) do
      local file = diag.location and diag.location.file or ""
      if vim.fn.fnamemodify(file, ":p") == abs_bufname then
        local message = diag.message or "issue detected"
        if diag.related then
          message = string.format("%s (related: %s)", message, diag.related.name)
        end

        table.insert(diagnostics, {
          lnum = (diag.location.line or 1) - 1,
          col = (diag.location.column or 1) - 1,
          message = message,
          severity = severity_map[diag.severity] or vim.diagnostic.severity.WARN,
          source = "gostructs",
          code = diag.type,
        })
      end
    end

    return diagnostics
  end,
}
