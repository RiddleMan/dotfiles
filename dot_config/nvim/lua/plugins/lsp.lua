local float_border = { border = "rounded" }

return {
  { "aznhe21/actions-preview.nvim", lazy = true },

  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
      },
    },
  },

  {
    "hrsh7th/nvim-cmp",
    event = "InsertEnter",
    dependencies = {
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
      "saadparwaiz1/cmp_luasnip",

      "L3MON4D3/LuaSnip",
      "rafamadriz/friendly-snippets",
      "onsails/lspkind.nvim",
      -- {
      --   "zbirenbaum/copilot.lua",
      --   cmd = "Copilot",
      --   opts = {},
      -- },
      --
      -- {
      --   "zbirenbaum/copilot-cmp",
      --   config = function()
      --     require("copilot_cmp").setup()
      --   end,
      -- },
    },

    config = function()
      local cmp = require("cmp")
      local luasnip = require("luasnip")
      require("luasnip.loaders.from_vscode").lazy_load()
      local cmp_format = require("lspkind").cmp_format({
        mode = "symbol",
        max_width = 50,
        symbol_map = { Copilot = "" },
        ellipsis_char = "...",
      })

      cmp.setup({
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },
        preselect = "item",
        completion = {
          completeopt = "menu,menuone,noinsert",
        },
        sources = {
          -- { name = "copilot", group_index = 2 },
          { name = "lazydev", group_index = 0 },
          { name = "path" },
          { name = "nvim_lsp" },
          { name = "buffer", keyword_length = 3 },
          { name = "luasnip", keyword_length = 2 },
        },
        window = {
          documentation = cmp.config.window.bordered(),
        },
        formatting = { format = cmp_format },
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<C-e>"] = cmp.mapping.abort(),

          ["<Tab>"] = cmp.mapping(function(fallback)
            local col = vim.fn.col(".") - 1
            if cmp.visible() then
              cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
              luasnip.expand_or_jump()
            elseif
              col == 0 or vim.fn.getline("."):sub(col, col):match("%s")
            then
              fallback()
            else
              cmp.complete()
            end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
              luasnip.jump(-1)
            else
              fallback()
            end
          end, { "i", "s" }),

          ["<C-u>"] = cmp.mapping.scroll_docs(-4),
          ["<C-d>"] = cmp.mapping.scroll_docs(4),
        }),
        sorting = {
          priority_weight = 2,
          comparators = {
            -- require("copilot_cmp.comparators").prioritize,

            -- Below is the default comparator list and order for nvim-cmp
            cmp.config.compare.offset,
            -- cmp.config.compare.scopes, --this is commented in nvim-cmp too
            cmp.config.compare.exact,
            cmp.config.compare.score,
            cmp.config.compare.recently_used,
            cmp.config.compare.locality,
            cmp.config.compare.kind,
            cmp.config.compare.sort_text,
            cmp.config.compare.length,
            cmp.config.compare.order,
          },
        },
      })
    end,
  },

  {
    "neovim/nvim-lspconfig",
    cmd = { "LspInfo", "LspInstall", "LspStart" },
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "mason-org/mason-lspconfig.nvim",
    },
    config = function()
      vim.lsp.config("*", {
        capabilities = require("cmp_nvim_lsp").default_capabilities(),
      })

      vim.lsp.config("ts_ls", {
        init_options = {
          preferences = {
            importModuleSpecifierPreference = "relative",
          },
        },
      })

      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspKeymaps", {}),
        callback = function(args)
          require("which-key").add({
            buffer = args.buf,
            {
              "K",
              function()
                vim.lsp.buf.hover(float_border)
              end,
              desc = "Hover documentation",
            },
            {
              "gd",
              vim.lsp.buf.definition,
              desc = "Go to definition",
            },
            {
              "gD",
              vim.lsp.buf.declaration,
              desc = "Go to declaration",
            },
            {
              "gi",
              vim.lsp.buf.implementation,
              desc = "Go to implementation",
            },
            {
              "go",
              vim.lsp.buf.type_definition,
              desc = "Go to type definition",
            },
            -- nowait: the built-in gr{n,a,r,i,t} maps would otherwise delay it
            {
              "gr",
              vim.lsp.buf.references,
              desc = "Go to references",
              nowait = true,
            },
            {
              "gs",
              function()
                vim.lsp.buf.signature_help(float_border)
              end,
              desc = "Show function signature",
            },
            { "gl", vim.diagnostic.open_float, desc = "Show diagnostic" },
            { "<F2>", vim.lsp.buf.rename, desc = "Rename symbol" },
            { "<leader>r", vim.lsp.buf.rename, desc = "Rename" },
            {
              "<F3>",
              function()
                vim.lsp.buf.format({ async = true })
              end,
              mode = { "n", "x" },
              desc = "Format",
            },
            {
              "<leader>K",
              vim.lsp.buf.signature_help,
              desc = "Symbol signature",
            },
            {
              "<F4>",
              function()
                require("actions-preview").code_actions()
              end,
              desc = "LSP Code actions",
            },
          })
        end,
      })

      require("mason-lspconfig").setup({
        -- https://github.com/neovim/nvim-lspconfig/blob/master/doc/configs.md
        ensure_installed = {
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
        },
      })

      vim.diagnostic.config({
        virtual_text = false,
        severity_sort = true,
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "✘",
            [vim.diagnostic.severity.WARN] = "▲",
            [vim.diagnostic.severity.HINT] = "⚑",
            [vim.diagnostic.severity.INFO] = "",
          },
        },
        float = {
          style = "minimal",
          border = "rounded",
          source = true,
          header = "",
          prefix = "",
        },
      })
    end,
  },
}
