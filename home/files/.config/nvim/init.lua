-- Neovim configuration for Martin
--
-- Neovim 0.12+, the native `vim.pack` plugin manager, and mini.nvim for all
-- editor UX. Third-party plugins are limited to a colorscheme, LSP configs,
-- treesitter, a formatter and a linter.
--
--   lua/config/options.lua    editor defaults
--   lua/config/plugins.lua    plugin set (`vim.pack.add`)
--   lua/config/theme.lua      Noctalia palette + 'background' synchronisation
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

-- Theme: Catppuccin, with the flavour chosen from Noctalia's resolved mode
-- (mocha at night, latte during the day). Noctalia's "neovim" community
-- template renders ~/.config/nvim/lua/matugen.lua on every palette change and
-- then `pkill -SIGUSR1 nvim`; lua/config/theme.lua reads that file's background
-- to pick the flavour and re-applies it on the signal.
--
-- The literal `pcall(require, 'matugen')` inside this comment is a contract
-- with Noctalia's template hook: it greps init.lua for exactly that string and
-- skips appending its own lazy.nvim bootstrap when found. That append is what
-- used to abort the hook (this file is a read-only /nix/store symlink) before
-- it could signal us. The module itself is deliberately NOT loaded — it would
-- apply its base16 palette and fight Catppuccin.
require("config.theme").setup()

require("config.treesitter")
require("config.lsp")
require("config.format")
require("config.lint")
require("config.yazi")
require("config.keymaps")
require("config.autocmds")
