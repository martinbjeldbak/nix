-- Global autocommands (treesitter and LSP have their own files).
local group = vim.api.nvim_create_augroup("config.autocmds", { clear = true })

-- Keep splits balanced when the terminal is resized
vim.api.nvim_create_autocmd("VimResized", {
	group = group,
	command = "tabdo wincmd =",
})

-- Jump back to the last cursor position when reopening a file
vim.api.nvim_create_autocmd("BufReadPost", {
	group = group,
	callback = function(ev)
		local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
		local line_count = vim.api.nvim_buf_line_count(ev.buf)
		if mark[1] > 0 and mark[1] <= line_count then
			pcall(vim.api.nvim_win_set_cursor, 0, mark)
		end
	end,
})

-- `q` closes scratch-style windows
vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = { "checkhealth", "help", "lspinfo", "man", "qf" },
	callback = function(ev)
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, desc = "Close window" })
	end,
})
