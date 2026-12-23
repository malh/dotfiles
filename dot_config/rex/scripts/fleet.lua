-- Live Agent-Fleet Dashboard across all Rex sessions.
-- Aggregates foreground processes, working directories, and OSC 7501
-- program_status records across every terminal block.
--
-- Usage:
--   rex do ~/.config/rex/scripts/fleet.lua --all            # live auto-refreshing view
--   rex do ~/.config/rex/scripts/fleet.lua once=true        # single snapshot and exit
--   rex_fleet                                               # Zsh helper inside Rex

local TERMINAL = "com.superlogical.terminal"
local ONCE = rex.args.once == "true" or rex.args.once == true

local ANSI = {
	reset = "\27[0m",
	bold = "\27[1m",
	dim = "\27[2m",
	red = "\27[31m",
	green = "\27[32m",
	yellow = "\27[33m",
	blue = "\27[34m",
	cyan = "\27[36m",
}

local STATE_STYLE = {
	blocked = ANSI.yellow .. ANSI.bold .. "BLOCKED" .. ANSI.reset,
	error = ANSI.red .. ANSI.bold .. "ERROR  " .. ANSI.reset,
	working = ANSI.cyan .. "WORKING" .. ANSI.reset,
	done = ANSI.green .. "DONE   " .. ANSI.reset,
	idle = ANSI.dim .. "IDLE   " .. ANSI.reset,
}

local function short_cwd(path)
	if type(path) ~= "string" or path == "" then
		return "-"
	end
	local home = os.getenv("HOME")
	if home and path:sub(1, #home) == home then
		return "~" .. path:sub(#home + 1)
	end
	return path
end

local function primary_status(records)
	if type(records) ~= "table" or #records == 0 then
		return nil
	end
	local priority = { blocked = 1, error = 2, working = 3, done = 4, idle = 5 }
	local best = records[1]
	local best_rank = priority[best.state] or 99
	for i = 2, #records do
		local r = records[i]
		local rank = priority[r.state] or 99
		if rank < best_rank then
			best = r
			best_rank = rank
		end
	end
	return best
end

local function render()
	local res, err = rex.call("session.list")
	if not res then
		io.stderr:write("session.list failed: " .. tostring(err) .. "\n")
		return
	end

	local lines = {}
	if not ONCE then
		table.insert(lines, "\27[2J\27[H")
	end
	table.insert(
		lines,
		string.format(
			"%sRex Agent Fleet%s  %s(%s)%s\n",
			ANSI.bold,
			ANSI.reset,
			ANSI.dim,
			os.date("%H:%M:%S"),
			ANSI.reset
		)
	)
	table.insert(
		lines,
		string.format(
			"%s%-22s %-12s %-8s %-26s %s%s\n",
			ANSI.dim,
			"SESSION",
			"PROCESS",
			"STATUS",
			"CWD",
			"DETAIL",
			ANSI.reset
		)
	)

	local total = 0
	for _, s in ipairs(res.sessions or {}) do
		local listed = rex.session.list_blocks({ session_id = s.session_id })
		for _, blk in ipairs((listed and listed.blocks) or {}) do
			if blk.creator_name == TERMINAL then
				total = total + 1
				local proc = rex.block.call(TERMINAL, "process", {
					session_id = s.session_id,
					block_id = blk.block_id,
				})
				local st = rex.block.call(TERMINAL, "program_status", {
					session_id = s.session_id,
					block_id = blk.block_id,
				})

				local fg = proc and proc.foreground
				local pname = (fg and (fg.name or fg.argv0)) or blk.label or "shell"
				local cwd = (fg and fg.cwd)
					or (proc and proc.ancestors and proc.ancestors[1] and proc.ancestors[1].cwd)
					or "-"
				local rec = primary_status(st and st.records)
				local state_str = STATE_STYLE[rec and rec.state or "idle"] or STATE_STYLE.idle
				local detail = ""
				if rec then
					local parts = {}
					if rec.progress then
						table.insert(parts, tostring(rec.progress) .. "%")
					end
					if rec.kind then
						table.insert(parts, "[" .. rec.kind .. "]")
					end
					if rec.msg and rec.msg ~= "" then
						table.insert(parts, rec.msg)
					elseif rec.title and rec.title ~= "" then
						table.insert(parts, rec.title)
					end
					detail = table.concat(parts, " ")
				end

				table.insert(
					lines,
					string.format(
						"%-22s %-12s %s  %-26s %s\n",
						(s.label or s.session_id):sub(1, 22),
						pname:sub(1, 12),
						state_str,
						short_cwd(cwd):sub(1, 26),
						detail
					)
				)
			end
		end
	end

	if total == 0 then
		table.insert(lines, ANSI.dim .. "(no terminal blocks)" .. ANSI.reset .. "\n")
	end

	io.write(table.concat(lines))
	io.flush()
end

render()

if ONCE then
	rex.stop(0)
	return
end

local pending
local function schedule_render()
	if pending then
		pending:cancel()
	end
	pending = rex.after(0.15, render)
end

for _, ev_name in ipairs({
	"terminal.program_status_changed",
	"terminal.program_status_removed",
	"terminal.process_changed",
	"block_created",
	"block_closed",
	"session_created",
	"session_destroyed",
	"session_label_changed",
}) do
	rex.on(ev_name, schedule_render)
end
