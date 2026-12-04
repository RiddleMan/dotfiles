require("keymaps")
require("options")
require("chezmoi")
require("lazy").setup("plugins", {
  -- Otherwise headless installs print failed builds but don't record them
  headless = { process = false },
})
