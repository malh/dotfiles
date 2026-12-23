-- Custom Rex actions available in the Command Palette, keybindings, and `rex do`.

local TERMINAL = "com.superlogical.terminal"
local SHELL_FLAVOR = "com.superlogical.terminal.shell"
local BROWSER_FLAVOR = "com.superlogical.fs.browser"

local function decode_file_uri(uri)
	if type(uri) ~= "string" or uri == "" then
		return nil
	end
	local path = uri:match("^file://[^/]*(/.*)$")
	if not path then
		return uri
	end
	return (path:gsub("%%(%x%x)", function(hex)
		return string.char(tonumber(hex, 16))
	end))
end

local function expand_home(path)
	if type(path) ~= "string" or path == "" then
		return os.getenv("HOME") or "/"
	end
	local home = os.getenv("HOME")
	if home and path == "~" then
		return home
	end
	if home and path:sub(1, 2) == "~/" then
		return home .. path:sub(2)
	end
	return path
end

local function basename(path)
	if type(path) ~= "string" then
		return nil
	end
	local trimmed = path:gsub("/+$", "")
	local name = trimmed:match("([^/]+)$")
	if name and name ~= "" then
		return name
	end
	return nil
end

local function dirname(path)
	if type(path) ~= "string" then
		return nil
	end
	local trimmed = path:gsub("/+$", "")
	local parent = trimmed:match("^(.*)/[^/]+$")
	if parent and parent ~= "" then
		return parent
	end
	return "/"
end

local function trim(s)
	if type(s) ~= "string" then
		return ""
	end
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function current_cwd(ctx)
	if ctx and ctx.block_id then
		local proc = rex.block.call(TERMINAL, "process", { block_id = ctx.block_id })
		if proc then
			if proc.foreground and proc.foreground.cwd and proc.foreground.cwd ~= "" then
				return proc.foreground.cwd
			end
			if type(proc.ancestors) == "table" then
				for _, anc in ipairs(proc.ancestors) do
					if anc.cwd and anc.cwd ~= "" then
						return anc.cwd
					end
				end
			end
		end

		local pwd_res = rex.block.call(TERMINAL, "pwd", { block_id = ctx.block_id })
		if pwd_res and pwd_res.pwd then
			local decoded = decode_file_uri(pwd_res.pwd)
			if decoded and decoded ~= "" then
				return decoded
			end
		end

		if proc and proc.home and proc.home ~= "" then
			return proc.home
		end
	end
	return os.getenv("HOME") or "/"
end

local SPLIT_DIRECTIONS = {
	right = { direction = "horizontal", side = "after" },
	left = { direction = "horizontal", side = "before" },
	down = { direction = "vertical", side = "after" },
	up = { direction = "vertical", side = "before" },
}

rex.action({
	name = "agent_split",
	title = "Launch Coding Agent Split",
	description = "Open a coding agent in a split pane using the focused pane's directory",
	category = "Workspace",
	keywords = "agent agy claude codex pi omp opencode split ai",
	args = {
		agent = "string?",
		direction = "string?",
		ratio = "number?",
	},
	run = function(ctx, args)
		local agent = args.agent
		if not agent or agent == "" then
			local picked, why = rex.ui.pick({
				title = "Launch Coding Agent",
				placeholder = "Pick an agent or type a command",
				allow_other = true,
				items = {
					{ id = "agy", title = "Antigravity CLI (agy)", icon = "terminal" },
					{ id = "claude", title = "Claude Code (claude)", icon = "terminal" },
					{ id = "codex", title = "Codex (codex)", icon = "terminal" },
					{ id = "omp", title = "oh-my-pi (omp)", icon = "terminal" },
					{ id = "pi", title = "Pi (pi)", icon = "terminal" },
					{ id = "opencode", title = "OpenCode (opencode)", icon = "terminal" },
				},
			})
			if picked == nil then
				if why ~= "cancelled" then
					rex.log("warn", "agent_split picker failed: " .. tostring(why))
				end
				return
			end
			if type(picked) == "table" then
				agent = picked.text
			else
				agent = picked
			end
		end
		if not agent or agent == "" then
			return
		end

		local placement = SPLIT_DIRECTIONS[args.direction or "right"]
		if not placement then
			error("direction must be one of right, left, down, up", 0)
		end

		local cwd = current_cwd(ctx)
		local res, err = rex.session.new_split({
			anchor_id = ctx.block_id,
			direction = placement.direction,
			side = placement.side,
			ratio = args.ratio or 0.5,
			focus = true,
			layout = rex.layout.block({
				flavor = SHELL_FLAVOR,
				label = agent,
				options = {
					command = { agent },
					cwd = cwd,
				},
			}),
		})
		if err ~= nil then
			error(err, 0)
		end
		return { block_id = res.block_ids and res.block_ids[1], agent = agent, cwd = cwd }
	end,
})

rex.action({
	name = "workspace_layout",
	title = "Open Dev Workspace Tab",
	description = "Create a 3-pane workspace tab (65% main + two stacked panes on the right)",
	category = "Workspace",
	keywords = "workspace layout dev panes split tab",
	args = {
		cwd = "string?",
		title = "string?",
	},
	run = function(ctx, args)
		local cwd = args.cwd and expand_home(args.cwd) or current_cwd(ctx)
		local title = args.title or basename(cwd) or "Workspace"
		local opts = { cwd = cwd }

		local w, err = rex.session.new_window({
			window_label = title,
			layout = rex.layout.horizontal(
				0.65,
				rex.layout.block({ flavor = SHELL_FLAVOR, label = "Main", options = opts }),
				rex.layout.vertical(
					0.5,
					rex.layout.block({ flavor = SHELL_FLAVOR, label = "Tools", options = opts }),
					rex.layout.block({ flavor = SHELL_FLAVOR, label = "Logs", options = opts })
				)
			),
		})
		if err ~= nil then
			error(err, 0)
		end
		return { window_id = w.window_id, block_ids = w.block_ids, cwd = cwd }
	end,
})

rex.action({
	name = "git_diff_tab",
	title = "Open Git Diff Tab",
	description = "Open a kept-open tab displaying git diff for the current working directory",
	category = "Git",
	keywords = "git diff review changes staged",
	args = {
		cwd = "string?",
		staged = "boolean?",
	},
	run = function(ctx, args)
		local cwd = args.cwd and expand_home(args.cwd) or current_cwd(ctx)
		local cmd = { "git", "--no-pager", "diff" }
		local label = "Git Diff"
		if args.staged then
			table.insert(cmd, "--cached")
			label = "Git Staged Diff"
		end

		local w, err = rex.session.new_window({
			window_label = label,
			layout = rex.layout.block({
				flavor = SHELL_FLAVOR,
				label = label,
				options = {
					command = cmd,
					cwd = cwd,
					exit = { on_completion = false },
				},
			}),
		})
		if err ~= nil then
			error(err, 0)
		end
		return { window_id = w.window_id, block_id = w.block_ids and w.block_ids[1], cwd = cwd }
	end,
})

rex.action({
	name = "file_browser_split",
	title = "Open File Browser Split",
	description = "Open Rex's built-in file browser beside the focused pane",
	category = "Workspace",
	keywords = "files browser tree sidebar explorer split",
	args = {
		cwd = "string?",
		ratio = "number?",
	},
	run = function(ctx, args)
		local cwd = args.cwd and expand_home(args.cwd) or current_cwd(ctx)
		local res, err = rex.session.new_split({
			anchor_id = ctx.block_id,
			direction = "horizontal",
			side = "before",
			ratio = args.ratio or 0.28,
			focus = true,
			layout = rex.layout.block({
				flavor = BROWSER_FLAVOR,
				label = "Files",
				options = {
					working_dir = cwd,
				},
			}),
		})
		if err ~= nil then
			error(err, 0)
		end
		return { block_id = res.block_ids and res.block_ids[1], cwd = cwd }
	end,
})

rex.action({
	name = "project_session",
	title = "New Project Session",
	description = "Pick a workspace directory, create a named session there, and switch to it",
	category = "Workspace",
	keywords = "project session repo switch open directory",
	args = {
		dir = "string?",
		label = "string?",
	},
	run = function(ctx, args)
		local dir = args.dir
		if not dir or dir == "" then
			local root = expand_home(os.getenv("REX_PROJECTS_DIR") or _G.REX_PROJECTS_DIR or "~/projects")
			local root_label = basename(root) or root
			local items = {
				{ id = root, title = root_label, subtitle = root, icon = "folder" },
			}

			local scan_dir = root .. "/repos"
			local listing = rex.exec({ "ls", "-1", scan_dir }, { timeout = 3 })
			if not listing or not listing.ok then
				scan_dir = root
				listing = rex.exec({ "ls", "-1", scan_dir }, { timeout = 3 })
			end
			if listing and listing.ok then
				for name in listing.stdout:gmatch("[^\n]+") do
					if name ~= "" and name:sub(1, 1) ~= "." then
						local full = scan_dir .. "/" .. name
						table.insert(items, {
							id = full,
							title = name,
							subtitle = full,
							icon = "code",
						})
					end
				end
			end

			local picked, why = rex.ui.pick({
				title = "New Project Session",
				placeholder = "Pick a repo or type any directory path",
				allow_other = true,
				items = items,
			})
			if picked == nil then
				if why ~= "cancelled" then
					rex.log("warn", "project_session picker failed: " .. tostring(why))
				end
				return
			end
			if type(picked) == "table" then
				dir = picked.text
			else
				dir = picked
			end
		end

		dir = expand_home(dir)
		local label = args.label or basename(dir) or "project"
		local created, err = rex.call("session.create", {
			label = label,
			initial_windows = {
				{
					window_label = label,
					layout = rex.layout.block({
						flavor = SHELL_FLAVOR,
						options = { cwd = dir },
					}),
				},
			},
		})
		if err ~= nil then
			error(err, 0)
		end

		if ctx and ctx.client_id then
			rex.client.queue("session.select", { session_id = created.session_id })
		end
		return { session_id = created.session_id, label = label, cwd = dir }
	end,
})

rex.action({
	name = "mise_task",
	title = "Run Mise Task",
	description = "Pick a mise task in the focused pane's directory and run it in a kept-open split",
	category = "Tasks",
	keywords = "mise task run build test lint ci",
	args = {
		task = "string?",
		cwd = "string?",
	},
	run = function(ctx, args)
		local cwd = args.cwd and expand_home(args.cwd) or current_cwd(ctx)
		local task = args.task

		if not task or task == "" then
			local r, exec_err = rex.exec.session({ "mise", "tasks", "--json" }, {
				cwd = cwd,
				timeout = 10,
			})
			if not r then
				error("failed to query mise tasks: " .. tostring(exec_err), 0)
			end
			if not r.ok then
				error("mise tasks failed: " .. trim(r.output), 0)
			end

			local json_start = r.output:find("[%[{]")
			local payload = json_start and r.output:sub(json_start) or r.output
			local tasks, dec_err = rex.json.decode(payload)
			if type(tasks) ~= "table" then
				error("failed to parse mise tasks JSON: " .. tostring(dec_err), 0)
			end

			local items = {}
			for _, t in ipairs(tasks) do
				if type(t) == "table" and type(t.name) == "string" and t.name ~= "" then
					table.insert(items, {
						id = t.name,
						title = t.name,
						subtitle = (type(t.description) == "string" and t.description ~= "") and t.description or nil,
						icon = "gear",
					})
				end
			end
			if #items == 0 then
				error("no mise tasks found in " .. cwd, 0)
			end

			local picked, why = rex.ui.pick({
				title = "Run Mise Task",
				placeholder = "Filter tasks in " .. (basename(cwd) or cwd),
				allow_other = true,
				items = items,
			})
			if picked == nil then
				if why ~= "cancelled" then
					rex.log("warn", "mise_task picker failed: " .. tostring(why))
				end
				return
			end
			task = type(picked) == "table" and picked.text or picked
		end

		if not task or task == "" then
			return
		end

		local res, err = rex.session.new_split({
			anchor_id = ctx.block_id,
			direction = "vertical",
			side = "after",
			ratio = 0.65,
			focus = false,
			layout = rex.layout.block({
				flavor = SHELL_FLAVOR,
				label = "mise:" .. task,
				options = {
					command = { "mise", "run", task },
					cwd = cwd,
					exit = { on_completion = false },
				},
			}),
		})
		if err ~= nil then
			error(err, 0)
		end
		return { block_id = res.block_ids and res.block_ids[1], task = task, cwd = cwd }
	end,
})

rex.action({
	name = "worktree_session",
	title = "New Git Worktree Session",
	description = "Create a sibling git worktree and open a dedicated Rex session for it",
	category = "Git",
	keywords = "git worktree branch session isolated feature",
	args = {
		branch = "string?",
		base = "string?",
		agent = "string?",
	},
	run = function(ctx, args)
		local cwd = current_cwd(ctx)
		local top, top_err = rex.exec.session({ "git", "rev-parse", "--show-toplevel" }, {
			cwd = cwd,
			timeout = 5,
		})
		if not top or not top.ok then
			error("not inside a git repository (" .. tostring(top_err or trim(top and top.output or "")) .. ")", 0)
		end
		local repo_root = trim(top.output)
		local repo_name = basename(repo_root) or "repo"

		local branch = args.branch
		if not branch or branch == "" then
			local entered, why = rex.ui.input({
				title = "New Worktree Branch (" .. repo_name .. ")",
				placeholder = "feat/my-change",
				confirm = "Create Worktree Session",
			})
			if entered == nil then
				if why ~= "cancelled" then
					rex.log("warn", "worktree_session input failed: " .. tostring(why))
				end
				return
			end
			branch = trim(entered)
		end
		if branch == "" then
			return
		end

		local slug = branch:gsub("[^%w._-]+", "-"):gsub("^-+", ""):gsub("-+$", "")
		if slug == "" then
			error("invalid branch name: " .. branch, 0)
		end
		local wt_path = dirname(repo_root) .. "/" .. repo_name .. "-" .. slug

		local exists = rex.exec.session({ "git", "show-ref", "--verify", "--quiet", "refs/heads/" .. branch }, {
			cwd = repo_root,
			timeout = 5,
		})
		local add_cmd
		if exists and exists.ok then
			add_cmd = { "git", "worktree", "add", wt_path, branch }
		elseif args.base and args.base ~= "" then
			add_cmd = { "git", "worktree", "add", "-b", branch, wt_path, args.base }
		else
			add_cmd = { "git", "worktree", "add", "-b", branch, wt_path }
		end

		local added, add_err = rex.exec.session(add_cmd, { cwd = repo_root, timeout = 15 })
		if not added or not added.ok then
			error("git worktree add failed: " .. tostring(add_err or trim(added and added.output or "")), 0)
		end

		local label = repo_name .. "-" .. slug
		local shell_block = rex.layout.block({
			flavor = SHELL_FLAVOR,
			label = "Shell",
			options = { cwd = wt_path },
		})
		local layout = shell_block
		if args.agent and args.agent ~= "" then
			layout = rex.layout.horizontal(
				0.5,
				shell_block,
				rex.layout.block({
					flavor = SHELL_FLAVOR,
					label = args.agent,
					options = { command = { args.agent }, cwd = wt_path },
				})
			)
		end

		local created, err = rex.call("session.create", {
			label = label,
			initial_windows = {
				{
					window_label = slug,
					layout = layout,
				},
			},
		})
		if err ~= nil then
			error(err, 0)
		end

		if ctx and ctx.client_id then
			rex.client.queue("session.select", { session_id = created.session_id })
		end
		return { session_id = created.session_id, label = label, branch = branch, path = wt_path }
	end,
})

rex.action({
	name = "open_port",
	title = "Open Listening Port",
	description = "Inspect TCP ports listening in the focused pane and open one in your browser",
	category = "Network",
	keywords = "port preview localhost browser server open url",
	args = {
		port = "integer?",
	},
	run = function(ctx, args)
		if not ctx or not ctx.block_id then
			error("no focused pane to inspect", 0)
		end

		local port = args.port
		if not port then
			local info, err = rex.block.call(TERMINAL, "ports", { block_id = ctx.block_id })
			if err ~= nil then
				error("failed to read pane ports: " .. tostring(err), 0)
			end
			local ports = (info and info.ports) or {}
			if #ports == 0 then
				error("no listening TCP ports detected in the focused pane", 0)
			end

			local proc_by_pid = {}
			for _, p in ipairs((info and info.processes) or {}) do
				if p.pid then
					proc_by_pid[p.pid] = p.argv0 or p.name or tostring(p.pid)
				end
			end

			if #ports == 1 then
				port = ports[1].port
			else
				local items = {}
				local seen = {}
				for _, entry in ipairs(ports) do
					if entry.protocol == "tcp" and entry.port and not seen[entry.port] then
						seen[entry.port] = true
						local pname = entry.pid and proc_by_pid[entry.pid] or "unknown"
						table.insert(items, {
							id = tostring(entry.port),
							title = "http://localhost:" .. tostring(entry.port),
							subtitle = pname .. " (" .. tostring(entry.address) .. ")",
							detail = ":" .. tostring(entry.port),
							icon = "globe",
						})
					end
				end

				local picked, why = rex.ui.pick({
					title = "Open Listening Port",
					placeholder = "Pick a port to open",
					items = items,
				})
				if picked == nil then
					if why ~= "cancelled" then
						rex.log("warn", "open_port picker failed: " .. tostring(why))
					end
					return
				end
				port = tonumber(picked)
			end
		end

		local url = "http://localhost:" .. tostring(port)
		if ctx.server then
			local r, err = rex.exec({ "rex", "-S", ctx.server, "open", url }, { timeout = 10 })
			if not r or not r.ok then
				error("failed to open remote port: " .. tostring(err or (r and r.stderr) or ""), 0)
			end
		elseif ctx.client_id then
			rex.client.queue("client.url.open", { url = url })
		else
			rex.exec({ "rex", "open", url }, { timeout = 10 })
		end
		return { port = port, url = url }
	end,
})
