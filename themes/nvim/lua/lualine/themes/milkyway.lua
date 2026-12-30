local p = require("milkyway").palette()
local function mode(c, ink) return { a = { fg = ink or p.bg, bg = c, gui = "bold" }, b = { fg = c, bg = p.raised }, c = { fg = p.soft, bg = p.panel } } end
return {
  normal = mode(p.accent, p.ink),
  insert = mode(p.green),
  visual = mode(p.purple),
  replace = mode(p.red),
  command = mode(p.yellow),
  terminal = mode(p.cyan),
  inactive = { a = { fg = p.muted, bg = p.panel }, b = { fg = p.muted, bg = p.panel }, c = { fg = p.muted, bg = p.panel } },
}
