-- Plugin set.
--
-- `vim.pack` is native (Neovim 0.12+): no bootstrap code, no lock plugin, no
-- build step. Version constraints are git refs or ranges; everything else
-- tracks the default branch and is pinned in nvim-pack-lock.json.
--
--   :lua vim.pack.update()      update all plugins and the lock file
--   :lua vim.pack.update({ "conform.nvim" })
--   :lua vim.pack.del({ "plugin" })
vim.pack.add({
	-- Colorscheme (mirrors the Catppuccin Frappé tmux status bar)
	{ src = "https://github.com/catppuccin/nvim", name = "catppuccin" },

	-- Everything else that is not mini.nvim
	"https://github.com/nvim-mini/mini.nvim",

	-- Server definitions only: the `lsp/*.lua` files (cmd, filetypes,
	-- root_markers) that `vim.lsp.config()`/`vim.lsp.enable()` read from
	-- 'runtimepath'. Neovim bundles none. The deprecated
	-- `require('lspconfig').x.setup{}` framework is never used here.
	"https://github.com/neovim/nvim-lspconfig",

	"https://github.com/nvim-treesitter/nvim-treesitter", -- parsers + queries
	"https://github.com/nvim-lua/plenary.nvim", -- nvim-treesitter dependency
	"https://github.com/stevearc/conform.nvim", -- formatting
	"https://github.com/mfussenegger/nvim-lint", -- linting
	"https://github.com/mikavilpas/yazi.nvim", -- yazi file manager (deps: plenary)
})
