return {
  {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    build = ":TSUpdate",
    init = function()
      vim.filetype.add({
        filename = { Tiltfile = "starlark" },
        pattern = { [".*%.Tiltfile"] = "starlark" },
      })

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("UserTreesitter", {}),
        callback = function(args)
          pcall(vim.treesitter.start, args.buf)
        end,
      })
    end,
    config = function()
      require("nvim-treesitter").install({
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
      })
    end,
  },
}
