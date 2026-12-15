-- mini.nvim: the editor UX.
--
-- One dependency provides pickers (`mini.pick`), a file manager
-- (`mini.files`), completion (`mini.completion`), snippets, git and diff
-- integration, notifications, statusline/tabline and the key-hint window.
local MiniClue = require("mini.clue")

-- Icons first: colorschemes and the other modules pick them up --------------
require("mini.icons").setup({ style = "glyph" })

-- Editing ------------------------------------------------------------------
require("mini.ai").setup({ n_lines = 500 })
require("mini.surround").setup({
	mappings = { add = "sa", delete = "sd", find = "sf", find_left = "sF", highlight = "sh", replace = "sr", update_n_lines = "sn" },
})
require("mini.comment").setup()
require("mini.pairs").setup()
require("mini.align").setup({})
require("mini.splitjoin").setup({})
require("mini.move").setup({})
require("mini.operators").setup({})
require("mini.bracketed").setup({})
require("mini.indentscope").setup({ symbol = "│", options = { try_as_border = true } })
require("mini.cursorword").setup({})
require("mini.trailspace").setup({})
require("mini.misc").setup({})
require("mini.hipatterns").setup({
	highlighters = {
		hex_color = require("mini.hipatterns").gen_highlighter.hex_color(),
	},
})

-- Windows, buffers, tabs ---------------------------------------------------
require("mini.bufremove").setup({})
require("mini.tabline").setup({})
require("mini.statusline").setup({ use_icons = true, set_vim_settings = true })

-- Pickers (replaces fzf-lua / telescope) -----------------------------------
-- `mini.extra` also registers extra pickers in mini.pick's registry.
require("mini.extra").setup({})
require("mini.pick").setup({
	window = { config = { border = "rounded" } },
	options = { use_cache = true },
})

-- mini.files clears the (usually absent) `FileExplorer` augroup so netrw stays
-- out of the way. Neovim 0.12 errors on a missing augroup, so create it first.
pcall(vim.api.nvim_create_augroup, "FileExplorer", { clear = true })
require("mini.files").setup({
	windows = { preview = true },
	mappings = { go_in = "<CR>", go_in_plus = "l", go_out = "-", go_out_plus = "h" },
})

-- Sessions and start screen -------------------------------------------------
require("mini.sessions").setup({ autowrite = true })
require("mini.visits").setup({})
require("mini.starter").setup({
	header = "  mini.nvim + vim.pack  ",
	footer = "",
	items = {
		{ name = "Sessions", action = "lua MiniSessions.select()", section = "Sessions" },
		{ name = "Recent files", action = "lua MiniExtra.pickers.oldfiles()", section = "Open" },
		{ name = "Files", action = "lua MiniPick.builtin.files()", section = "Open" },
		{ name = "Grep", action = "lua MiniPick.builtin.grep_live()", section = "Open" },
		{ name = "New file", action = "enew", section = "Open" },
		{ name = "Quit", action = "qa", section = "Open" },
	},
})

-- Git ----------------------------------------------------------------------
require("mini.git").setup({})
require("mini.diff").setup({
	view = { style = "number", signs = { add = "┃", change = "┃", delete = "┃" }, priority = 200 },
})

-- Completion, snippets, cmdline --------------------------------------------
require("mini.completion").setup({
	window = {
		info = { height = 20, width = 60, border = "rounded" },
		signature = { height = 20, width = 60, border = "rounded" },
	},
})
require("mini.snippets").setup({
	snippets = { require("mini.snippets").gen_loader.from_lang() },
})
require("mini.cmdline").setup({})

-- Key hints (replaces which-key) -------------------------------------------
MiniClue.setup({
	triggers = {
		{ mode = "n", keys = "<Leader>" },
		{ mode = "x", keys = "<Leader>" },
		{ mode = "n", keys = "g" },
		{ mode = "x", keys = "g" },
		{ mode = "n", keys = "z" },
		{ mode = "n", keys = "]" },
		{ mode = "n", keys = "[" },
		{ mode = "n", keys = "<C-w>" },
		{ mode = "i", keys = "<C-x>" },
	},
	clues = {
		{ mode = "n", keys = "<Leader>b", desc = "+buffer" },
		{ mode = "n", keys = "<Leader>c", desc = "+code" },
		{ mode = "n", keys = "<Leader>f", desc = "+find" },
		{ mode = "n", keys = "<Leader>g", desc = "+git" },
		{ mode = "n", keys = "<Leader>q", desc = "+session" },
		{ mode = "n", keys = "<Leader>s", desc = "+search" },
		{ mode = "n", keys = "<Leader>u", desc = "+ui" },
		MiniClue.gen_clues.builtin_completion(),
		MiniClue.gen_clues.g(),
		MiniClue.gen_clues.marks(),
		MiniClue.gen_clues.registers(),
		MiniClue.gen_clues.square_brackets(),
		MiniClue.gen_clues.windows(),
		MiniClue.gen_clues.z(),
	},
	window = { delay = 300, config = { border = "rounded" } },
})

-- Route all notifications through mini.notify ------------------------------
vim.notify = require("mini.notify").make_notify()
