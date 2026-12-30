-- Milkyway for Neovim: takes its colours from the shell and follows it while running.
-- The shell writes them (scripts/app_themes.py); without the shell the night colours below apply.
local M = {}
local dir = vim.fn.expand("~/.local/state/milkyway-shell")
local file = "palette.json"

-- stylua: ignore
local night = {
  light = false, bg = "#0A0D15", panel = "#10141F", raised = "#1A2131", line = "#2A3448",
  fg = "#E0E6ED", soft = "#B4BFCC", muted = "#8793A3", faint = "#4C586A",
  red = "#FF6B7A", orange = "#FFB27A", yellow = "#FFD166", green = "#7BE0A0", cyan = "#6FD6E0", blue = "#7FC8FF", purple = "#C9A0FF",
  accent = "#7FC8FF", accent2 = "#A9B8FF", ink = "#0A0D15", selection = "#2F4960",
  red_bg = "#361E27", yellow_bg = "#363024", green_bg = "#1E332E", blue_bg = "#1F2F3F", accent_bg = "#1F2F3F", accent2_bg = "#272C3F",
}

function M.palette()
  local f = io.open(dir .. "/" .. file)
  if not f then return night end
  local text = f:read("*a")
  f:close()
  local ok, p = pcall(vim.json.decode, text)
  return ok and type(p) == "table" and vim.tbl_extend("force", night, p) or night
end

-- stylua: ignore
local function groups(p)
  local g = {
    -- Editor
    Normal = { fg = p.fg, bg = p.bg }, NormalNC = "Normal",
    NormalFloat = { fg = p.fg, bg = p.panel }, FloatBorder = { fg = p.accent, bg = p.panel }, FloatTitle = { fg = p.accent, bg = p.panel, bold = true }, FloatFooter = { fg = p.muted, bg = p.panel },
    Cursor = { fg = p.bg, bg = p.accent }, lCursor = "Cursor", CursorIM = "Cursor", TermCursor = "Cursor",
    CursorLine = { bg = p.panel }, CursorColumn = "CursorLine", ColorColumn = "CursorLine",
    LineNr = { fg = p.faint }, CursorLineNr = { fg = p.accent, bold = true }, SignColumn = { fg = p.faint }, FoldColumn = { fg = p.faint }, Folded = { fg = p.accent, bg = p.raised },
    WinSeparator = { fg = p.line }, EndOfBuffer = { fg = p.bg }, NonText = { fg = p.faint }, Whitespace = { fg = p.line }, SpecialKey = { fg = p.faint }, Conceal = { fg = p.muted },
    Visual = { bg = p.selection }, VisualNOS = "Visual", MatchParen = { fg = p.accent, bg = p.accent_bg, bold = true },
    Search = { fg = p.fg, bg = p.selection }, IncSearch = { fg = p.bg, bg = p.yellow }, CurSearch = "IncSearch", Substitute = { fg = p.bg, bg = p.red },
    Pmenu = { fg = p.fg, bg = p.panel }, PmenuSel = { bg = p.selection, bold = true }, PmenuMatch = { fg = p.accent, bold = true }, PmenuMatchSel = { fg = p.accent, bold = true },
    PmenuSbar = { bg = p.panel }, PmenuThumb = { bg = p.line }, PmenuKind = { fg = p.muted, bg = p.panel }, PmenuExtra = { fg = p.muted, bg = p.panel }, WildMenu = "PmenuSel",
    StatusLine = { fg = p.soft, bg = p.panel }, StatusLineNC = { fg = p.muted, bg = p.panel }, WinBar = { fg = p.soft }, WinBarNC = { fg = p.muted },
    TabLine = { fg = p.muted, bg = p.panel }, TabLineFill = { bg = p.panel }, TabLineSel = { fg = p.ink, bg = p.accent, bold = true },
    ModeMsg = { fg = p.soft, bold = true }, MsgArea = { fg = p.soft }, MoreMsg = { fg = p.accent }, Question = { fg = p.accent }, ErrorMsg = { fg = p.red }, WarningMsg = { fg = p.yellow },
    Title = { fg = p.accent, bold = true }, Directory = { fg = p.accent }, QuickFixLine = { bg = p.selection, bold = true }, qfFileName = { fg = p.accent }, qfLineNr = { fg = p.muted },
    SpellBad = { sp = p.red, undercurl = true }, SpellCap = { sp = p.yellow, undercurl = true }, SpellLocal = { sp = p.blue, undercurl = true }, SpellRare = { sp = p.purple, undercurl = true },
    DiffAdd = { bg = p.green_bg }, DiffChange = { bg = p.blue_bg }, DiffDelete = { bg = p.red_bg }, DiffText = { bg = p.selection },
    Added = { fg = p.green }, Changed = { fg = p.blue }, Removed = { fg = p.red }, diffAdded = "Added", diffChanged = "Changed", diffRemoved = "Removed", diffFile = "Directory", diffLine = "Comment",

    -- Code
    Comment = { fg = p.muted, italic = true }, Constant = { fg = p.orange }, String = { fg = p.green }, Character = { fg = p.green }, Number = { fg = p.orange }, Boolean = { fg = p.orange },
    Identifier = { fg = p.fg }, Function = { fg = p.blue }, Statement = { fg = p.accent }, Keyword = { fg = p.accent }, Operator = { fg = p.soft }, PreProc = { fg = p.accent2 },
    Type = { fg = p.yellow }, Special = { fg = p.cyan }, Delimiter = { fg = p.soft }, Debug = { fg = p.orange }, Underlined = { underline = true }, Bold = { bold = true }, Italic = { italic = true },
    Error = { fg = p.red }, Todo = { fg = p.bg, bg = p.yellow, bold = true },
    ["@variable"] = { fg = p.fg }, ["@variable.builtin"] = { fg = p.purple }, ["@variable.parameter"] = { fg = p.fg, italic = true }, ["@variable.member"] = { fg = p.cyan }, ["@property"] = { fg = p.cyan },
    ["@constant"] = "Constant", ["@constant.builtin"] = "Constant", ["@module"] = { fg = p.soft }, ["@label"] = { fg = p.accent },
    ["@function"] = "Function", ["@function.builtin"] = "Function", ["@constructor"] = { fg = p.yellow }, ["@constructor.lua"] = { fg = p.soft },
    ["@keyword"] = "Keyword", ["@keyword.operator"] = "Keyword", ["@operator"] = "Operator", ["@type"] = "Type", ["@type.builtin"] = "Type", ["@attribute"] = "PreProc",
    ["@string"] = "String", ["@string.escape"] = { fg = p.cyan }, ["@string.regexp"] = { fg = p.cyan }, ["@string.special.url"] = { fg = p.cyan, underline = true },
    ["@punctuation"] = { fg = p.soft }, ["@punctuation.special"] = { fg = p.cyan }, ["@tag"] = { fg = p.accent }, ["@tag.builtin"] = { fg = p.accent }, ["@tag.attribute"] = { fg = p.cyan }, ["@tag.delimiter"] = { fg = p.muted },
    ["@comment"] = "Comment", ["@comment.error"] = { fg = p.red }, ["@comment.warning"] = { fg = p.yellow }, ["@comment.note"] = { fg = p.blue }, ["@comment.todo"] = { fg = p.accent },
    ["@markup.heading"] = "Title", ["@markup.link"] = { fg = p.cyan }, ["@markup.link.url"] = { fg = p.cyan, underline = true }, ["@markup.raw"] = { fg = p.green }, ["@markup.quote"] = { fg = p.muted, italic = true },
    ["@markup.list"] = { fg = p.accent }, ["@markup.strong"] = { bold = true }, ["@markup.italic"] = { italic = true }, ["@markup.strikethrough"] = { strikethrough = true },
    ["@lsp.type.variable"] = {}, ["@lsp.type.parameter"] = "@variable.parameter", ["@lsp.type.property"] = "@property", ["@lsp.type.namespace"] = "@module", ["@lsp.type.enumMember"] = "Constant",
    ["@lsp.typemod.variable.defaultLibrary"] = "@variable.builtin", ["@lsp.typemod.function.defaultLibrary"] = "Function",

    -- Language servers
    LspReferenceText = { bg = p.raised }, LspReferenceRead = "LspReferenceText", LspReferenceWrite = "LspReferenceText", LspSignatureActiveParameter = { bg = p.selection, bold = true },
    LspInlayHint = { fg = p.muted, bg = p.panel }, LspCodeLens = { fg = p.muted }, DiagnosticUnnecessary = { fg = p.muted }, DiagnosticDeprecated = { strikethrough = true },

    -- Plugins
    GitSignsAdd = "Added", GitSignsChange = "Changed", GitSignsDelete = "Removed", GitSignsCurrentLineBlame = { fg = p.muted },
    FlashLabel = { fg = p.ink, bg = p.accent, bold = true }, FlashBackdrop = { fg = p.muted }, FlashMatch = "Search", FlashCurrent = "IncSearch",
    WhichKey = { fg = p.accent, bold = true }, WhichKeyGroup = { fg = p.blue }, WhichKeyDesc = { fg = p.fg }, WhichKeySeparator = { fg = p.faint }, WhichKeyNormal = { bg = p.panel }, WhichKeyValue = { fg = p.muted },
    BlinkCmpMenu = "Pmenu", BlinkCmpMenuBorder = "FloatBorder", BlinkCmpDoc = "NormalFloat", BlinkCmpDocBorder = "FloatBorder", BlinkCmpSignatureHelpBorder = "FloatBorder",
    BlinkCmpGhostText = { fg = p.faint }, BlinkCmpLabelMatch = "PmenuMatch", BlinkCmpLabelDeprecated = { fg = p.muted, strikethrough = true }, BlinkCmpKind = { fg = p.accent2 },
    SnacksDashboardHeader = { fg = p.accent, bold = true }, SnacksDashboardIcon = { fg = p.accent }, SnacksDashboardDesc = { fg = p.fg }, SnacksDashboardKey = { fg = p.accent2, bold = true },
    SnacksDashboardFooter = { fg = p.muted }, SnacksDashboardSpecial = { fg = p.accent }, SnacksDashboardDir = { fg = p.muted },
    SnacksIndent = { fg = p.raised, nocombine = true }, SnacksIndentScope = { fg = p.accent, nocombine = true },
    SnacksPickerDir = { fg = p.muted }, SnacksPickerMatch = { fg = p.accent, bold = true }, SnacksPickerPrompt = { fg = p.accent }, SnacksPickerSelected = { fg = p.accent }, SnacksPickerTree = { fg = p.line },
    SnacksPickerListCursorLine = { bg = p.selection }, SnacksPickerPathHidden = { fg = p.muted }, SnacksPickerPathIgnored = { fg = p.faint }, SnacksPickerGitStatusUntracked = { fg = p.muted },
    SnacksInputBorder = "FloatBorder", SnacksInputTitle = "FloatTitle", SnacksInputIcon = { fg = p.accent },
    NoiceCmdlinePopupBorder = { fg = p.accent }, NoiceCmdlinePopupTitle = { fg = p.accent }, NoiceCmdlineIcon = { fg = p.accent }, NoiceCmdlineIconSearch = { fg = p.yellow }, NoiceCmdlinePopupBorderSearch = { fg = p.yellow },
    TroubleNormal = "Normal", TroubleNormalNC = "Normal", TroubleCount = { fg = p.accent, bg = p.raised },
    LazyButton = { fg = p.soft, bg = p.raised }, LazyButtonActive = { fg = p.ink, bg = p.accent, bold = true }, LazyH1 = "LazyButtonActive", LazySpecial = { fg = p.accent },
    MasonHeader = "LazyButtonActive", MasonHighlight = { fg = p.accent }, MasonHighlightBlockBold = "LazyButtonActive", MasonMutedBlock = "LazyButton",
    RenderMarkdownCode = { bg = p.panel }, RenderMarkdownCodeInline = { fg = p.green, bg = p.panel }, RenderMarkdownBullet = { fg = p.accent }, RenderMarkdownTableHead = { fg = p.accent }, RenderMarkdownTableRow = { fg = p.muted },
    GrugFarResultsMatch = "IncSearch",
  }
  for name, c in pairs({ Error = "red", Warn = "yellow", Info = "blue", Hint = "cyan", Ok = "green" }) do
    g["Diagnostic" .. name] = { fg = p[c] }
    g["DiagnosticUnderline" .. name] = { sp = p[c], undercurl = true }
    g["DiagnosticVirtualText" .. name] = { fg = p[c], bg = p[c .. "_bg"] or p.panel }
  end
  for name, c in pairs({ Error = "red", Warn = "yellow", Info = "accent", Debug = "muted", Trace = "purple" }) do
    g["SnacksNotifier" .. name] = "NormalFloat"
    g["SnacksNotifierBorder" .. name] = { fg = p[c], bg = p.panel }
    g["SnacksNotifierIcon" .. name] = { fg = p[c] }
    g["SnacksNotifierTitle" .. name] = { fg = p[c], bold = true }
  end
  for i, c in ipairs({ "accent", "blue", "cyan", "green", "yellow", "purple" }) do
    g["@markup.heading." .. i .. ".markdown"] = { fg = p[c], bold = true }
    g["RenderMarkdownH" .. i] = { fg = p[c], bold = true }
    g["RenderMarkdownH" .. i .. "Bg"] = { bg = p[c .. "_bg"] or p.panel }
  end
  for name, c in pairs({ Azure = "accent", Blue = "blue", Cyan = "cyan", Green = "green", Grey = "muted", Orange = "orange", Purple = "purple", Red = "red", Yellow = "yellow" }) do
    g["MiniIcons" .. name] = { fg = p[c] }
  end
  return g
end

-- The tab line works out its own shades, which turn grey by day; these are ours
function M.bufferline(highlights)
  local p = M.palette()
  for name, hl in pairs(highlights) do
    local current, separator = name:find("_selected$"), name:find("separator")
    hl.bg = current and p.bg or p.panel
    if separator then hl.fg = p.panel end
  end
  for name, fg in pairs({ buffer_selected = p.fg, background = p.muted, buffer_visible = p.soft, indicator_selected = p.accent, modified_selected = p.accent }) do
    if highlights[name] then highlights[name].fg = fg end
  end
  return highlights
end

-- The terminal's own background shows at the edge of the window, so it is borrowed while Neovim is open
local function edge(on)
  if #vim.api.nvim_list_uis() == 0 then return end
  vim.api.nvim_ui_send(on and "\27]11;" .. M.palette().bg .. "\27\\" or "\27]111\27\\")
end

function M.load()
  local p = M.palette()
  vim.g.colors_name = nil      -- otherwise changing 'background' would load the theme once more
  vim.o.termguicolors = true
  vim.o.background = p.light and "light" or "dark"
  vim.cmd("highlight clear")
  vim.g.colors_name = "milkyway"
  for name, spec in pairs(groups(p)) do
    vim.api.nvim_set_hl(0, name, type(spec) == "string" and { link = spec } or spec)
  end
  -- stylua: ignore
  local term = { p.light and p.fg or p.raised, p.red, p.green, p.yellow, p.blue, p.purple, p.cyan, p.light and p.raised or p.soft }
  for i, c in ipairs(term) do
    vim.g["terminal_color_" .. (i - 1)] = c
    vim.g["terminal_color_" .. (i + 7)] = c
  end
  vim.g.terminal_color_8, vim.g.terminal_color_15 = p.muted, p.light and p.bg or p.fg
  if not vim.o.guicursor:find("Cursor/lCursor", 1, true) then vim.opt.guicursor:append("a:Cursor/lCursor") end
  M.watch()
  local group = vim.api.nvim_create_augroup("milkyway", {})
  vim.api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend" }, { group = group, callback = function() edge(false) end })
  vim.api.nvim_create_autocmd("ColorSchemePre", { group = group, callback = function(e) if e.match ~= "milkyway" then edge(false) end end })
  vim.api.nvim_create_autocmd({ "VimResume", "UIEnter" }, { group = group, callback = function() if vim.g.colors_name == "milkyway" then edge(true) end end })
  edge(true)
end

-- Waits for the system to report a new palette; costs nothing in between
function M.watch()
  if M.watcher or vim.fn.isdirectory(dir) == 0 then return end
  M.watcher = vim.uv.new_fs_event()
  local soon = vim.uv.new_timer()
  M.watcher:start(dir, {}, function(_, name)
    if name ~= file then return end
    soon:start(60, 0, vim.schedule_wrap(function()
      if vim.g.colors_name == "milkyway" then vim.cmd.colorscheme("milkyway") end
    end))
  end)
end

return M
