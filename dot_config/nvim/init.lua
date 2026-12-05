require("keymaps")
require("options")
require("chezmoi")
require("lazy").setup("plugins", {
  -- Otherwise headless installs print failed builds but don't record them
  headless = { process = false },
  -- Also caps builds; avante's cargo build takes over 10 min on CI runners
  git = { timeout = 1800 },
})
