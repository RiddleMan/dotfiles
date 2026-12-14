-- Tools that run_onchange_after_install-nvim-plugins installs. Plugin specs
-- don't install anything themselves, so this is the one list to edit.
local M = {}

-- nvim-lspconfig names: https://github.com/neovim/nvim-lspconfig/blob/master/doc/configs.md
M.lsp = {
  "html",
  "cssls",
  "ts_ls",
  "ansiblels",
  "bashls",
  "dockerls",
  "eslint",
  "graphql",
  "ltex_plus",
  "jsonls",
  "marksman",
  "lua_ls",
  "yamlls",
  "vimls",
}

-- Mason package names: formatters for none-ls, debug adapters for nvim-dap
M.mason = {
  "stylua",
  "prettier",
  "shfmt",
  "codelldb",
  "js-debug-adapter",
  "bash-debug-adapter",
}

M.parsers = {
  "bash",
  "cmake",
  "comment",
  "css",
  "diff",
  "dockerfile",
  "git_rebase",
  "gitattributes",
  "gitcommit",
  "gitignore",
  "graphql",
  "vimdoc",
  "html",
  "http",
  "ini",
  "javascript",
  "jq",
  "json",
  "json5",
  "lua",
  "make",
  "markdown",
  "markdown_inline",
  "regex",
  "rust",
  "sql",
  "starlark",
  "terraform",
  "toml",
  "typescript",
  "vim",
  "yaml",
}

local function fail(errors)
  io.stderr:write(table.concat(errors, "\n") .. "\n")
  vim.cmd.cquit(1)
end

local function check_plugins()
  local Plugin = require("lazy.core.plugin")
  local lock = require("lazy.manage.lock")
  local git = require("lazy.manage.git")
  local errors = {}
  for name, plugin in pairs(require("lazy.core.config").plugins) do
    local locked = lock.get(plugin)
    if not plugin._.installed then
      table.insert(errors, name .. ": not installed")
    elseif Plugin.has_errors(plugin) then
      for _, task in ipairs(plugin._.tasks) do
        for _, msg in ipairs(task:get_log(vim.log.levels.ERROR)) do
          table.insert(errors, ("%s (%s): %s"):format(name, task.name, msg.msg))
        end
      end
    elseif locked and (git.info(plugin.dir) or {}).commit ~= locked.commit then
      table.insert(
        errors,
        ("%s: not at locked commit %s"):format(name, locked.commit)
      )
    end
  end
  return errors
end

local function missing_mason_packages()
  require("lazy").load({ plugins = { "mason-lspconfig.nvim" } })
  local registry = require("mason-registry")
  local to_package =
    require("mason-lspconfig").get_mappings().lspconfig_to_package
  local packages, errors = vim.list_extend({}, M.mason), {}
  for _, server in ipairs(M.lsp) do
    if to_package[server] then
      table.insert(packages, to_package[server])
    else
      table.insert(errors, server .. ": no Mason package")
    end
  end
  return vim.tbl_filter(function(pkg)
    return not registry.is_installed(pkg)
  end, packages),
    errors
end

local function install_mason_packages(packages)
  local registry = require("mason-registry")
  local results = {}
  for _, name in ipairs(packages) do
    registry.get_package(name):install(
      {},
      vim.schedule_wrap(function(ok, result)
        results[name] = ok or tostring(result)
        io.stdout:write(
          ("mason: %s %s\n"):format(name, ok and "installed" or "failed")
        )
      end)
    )
  end
  vim.wait(30 * 60 * 1000, function()
    return vim.tbl_count(results) == #packages
  end, 200)
  local errors = {}
  for _, name in ipairs(packages) do
    if results[name] ~= true then
      table.insert(
        errors,
        ("%s: %s"):format(name, results[name] or "timed out")
      )
    end
  end
  return errors
end

local function missing_parsers()
  local installed = require("nvim-treesitter").get_installed("parsers")
  return vim.tbl_filter(function(lang)
    return not vim.list_contains(installed, lang)
  end, M.parsers)
end

local function install()
  local errors = check_plugins()
  if #errors > 0 then
    return fail(errors)
  end

  vim.cmd.MasonUpdate()
  local packages
  packages, errors = missing_mason_packages()
  if #errors == 0 and #packages > 0 then
    errors = install_mason_packages(packages)
  end
  if #errors > 0 then
    return fail(errors)
  end

  local parsers = missing_parsers()
  if #parsers > 0 then
    require("nvim-treesitter").install(parsers):wait(10 * 60 * 1000)
    parsers = missing_parsers()
    if #parsers > 0 then
      return fail({
        "parsers failed to install: " .. table.concat(parsers, ", "),
      })
    end
  end
end

-- Run after `Lazy! restore`. Exits nvim non-zero on any failure: a Lua error
-- in a `+lua` command alone doesn't change nvim's exit code.
function M.install()
  local ok, err = xpcall(install, debug.traceback)
  if not ok then
    fail({ err })
  end
end

return M
