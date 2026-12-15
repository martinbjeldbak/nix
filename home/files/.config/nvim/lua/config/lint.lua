-- Linting (nvim-lint).
--
-- Runs on buffer enter, save and insert-leave. `typos` is appended to every
-- filetype; GitHub workflow YAML additionally gets `actionlint`.
local lint = require("lint")

lint.linters_by_ft = {
	dockerfile = { "hadolint" },
	make = { "checkmake" },
	markdown = { "markdownlint-cli2" },
	sh = { "shellcheck" },
	yaml = { "yamllint" },
	zsh = { "zsh" },
}

local function is_github_workflow()
	local name = vim.api.nvim_buf_get_name(0)
	return name:match("/%.github/workflows/.*%.ya?ml$") ~= nil
end

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
	group = vim.api.nvim_create_augroup("config.lint", { clear = true }),
	callback = function()
		if vim.bo.buftype ~= "" or vim.bo.readonly then
			return
		end

		local linters = vim.deepcopy(lint.linters_by_ft[vim.bo.filetype] or {})
		if is_github_workflow() then
			table.insert(linters, "actionlint")
		end
		table.insert(linters, "typos")

		local seen = {}
		local unique = vim.tbl_filter(function(name)
			if seen[name] then
				return false
			end
			seen[name] = true
			return true
		end, linters)

		lint.try_lint(unique)
	end,
})
