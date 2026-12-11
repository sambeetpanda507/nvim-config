vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

if vim.fn.has("win32") == 1 then
  vim.env.PATH = [[C:/Users/starw/AppData/Local/nvim-tools;C:/nvm4w/nodejs;C:/Program Files/LLVM/bin;]] .. vim.env.PATH
  vim.env.CC = [[C:/Program Files/LLVM/bin/clang.exe]]
end

require("config.options")
require("config.keymaps")
require("config.lazy")
require("config.mermaid").setup()
