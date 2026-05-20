if vim.g.loaded_speak then
  return
end
vim.g.loaded_speak = true

require("speak").setup()
