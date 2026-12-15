-- Theme: Catppuccin, flavoured by Noctalia's resolved light/dark mode.
--
-- The desktop palette is the community palette "Catppuccin Frappe Mauve", so
-- the dark variant is Frappé and the light variant Latte — change `M.flavour`
-- if that ever drifts. Noctalia resolves [theme].mode "auto" from the
-- sunrise/sunset schedule, renders its templates and then `pkill -SIGUSR1
-- nvim`; this module re-applies the matching flavour on that signal, so the
-- editor follows the desktop at sunset without a restart.
--
-- Mode is read from the palette Noctalia just rendered (base00 of the module
-- its "neovim" community template writes) rather than from `noctalia msg
-- theme-mode-get`: the file is already on disk, so startup pays no process
-- spawn, and it is always written before the signal.
local M = {}

--- Catppuccin flavour per resolved mode.
--- Noctalia's community palette "Catppuccin Frappe Mauve" renders Frappé for
--- dark and Latte for light, which is what these two map to.
M.flavour = { dark = "frappe", light = "latte" }

local palette_path = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", "matugen.lua")

--- Relative luminance (0 = black, 1 = white) of an RGB integer.
--- @param rgb integer
--- @return number
local function luminance(rgb)
	local function channel(v)
		v = v / 255
		return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
	end
	local r = math.floor(rgb / 65536) % 256
	local g = math.floor(rgb / 256) % 256
	local b = rgb % 256
	return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
end

--- Resolved mode according to the last palette Noctalia rendered.
--- @return "light"|"dark"|nil nil when the file exists but is mid-write
local function current_mode()
	local file = io.open(palette_path, "r")
	if not file then
		return "dark" -- no palette rendered yet: fall back to Frappé
	end
	local source = file:read("*a")
	file:close()

	local hex = source and source:match("base00%s*=%s*['\"]#(%x%x%x%x%x%x)")
	local rgb = hex and tonumber(hex, 16)
	if not rgb then
		return nil
	end
	return luminance(rgb) > 0.5 and "light" or "dark"
end

--- Apply the Catppuccin flavour that matches the desktop.
function M.apply()
	local mode = current_mode() or vim.o.background
	vim.o.background = mode -- before the colorscheme, so plugins see the right one

	local flavour = M.flavour[mode]
	if not pcall(vim.cmd.colorscheme, "catppuccin-" .. flavour) then
		pcall(vim.cmd.colorscheme, "catppuccin-mocha")
	end
end

function M.setup()
	M.apply()

	-- Follow palette rewrites directly. Noctalia signals running editors after
	-- a render (`pkill -SIGUSR1 nvim`), but that only reaches us if its template
	-- hook can run to completion, and it cannot while init.lua is a read-only
	-- /nix/store symlink unless the literal it greps for is present. Watching
	-- the directory covers both cases, and also survives rename-based writes.
	local timer = vim.uv.new_timer()
	local function schedule_apply()
		timer:stop()
		timer:start(150, 0, vim.schedule_wrap(M.apply))
	end

	local watch = vim.uv.new_fs_event()
	watch:start(vim.fs.dirname(palette_path), {}, vim.schedule_wrap(function(err, filename)
		if err == nil and filename == vim.fs.basename(palette_path) then
			schedule_apply()
		end
	end))

	local signal = vim.uv.new_signal()
	signal:start("sigusr1", schedule_apply)
end

return M
