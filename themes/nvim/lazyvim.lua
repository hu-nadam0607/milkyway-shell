-- LazyVim: the theme of the Milkyway shell (goes to ~/.config/nvim/lua/plugins/milkyway.lua)
local dir = vim.fn.expand("~/.config/quickshell/milkyway-shell/themes/nvim")
if vim.fn.isdirectory(dir) == 0 then return {} end
return {
  { dir = dir, name = "milkyway", lazy = true },
  {
    "akinsho/bufferline.nvim",
    opts = { highlights = function(defaults) return require("milkyway").bufferline(defaults.highlights) end },
  },
  { "LazyVim/LazyVim", opts = { colorscheme = "milkyway" } },
}
