-- Treesitter: parsers, highlighting, folds and indentation.
--
-- nvim-treesitter (main branch) installs parsers and queries into
-- `stdpath('data')/site`, and Neovim 0.12 turns them on per buffer. No
-- `ensure_installed` magic: the list below is the intent, and missing parsers
-- are installed once in the background on a fresh machine.
local ts = require("nvim-treesitter")

ts.setup({ install_dir = vim.fn.stdpath("data") .. "/site" })

local parsers = {
	"bash",
	"c",
	"diff",
	"dockerfile",
	"gitcommit",
	"gitignore",
	"go",
	"gomod",
	"gosum",
	"javascript",
	"json",
	"lua",
	"markdown",
	"markdown_inline",
	"nix",
	"python",
	"query",
	"regex",
	"rust",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vimdoc",
	"yaml",
}

-- Tree-sitter indent queries are reliable for these languages; everything
-- else keeps the filetype's own 'indentexpr'.
local indent_langs = {
	bash = true,
	c = true,
	go = true,
	javascript = true,
	json = true,
	lua = true,
	nix = true,
	python = true,
	rust = true,
	tsx = true,
	typescript = true,
}

-- Self-healing install: build whatever is missing once per session.
-- Set `vim.g.ts_auto_install = false` in init.lua to require `:TSInstall`.
vim.api.nvim_create_autocmd("UIEnter", {
	once = true,
	callback = function()
		if vim.g.ts_auto_install == false then
			return
		end
		local installed = ts.get_installed()
		local missing = vim.tbl_filter(function(lang)
			return not vim.tbl_contains(installed, lang)
		end, parsers)
		if #missing > 0 then
			ts.install(missing)
		end
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("config.treesitter", { clear = true }),
	callback = function(ev)
		local buf = ev.buf
		local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype) or vim.bo[buf].filetype
		if not pcall(vim.treesitter.language.add, lang) then
			return
		end

		pcall(vim.treesitter.start, buf, lang)

		-- 'foldexpr' is window-local: only touch the window actually showing
		-- this buffer (FileType also fires for hidden buffers).
		if vim.api.nvim_win_get_buf(0) == buf then
			vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
			vim.wo.foldmethod = "expr"
		end
		if indent_langs[lang] then
			vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
		end
	end,
})
