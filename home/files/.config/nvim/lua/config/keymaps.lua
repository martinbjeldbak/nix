-- Global keymaps.
--
-- Prefix groups are declared in lua/config/mini.lua so mini.clue can show
-- them; every mapping here carries a `desc` for the same reason.
local map = vim.keymap.set

local function pick(builtin, local_opts)
	return function()
		require("mini.pick").builtin[builtin](local_opts)
	end
end

local function extra(picker, local_opts)
	return function()
		require("mini.extra").pickers[picker](local_opts)
	end
end

-- Windows and basics --------------------------------------------------------
map("n", "<C-h>", "<C-w>h", { desc = "Window left" })
map("n", "<C-j>", "<C-w>j", { desc = "Window down" })
map("n", "<C-k>", "<C-w>k", { desc = "Window up" })
map("n", "<C-l>", "<C-w>l", { desc = "Window right" })
map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })
map("n", "Y", "y$", { desc = "Yank to end of line" })
map({ "n", "x" }, "<leader>w", "<cmd>write<cr>", { desc = "Save buffer" })
map("n", "<leader>qq", "<cmd>quitall<cr>", { desc = "Quit all" })

-- Buffers -------------------------------------------------------------------
map("n", "<leader>bd", function()
	require("mini.bufremove").delete(0, false)
end, { desc = "Delete buffer" })
map("n", "<leader>bD", function()
	require("mini.bufremove").delete(0, true)
end, { desc = "Delete buffer (force)" })

-- Files ---------------------------------------------------------------------
map("n", "<leader>e", function()
	require("mini.files").open()
end, { desc = "Explorer (cwd)" })
map("n", "<leader>E", function()
	require("mini.files").open(vim.api.nvim_buf_get_name(0), false)
end, { desc = "Explorer (current file)" })
map("n", "<leader><space>", pick("files"), { desc = "Files" })
map("n", "<leader>ff", pick("files"), { desc = "Files" })
map("n", "<leader>fg", pick("files", { tool = "git" }), { desc = "Git files" })
map("n", "<leader>fb", pick("buffers"), { desc = "Buffers" })
map("n", "<leader>fr", extra("oldfiles"), { desc = "Recent files" })
map("n", "<leader>fv", function()
	require("mini.visits").select_path()
end, { desc = "Visited paths" })

-- Search --------------------------------------------------------------------
map("n", "<leader>sg", pick("grep_live"), { desc = "Grep (live)" })
map("n", "<leader>sb", extra("buf_lines", { scope = "current" }), { desc = "Buffer lines" })
map("n", "<leader>sw", function()
	require("mini.pick").builtin.grep({ pattern = vim.fn.expand("<cword>") })
end, { desc = "Word under cursor" })
map("v", "<leader>sw", function()
	local region = vim.fn.getregion(vim.fn.getpos("'<"), vim.fn.getpos("'>"), { type = vim.fn.visualmode() })
	require("mini.pick").builtin.grep({ pattern = table.concat(region, " ") })
end, { desc = "Selection" })
map("n", "<leader>sR", pick("resume"), { desc = "Resume last picker" })
map("n", "<leader>sh", pick("help"), { desc = "Help pages" })
map("n", "<leader>sk", extra("keymaps"), { desc = "Keymaps" })
map("n", "<leader>sC", extra("commands"), { desc = "Commands" })
map("n", "<leader>sc", extra("history", { scope = "cmd" }), { desc = "Command history" })
map("n", '<leader>s"', extra("registers"), { desc = "Registers" })
map("n", "<leader>sm", extra("marks"), { desc = "Marks" })
map("n", "<leader>sH", extra("hl_groups"), { desc = "Highlight groups" })
map("n", "<leader>sM", extra("manpages"), { desc = "Man pages" })
map("n", "<leader>sq", extra("quickfix"), { desc = "Quickfix list" })
map("n", "<leader>sl", extra("loclist"), { desc = "Location list" })
map("n", "<leader>so", extra("options"), { desc = "Options" })
map("n", "<leader>su", extra("colorschemes"), { desc = "Colorschemes" })
map("n", "<leader>sd", extra("diagnostic", { scope = "current" }), { desc = "Document diagnostics" })
map("n", "<leader>sD", extra("diagnostic", { scope = "all" }), { desc = "Workspace diagnostics" })
map("n", "<leader>ss", extra("lsp", { scope = "document_symbol" }), { desc = "Document symbols" })
map("n", "<leader>sS", extra("lsp", { scope = "workspace_symbol_live" }), { desc = "Workspace symbols" })

-- Git -----------------------------------------------------------------------
map("n", "<leader>gs", "<cmd>Git status<cr>", { desc = "Status" })
map("n", "<leader>gc", extra("git_commits"), { desc = "Commits" })
map("n", "<leader>gb", extra("git_branches"), { desc = "Branches" })
map("n", "<leader>gh", extra("git_hunks"), { desc = "Hunks" })
map("n", "<leader>gd", function()
	require("mini.diff").toggle_overlay()
end, { desc = "Diff overlay" })

-- Code ----------------------------------------------------------------------
map("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Code action" })
map("n", "<leader>cr", vim.lsp.buf.rename, { desc = "Rename symbol" })
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map({ "n", "x" }, "<leader>cf", function()
	require("conform").format({ async = true })
end, { desc = "Format buffer" })

-- UI toggles ----------------------------------------------------------------
map("n", "<leader>uz", function()
	require("mini.misc").zoom()
end, { desc = "Zoom window" })
map("n", "<leader>uh", function()
	local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = 0 })
	vim.lsp.inlay_hint.enable(not enabled, { bufnr = 0 })
end, { desc = "Inlay hints" })
map("n", "<leader>ud", function()
	vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = "Diagnostics" })
map("n", "<leader>uf", "<cmd>FormatToggle<cr>", { desc = "Autoformat" })
map("n", "<leader>ut", function()
	require("mini.trailspace").trim()
end, { desc = "Trim whitespace" })

-- Sessions ------------------------------------------------------------------
map("n", "<leader>qs", function()
	require("mini.sessions").select()
end, { desc = "Select session" })
map("n", "<leader>qw", function()
	require("mini.sessions").write()
end, { desc = "Write session" })

-- Insert mode: <Tab> completes, jumps snippets, then indents ----------------
map("i", "<Tab>", function()
	if vim.fn.pumvisible() == 1 then
		return "<C-n>"
	end
	local snippets = require("mini.snippets")
	if snippets.session.get() ~= nil then
		snippets.session.jump("next")
		return ""
	end
	if #snippets.expand({ insert = false }) > 0 then
		vim.schedule(function()
			snippets.expand()
		end)
		return ""
	end
	return "<Tab>"
end, { expr = true, desc = "Complete / jump / indent" })

map("i", "<S-Tab>", function()
	if vim.fn.pumvisible() == 1 then
		return "<C-p>"
	end
	local snippets = require("mini.snippets")
	if snippets.session.get() ~= nil then
		snippets.session.jump("prev")
		return ""
	end
	return "<S-Tab>"
end, { expr = true, desc = "Complete back / jump back / dedent" })
