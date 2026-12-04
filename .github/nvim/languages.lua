-- Run with `nvim --headless "+luafile <this>"` after the install script.
local tooling = require("tooling")
local fixtures = vim.fs.joinpath(
  vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)),
  "fixtures"
)

local lsp_fixtures = {
  html = "index.html",
  cssls = "style.css",
  ts_ls = "index.ts",
  bashls = "script.sh",
  dockerls = "Dockerfile",
  graphql = "schema.graphql",
  ltex_plus = "README.md",
  jsonls = "data.json",
  marksman = "README.md",
  lua_ls = "sample.lua",
  yamlls = "data.yaml",
  vimls = "sample.vim",
}
-- eslint needs a project with config and node_modules; ansiblels the yaml.ansible filetype
local lsp_skipped = { eslint = true, ansiblels = true }

local errors = {}

for _, lang in ipairs(tooling.parsers) do
  local ok, loaded, err = pcall(vim.treesitter.language.add, lang)
  if not (ok and loaded) then
    table.insert(errors, ("parser %s: %s"):format(lang, err or loaded))
  end
end

local pending = {}
for _, server in ipairs(tooling.lsp) do
  local file = lsp_fixtures[server]
  if file then
    vim.cmd.edit(vim.fs.joinpath(fixtures, file))
    pending[server] = vim.api.nvim_get_current_buf()
  elseif not lsp_skipped[server] then
    table.insert(errors, ("lsp %s: no fixture in languages.lua"):format(server))
  end
end

local function attached(server)
  return #vim.lsp.get_clients({ bufnr = pending[server], name = server }) > 0
end

vim.wait(120000, function()
  for server in pairs(pending) do
    if not attached(server) then
      return false
    end
  end
  return true
end, 500)

for server in pairs(pending) do
  if not attached(server) then
    table.insert(errors, ("lsp %s: did not attach"):format(server))
  end
end

if #errors > 0 then
  io.stderr:write(table.concat(errors, "\n") .. "\n")
  vim.cmd.cquit(1)
end
vim.cmd("qall!")
