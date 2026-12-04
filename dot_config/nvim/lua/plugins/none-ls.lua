return {
  {
    "nvimtools/none-ls.nvim",
    event = { "BufReadPre", "BufNewFile" },
    cmd = { "NullLsInfo", "NullLsLog" },
    config = function()
      local augroup = vim.api.nvim_create_augroup("LspFormatting", {})

      require("null-ls").setup({
        on_attach = function(client, bufnr)
          if client:supports_method("textDocument/formatting") then
            vim.api.nvim_clear_autocmds({ group = augroup, buffer = bufnr })
            vim.api.nvim_create_autocmd("BufWritePre", {
              group = augroup,
              buffer = bufnr,
              callback = function()
                vim.lsp.buf.format({
                  bufnr = bufnr,
                  filter = function(c)
                    return c.name == "null-ls"
                  end,
                })
              end,
            })
          end
        end,
      })
    end,
    dependencies = {
      {
        "jay-babu/mason-null-ls.nvim",
        opts = {
          ensure_installed = {
            "stylua",
            "prettier",
            "shfmt",
          },
          automatic_installation = false,
          handlers = {},
        },
      },
    },
  },
}
