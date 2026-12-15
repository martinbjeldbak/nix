-- Editor defaults.
--
-- Deliberately explicit instead of a preset: every option below is one this
-- config relies on. `:help option-list` for the full set.
local opt = vim.opt

-- Appearance ---------------------------------------------------------------
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes" -- no layout shift when diagnostics appear
opt.cursorline = true
opt.termguicolors = true
opt.showmode = false -- mini.statusline shows the mode instead
opt.laststatus = 3 -- single statusline for the whole tabpage
opt.winborder = "rounded" -- floating windows
opt.pumheight = 12
opt.fillchars = { eob = " ", diff = "╱" }
opt.scrolloff = 4
opt.sidescrolloff = 8
opt.splitright = true
opt.splitbelow = true
opt.splitkeep = "screen" -- windows keep their text in place when another opens
opt.wrap = false
opt.smoothscroll = true -- smooth <C-d>/<C-u> and friends
opt.jumpoptions = "stack" -- jumping back/forth keeps the jumplist ordered
opt.shortmess:append("c") -- no "pattern not found" spam
opt.mouse = "a"

-- Indentation --------------------------------------------------------------
opt.expandtab = true
opt.tabstop = 2
opt.softtabstop = 2
opt.shiftwidth = 2
opt.shiftround = true
opt.autoindent = true
opt.breakindent = true

-- Search -------------------------------------------------------------------
opt.ignorecase = true
opt.smartcase = true
opt.incsearch = true
opt.hlsearch = true -- `<Esc>` clears it (see keymaps)

-- Editing ------------------------------------------------------------------
opt.clipboard = "unnamedplus" -- yank to the system clipboard
opt.undofile = true
opt.undolevels = 10000
opt.updatetime = 200
opt.timeoutlen = 400 -- matches the mini.clue delay
opt.confirm = true -- ask to save instead of failing on :q
opt.inccommand = "split" -- live preview of :s
opt.completeopt = { "menuone", "noselect", "fuzzy" } -- mini.completion honours 'fuzzy'
opt.diffopt:append({ "algorithm:histogram", "linematch:60", "vertical" })

-- Folds (treesitter provides 'foldexpr' per buffer) ------------------------
opt.foldenable = true
opt.foldlevel = 99
opt.foldlevelstart = 99

-- Sessions (mini.sessions/git) ---------------------------------------------
opt.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,terminal,winsize"
