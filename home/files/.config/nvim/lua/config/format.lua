-- Formatting (conform.nvim).
--
-- The binaries themselves live in the Nix profile; conform only orchestrates
-- them. `vim.b.disable_autoformat = true` (or `<leader>uf`) turns the save
-- hook off for one buffer.
require("conform").setup({
	formatters_by_ft = {
		astro = { "prettier" },
		bash = { "shfmt" },
		css = { "prettier" },
		go = { "goimports", "gofmt" },
		html = { "prettier" },
		javascript = { "prettierd", "prettier", stop_after_first = true },
		json = { "prettierd", "prettier", stop_after_first = true },
		jsonc = { "prettierd", "prettier", stop_after_first = true },
		lua = { "stylua" },
		markdown = { "prettierd", "prettier", stop_after_first = true },
		nix = { "nixfmt" },
		proto = { "buf" },
		python = { "ruff_fix", "ruff_format", "ruff_organize_imports" },
		rust = { "rustfmt" },
		sh = { "shfmt" },
		toml = { "taplo" },
		typescript = { "prettierd", "prettier", stop_after_first = true },
		typescriptreact = { "prettierd", "prettier", stop_after_first = true },
		yaml = { "prettierd", "prettier", stop_after_first = true },
		zsh = { "shfmt" },
		["_"] = { "trim_whitespace" }, -- fallback: strip trailing whitespace
	},

	-- LSP formatting is deliberately not a fallback: it fights with these
	-- formatters and produces surprise diffs.
	default_format_opts = { lsp_format = "never" },

	format_on_save = function(bufnr)
		if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
			return
		end
		if vim.bo[bufnr].buftype ~= "" then
			return
		end
		return { timeout_ms = 2000 }
	end,

	notify_on_error = true,
})

-- Toggle autoformat for the session / current buffer.
vim.api.nvim_create_user_command("FormatToggle", function()
	vim.g.disable_autoformat = not vim.g.disable_autoformat
	vim.notify("Autoformat " .. (vim.g.disable_autoformat and "disabled" or "enabled"))
end, { desc = "Toggle format on save" })

vim.api.nvim_create_user_command("FormatToggleBuffer", function()
	vim.b.disable_autoformat = not vim.b.disable_autoformat
	vim.notify("Autoformat " .. (vim.b.disable_autoformat and "disabled" or "enabled") .. " for this buffer")
end, { desc = "Toggle format on save for this buffer" })
