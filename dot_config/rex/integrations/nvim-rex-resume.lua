-- Rex OSC 7577 Program Resume integration for Neovim.
-- Symlinked to ~/.config/nvim/plugin/rex-resume.lua.
-- Works with ~/.config/rex/resume.lua (`nvim -S <path under ~/.local/state/nvim/sessions>`).

local token = vim.env.OSC7577_TOKEN
if not token or token == "" then
	return
end
vim.env.OSC7577_TOKEN = nil

local sessions_dir = vim.fn.expand("~/.local/state/nvim/sessions")

local function report_session(session_path)
	if not session_path or session_path == "" then
		return
	end
	if not vim.base64 or not vim.base64.encode then
		return
	end
	local argv = { "nvim", "-S", session_path }
	for i, arg in ipairs(argv) do
		argv[i] = vim.base64.encode(arg)
	end
	local uv = vim.uv or vim.loop
	local ppid = uv.os_getppid()
	local body = ("pid=%d:time=%d:argv=%s"):format(ppid, os.time(), table.concat(argv, ","))
	local mac = vim.fn.sha256(body .. ":" .. token)
	io.stderr:write("\27]7577;", body, ":mac=", mac, "\27\\")
	io.stderr:flush()
end

vim.api.nvim_create_autocmd("SessionWritePost", {
	group = vim.api.nvim_create_augroup("RexProgramResume", { clear = true }),
	callback = function()
		report_session(vim.v.this_session)
	end,
})

vim.api.nvim_create_user_command("RexSessionSave", function(opts)
	vim.fn.mkdir(sessions_dir, "p")
	local name = opts.args ~= "" and opts.args or vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
	name = name:gsub("[^%w._-]+", "-")
	local path = sessions_dir .. "/" .. name .. ".vim"
	vim.cmd("mksession! " .. vim.fn.fnameescape(path))
	vim.notify("Saved Rex-resumable session: " .. path, vim.log.levels.INFO)
end, {
	nargs = "?",
	desc = "Save a Neovim session in ~/.local/state/nvim/sessions and report it to Rex (OSC 7577)",
})
