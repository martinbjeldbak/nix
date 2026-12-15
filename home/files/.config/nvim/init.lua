-- Neovim configuration for Martin
--
-- Neovim 0.12+, the native `vim.pack` plugin manager, and mini.nvim for all
-- editor UX. Third-party plugins are limited to a colorscheme, LSP configs,
-- treesitter, a formatter and a linter.
--
--   lua/config/options.lua    editor defaults
--   lua/config/plugins.lua    plugin set (`vim.pack.add`)
--   lua/config/mini.lua       mini.nvim modules, pickers, clue, notifications
--   lua/config/treesitter.lua parser setup, highlighting, folds, indents
--   lua/config/lsp.lua        language servers, diagnostics, LSP behaviour
--   lua/config/format.lua     conform.nvim
--   lua/config/lint.lua       nvim-lint
--   lua/config/yazi.lua       yazi file manager (yazi.nvim)
--   lua/config/keymaps.lua    global keymaps
--   lua/config/autocmds.lua   global autocommands
--
-- Plugins are cloned into ~/.local/share/nvim/site/pack/core/opt and pinned
-- by ~/.config/nvim/nvim-pack-lock.json, which `vim.pack` writes itself
-- (`:lua vim.pack.update()`). That lock file is deliberately *not* managed by
-- Nix: a /nix/store symlink is read-only, and vim.pack fails with EROFS when
-- it cannot persist it.

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

require("config.options")
require("config.plugins")
require("config.mini")

vim.cmd.colorscheme("catppuccin-frappe")

require("config.treesitter")
require("config.lsp")
require("config.format")
require("config.lint")
require("config.yazi")
require("config.keymaps")
require("config.autocmds")
