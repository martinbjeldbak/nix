-- yazi.nvim: the yazi terminal file manager in a floating window.
--
-- yazi itself comes from the system profile (modules/desktop.nix), not from
-- this repo. The plugin keeps renames/moves/deletes in sync with open buffers
-- and running LSP servers, and opens whatever you pick in yazi (Enter) using
-- the keymaps below (defaults: <C-v> vertical, <C-x> horizontal, <C-t> tab,
-- <C-q> quickfix, <f1> help).
--
-- It replaces mini.files: one file manager, which you already use outside of
-- Neovim as well.
require("yazi").setup({
	-- `nvim .` keeps netrw; use <leader>e / <leader>E instead.
	open_for_directories = false,

	-- Turn the visible splits into yazi tabs, like the plugin's demo.
	open_multiple_tabs = true,

	-- Closing yazi must not silently change Neovim's working directory.
	change_neovim_cwd_on_close = false,

	yazi_floating_window_border = "rounded",

	integrations = {
		-- <C-s> in yazi: search the directory yazi is in, with mini.pick
		-- instead of telescope/fzf-lua.
		grep_in_directory = function(directory)
			require("mini.pick").builtin.grep_live(nil, {
				source = {
					cwd = directory,
					name = "Grep " .. vim.fn.fnamemodify(directory, ":t"),
				},
			})
		end,
	},
})
