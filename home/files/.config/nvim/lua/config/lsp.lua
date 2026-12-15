-- LSP: servers, diagnostics and buffer behaviour.
--
-- Server binaries come from the Nix profile (home/martin.nix), never from
-- mason. The server definitions themselves (`cmd`, `filetypes`,
-- `root_markers`) come from nvim-lspconfig's `lsp/` directory, which
-- `vim.lsp.config` reads from 'runtimepath' — Neovim ships none of them.
-- A server is enabled only when its executable is on $PATH, so a missing
-- tool degrades to "no server" instead of a startup error.

-- Diagnostics ---------------------------------------------------------------
local severity = vim.diagnostic.severity
vim.diagnostic.config({
	severity_sort = true,
	update_in_insert = false,
	underline = true,
	virtual_text = { spacing = 2, source = "if_many" },
	signs = {
		text = {
			[severity.ERROR] = "E",
			[severity.WARN] = "W",
			[severity.INFO] = "I",
			[severity.HINT] = "H",
		},
	},
	jump = { float = true },
})

-- Nix -----------------------------------------------------------------------
-- nixd gives option completion for this NixOS + Hjem flake when Neovim is
-- started inside the repo.
vim.lsp.config("nixd", {
	settings = {
		nixd = {
			nixpkgs = { expr = "import <nixpkgs> { }" },
			options = {
				nixos = {
					expr = "(builtins.getFlake (toString ./.)).nixosConfigurations.corellia.options",
				},
				hjem = {
					expr = "(builtins.getFlake (toString ./.)).nixosConfigurations.corellia.options.hjem.users.type.getSubOptions []",
				},
			},
		},
	},
})

-- Lua ----------------------------------------------------------------------
vim.lsp.config("lua_ls", {
	settings = {
		Lua = {
			runtime = { version = "LuaJIT" },
			workspace = {
				library = vim.api.nvim_get_runtime_file("", true),
				checkThirdParty = false,
			},
			diagnostics = { globals = { "vim" } },
			telemetry = { enable = false },
			format = { enable = false }, -- stylua via conform
			hint = { enable = true },
		},
	},
})

-- YAML / JSON ---------------------------------------------------------------
vim.lsp.config("yamlls", {
	settings = {
		yaml = {
			schemaStore = { enable = true },
			validate = true,
			hover = true,
		},
	},
})

-- Python --------------------------------------------------------------------
vim.lsp.config("basedpyright", {
	settings = {
		basedpyright = {
			analysis = {
				typeCheckingMode = "standard",
				autoImportCompletions = true,
				autoSearchPaths = true,
				useLibraryCodeForTypes = true,
			},
		},
	},
})

-- Rust ----------------------------------------------------------------------
vim.lsp.config("rust_analyzer", {
	settings = {
		["rust-analyzer"] = {
			cargo = { allFeatures = true },
			check = { command = "clippy" },
			inlayHints = { lifetimeElisionHints = { enable = "skip_trivial" } },
		},
	},
})

-- Enable what is installed --------------------------------------------------
local servers = {
	bashls = "bash-language-server",
	basedpyright = "basedpyright-langserver",
	dockerls = "docker-langserver",
	gopls = "gopls",
	jsonls = "vscode-json-language-server",
	lua_ls = "lua-language-server",
	marksman = "marksman",
	nixd = "nixd",
	rust_analyzer = "rust-analyzer",
	taplo = "taplo",
	ts_ls = "typescript-language-server",
	yamlls = "yaml-language-server",
}

local enabled = {}
for name, executable in pairs(servers) do
	if vim.fn.executable(executable) == 1 then
		table.insert(enabled, name)
	end
end
vim.lsp.enable(enabled)

-- Per-buffer behaviour ------------------------------------------------------
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("config.lsp", { clear = true }),
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if not client then
			return
		end

		-- Inlay hints are useful for these; noisy for the rest.
		local hint_clients = { nixd = true, lua_ls = true, rust_analyzer = true, gopls = true }
		if hint_clients[client.name] and client:supports_method("textDocument/inlayHint") then
			vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
		end
	end,
})
