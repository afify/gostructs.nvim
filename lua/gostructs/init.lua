-- gostructs.nvim - Neovim integration for gostructs
-- Detect unused and duplicate structs in Go code
-- https://github.com/gostructs/gostructs

local M = {}

---@class GostructsConfig
---@field bin string Path to gostructs binary
---@field args table Additional arguments
---@field run_on_save boolean Run analysis on save
---@field diagnostic_severity integer vim.diagnostic.severity level

---@type GostructsConfig
local defaults = {
  bin = "gostructs",
  args = {},
  run_on_save = true,
  diagnostic_severity = vim.diagnostic.severity.WARN,
}

M._config = {}
M.ns = vim.api.nvim_create_namespace("gostructs")

local severity_map = {
  error = vim.diagnostic.severity.ERROR,
  warning = vim.diagnostic.severity.WARN,
  info = vim.diagnostic.severity.INFO,
  hint = vim.diagnostic.severity.HINT,
}

---Parse JSON output from gostructs
---@param output string JSON output from gostructs
---@param bufnr integer Buffer number
---@return table[] diagnostics
local function parse_json(output, bufnr)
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
        severity = severity_map[diag.severity] or M._config.diagnostic_severity,
        source = "gostructs",
        code = diag.type,
      })
    end
  end

  return diagnostics
end

---Run gostructs on buffer
---@param bufnr? integer Buffer number (default: current)
function M.run(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()

  if vim.bo[bufnr].filetype ~= "go" then
    return
  end

  local bufname = vim.api.nvim_buf_get_name(bufnr)
  if bufname == "" then
    return
  end

  local cmd = { M._config.bin, "-json" }
  vim.list_extend(cmd, M._config.args)
  table.insert(cmd, "./...")

  local cwd = vim.fn.fnamemodify(bufname, ":h")

  vim.system(cmd, {
    cwd = cwd,
    text = true,
  }, function(result)
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(bufnr) then
        return
      end

      local output = result.stdout or ""
      local diagnostics = parse_json(output, bufnr)
      vim.diagnostic.set(M.ns, bufnr, diagnostics)
    end)
  end)
end

---Clear diagnostics
---@param bufnr? integer Buffer number (default: current)
function M.clear(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  vim.diagnostic.set(M.ns, bufnr, {})
end

---Setup gostructs.nvim
---@param opts? GostructsConfig
function M.setup(opts)
  M._config = vim.tbl_deep_extend("force", defaults, opts or {})

  vim.api.nvim_create_user_command("GoStructs", function()
    M.run()
  end, { desc = "Run gostructs analysis" })

  vim.api.nvim_create_user_command("GoStructsClear", function()
    M.clear()
  end, { desc = "Clear gostructs diagnostics" })

  if M._config.run_on_save then
    local group = vim.api.nvim_create_augroup("gostructs", { clear = true })
    vim.api.nvim_create_autocmd("BufWritePost", {
      group = group,
      pattern = "*.go",
      callback = function(ev)
        M.run(ev.buf)
      end,
      desc = "Run gostructs on save",
    })
  end
end

return M
