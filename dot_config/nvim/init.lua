require("keymaps")
require("options")
require("chezmoi")
require("lazy").setup("plugins", {
  -- Otherwise headless installs print failed builds but don't record them
  headless = { process = false },
  -- Also caps builds; avante's cargo build exceeds the 2 min default on CI
  git = { timeout = 600 },
})
