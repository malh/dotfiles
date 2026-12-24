-- Minimal, quiet Neovim 0.13+ configuration.
-- Built-in vim.pack (lockfile-pinned), native LSP, no Mason, no UI popups.

vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Disable unused legacy providers and netrw (replaced by oil.nvim).
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_node_provider = 0
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- ── Options ──────────────────────────────────────────────────────────────────
local o = vim.opt
o.number = true
o.relativenumber = true
o.signcolumn = "yes"
o.cursorline = true
o.scrolloff = 8
o.sidescrolloff = 8
o.wrap = false
o.linebreak = true
o.splitright = true
o.splitbelow = true
o.laststatus = 3
o.confirm = true
o.ignorecase = true
o.smartcase = true
o.updatetime = 250
o.timeoutlen = 400
o.undofile = true
o.swapfile = false
o.backup = false
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true
o.completeopt = { "menuone", "noselect", "popup" }
o.title = true
o.titlestring = 'nvim: %{substitute(expand("%:p"), $HOME, "~", "")}'

-- Inherit the terminal's background, foreground, and ANSI 16 palette.
o.termguicolors = false
vim.cmd.colorscheme("default")

-- Defer clipboard setup so startup never pays provider probe latency.
vim.schedule(function()
	-- Runs after local.lua, so keep any clipboard settings made there.
	if not vim.api.nvim_get_option_info2("clipboard", {}).was_set then
		vim.o.clipboard = "unnamedplus"
	end
	if vim.env.SSH_TTY and vim.g.clipboard == nil then
		vim.g.clipboard = "osc52"
	end
end)

vim.diagnostic.config({
	severity_sort = true,
	virtual_text = { spacing = 2, source = "if_many" },
	float = { border = "rounded" },
})

-- ── Keymaps ──────────────────────────────────────────────────────────────────
local map = vim.keymap.set

map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlight" })
map("n", "<leader>w", "<cmd>write<CR>", { desc = "Save buffer" })
map("n", "<leader>q", "<cmd>quit<CR>", { desc = "Quit window" })
map("n", "<leader>d", vim.diagnostic.open_float, { desc = "Line diagnostics" })

-- Window navigation
map("n", "<C-h>", "<C-w>h", { desc = "Focus left window" })
map("n", "<C-j>", "<C-w>j", { desc = "Focus lower window" })
map("n", "<C-k>", "<C-w>k", { desc = "Focus upper window" })
map("n", "<C-l>", "<C-w>l", { desc = "Focus right window" })

-- Keep visual selection when indenting
map("v", "<", "<gv")
map("v", ">", ">gv")

-- ── Autocmds ─────────────────────────────────────────────────────────────────
local group = vim.api.nvim_create_augroup("UserConfig", { clear = true })

vim.api.nvim_create_autocmd("TextYankPost", {
	group = group,
	callback = function()
		(vim.hl.hl_op or vim.hl.on_yank)({ timeout = 150 })
	end,
})

vim.api.nvim_create_autocmd("BufReadPost", {
	group = group,
	callback = function(args)
		local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
		local lines = vim.api.nvim_buf_line_count(args.buf)
		if mark[1] > 0 and mark[1] <= lines then
			pcall(vim.api.nvim_win_set_cursor, 0, mark)
		end
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = { "checkhealth", "help", "man", "qf" },
	callback = function(args)
		vim.bo[args.buf].buflisted = false
		map("n", "q", "<cmd>close<CR>", { buffer = args.buf, silent = true })
	end,
})

vim.api.nvim_create_autocmd("VimResized", {
	group = group,
	callback = function()
		local tab = vim.api.nvim_get_current_tabpage()
		vim.cmd("tabdo wincmd =")
		vim.api.nvim_set_current_tabpage(tab)
	end,
})

-- ── Plugins (native vim.pack, pinned in nvim-pack-lock.json) ─────────────────
vim.pack.add({
	"https://github.com/stevearc/oil.nvim",
	"https://github.com/ibhagwan/fzf-lua",
	"https://github.com/lewis6991/gitsigns.nvim",
	"https://github.com/neovim/nvim-lspconfig",
	"https://github.com/stevearc/conform.nvim",
}, { confirm = false })

-- oil.nvim: edit directories like a normal buffer (no sidebar tree)
require("oil").setup({
	default_file_explorer = true,
	columns = {},
	view_options = { show_hidden = true },
})
map("n", "-", "<cmd>Oil<CR>", { desc = "Open parent directory" })

-- fzf-lua: fast file/grep/buffer picker backed by mise's fzf + rg
local fzf = require("fzf-lua")
fzf.setup({
	"hide",
	winopts = { preview = { layout = "flex" } },
	defaults = { file_icons = false, git_icons = false },
})
map("n", "<leader>f", fzf.files, { desc = "Find files" })
map("n", "<leader>g", fzf.live_grep, { desc = "Live grep" })
map("n", "<leader>b", fzf.buffers, { desc = "Buffers" })
map("n", "<leader>r", fzf.oldfiles, { desc = "Recent files" })
map("n", "<leader>h", fzf.helptags, { desc = "Help tags" })
map("n", "<leader>s", fzf.lsp_document_symbols, { desc = "Document symbols" })

-- gitsigns.nvim: quiet sign-column diff + hunk jumps
require("gitsigns").setup({
	on_attach = function(bufnr)
		local gs = require("gitsigns")
		local bmap = function(mode, lhs, rhs, desc)
			map(mode, lhs, rhs, { buffer = bufnr, desc = desc })
		end
		bmap("n", "]h", function()
			gs.nav_hunk("next")
		end, "Next git hunk")
		bmap("n", "[h", function()
			gs.nav_hunk("prev")
		end, "Prev git hunk")
		bmap("n", "<leader>hs", gs.stage_hunk, "Stage hunk")
		bmap("n", "<leader>hr", gs.reset_hunk, "Reset hunk")
		bmap("n", "<leader>hp", gs.preview_hunk, "Preview hunk")
		bmap("n", "<leader>gb", gs.blame_line, "Blame line")
	end,
})

-- conform.nvim: explicit formatting via tools already on PATH (mise / cargo)
local conform = require("conform")
conform.setup({
	formatters_by_ft = {
		lua = { "stylua" },
		toml = { "tombi", "taplo", stop_after_first = true },
		rust = { "rustfmt" },
		python = { "ruff_format" },
		sh = { "shfmt" },
		zsh = { "shfmt" },
		javascript = { "prettierd", "prettier", stop_after_first = true },
		typescript = { "prettierd", "prettier", stop_after_first = true },
		json = { "prettierd", "prettier", stop_after_first = true },
		yaml = { "prettierd", "prettier", stop_after_first = true },
		markdown = { "prettierd", "prettier", stop_after_first = true },
	},
})
map({ "n", "v" }, "<leader>=", function()
	conform.format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer" })

-- ── Native LSP (enable only servers installed on PATH) ───────────────────────
local servers = {
	lua_ls = "lua-language-server",
	rust_analyzer = "rust-analyzer",
	tombi = "tombi",
	ruff = "ruff",
	basedpyright = "basedpyright-langserver",
	pyright = "pyright-langserver",
	vtsls = "vtsls",
	ts_ls = "typescript-language-server",
	gopls = "gopls",
	bashls = "bash-language-server",
	jsonls = "vscode-json-language-server",
	yamlls = "yaml-language-server",
	zls = "zls",
}

for server, bin in pairs(servers) do
	if vim.fn.executable(bin) == 1 then
		vim.lsp.enable(server)
	end
end

vim.api.nvim_create_autocmd("LspAttach", {
	group = group,
	callback = function(args)
		local client = vim.lsp.get_client_by_id(args.data.client_id)
		if client and client:supports_method("textDocument/completion") then
			-- Opt-in completion via <C-Space>; never pops up uninvited while typing.
			vim.lsp.completion.enable(true, client.id, args.buf, { autotrigger = false })
			map("i", "<C-Space>", "<C-x><C-o>", { buffer = args.buf, desc = "Trigger LSP completion" })
		end
		-- Built-in 0.11+ defaults cover K, grn, gra, grr, gri, gO.
		map("n", "gd", vim.lsp.buf.definition, { buffer = args.buf, desc = "Go to definition" })
	end,
})

-- Optional machine-local overrides (untracked in dotfiles)
pcall(dofile, vim.fn.stdpath("config") .. "/local.lua")
