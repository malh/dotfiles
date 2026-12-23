-- Long-lived Rex event watcher that sends macOS notifications on terminal
-- bells, non-zero command exits, and blocked/error OSC 7501 program statuses.
--
-- Run across all sessions:
--   rex do ~/.config/rex/scripts/notify.lua --all
--   rex_watch                                               # Zsh helper inside Rex

local COOLDOWN_SEC = tonumber(rex.args.cooldown) or 5
local last_sent = {}

local function applescript_escape(s)
	return tostring(s or ""):gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("[\r\n]+", " ")
end

local function should_notify(key)
	local now = os.time()
	local prev = last_sent[key]
	if prev and (now - prev) < COOLDOWN_SEC then
		return false
	end
	last_sent[key] = now
	return true
end

local function session_label(session_id)
	local view = rex.session.view({ session_id = session_id })
	if view and view.label and view.label ~= "" then
		return view.label
	end
	return session_id or "Rex"
end

local function notify(title, subtitle, body)
	local script = string.format(
		'display notification "%s" with title "%s" subtitle "%s"',
		applescript_escape(body),
		applescript_escape(title),
		applescript_escape(subtitle)
	)
	local r, err = rex.exec({ "osascript", "-e", script }, { timeout = 5 })
	if not r or not r.ok then
		rex.log("warn", "notify failed: " .. tostring(err or (r and r.stderr) or ""))
	end
end

rex.on("terminal.bell", function(ctx, _ev)
	local key = "bell:" .. tostring(ctx.block_id or ctx.session_id)
	if not should_notify(key) then
		return
	end
	local label = session_label(ctx.session_id)
	notify("Rex", label, "Bell in session " .. label)
end)

rex.on("terminal.child_exited", function(ctx, ev)
	if not ev.exit_code or ev.exit_code == 0 then
		return
	end
	local key = "exit:" .. tostring(ctx.block_id or ctx.session_id)
	if not should_notify(key) then
		return
	end
	local label = session_label(ctx.session_id)
	local msg = "Command exited with status " .. tostring(ev.exit_code)
	if ev.error and ev.error ~= "" then
		msg = msg .. " (" .. tostring(ev.error) .. ")"
	end
	notify("Rex — Failed", label, msg)
end)

rex.on("terminal.program_status_changed", function(ctx, ev)
	local rec = ev.record
	if type(rec) ~= "table" then
		return
	end
	local state = rec.state
	if state ~= "blocked" and state ~= "error" then
		return
	end

	local app = rec.effective_app or rec.app or "Program"
	local key = "status:" .. tostring(ctx.block_id) .. ":" .. tostring(state) .. ":" .. tostring(rec.msg or "")
	if not should_notify(key) then
		return
	end

	local label = session_label(ctx.session_id)
	local title = state == "blocked" and ("Rex — " .. app .. " needs input") or ("Rex — " .. app .. " error")
	local body = rec.msg or rec.title or (rec.kind and ("Waiting for " .. rec.kind)) or state
	notify(title, label, body)
end)

rex.log("info", "Rex notifier active (cooldown=" .. tostring(COOLDOWN_SEC) .. "s)")
