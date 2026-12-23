-- Sane resume rules extending Rex's built-in rules (claude, codex, copilot,
-- crush, gemini, opencode, pi, vibe).

-- Antigravity CLI (agy)
rex.set("resume.trust.agy", {
	command = { "agy", { "--resume", "--conversation", "-r" }, rex.match.uuid },
	except = {
		"acp",
		"agent",
		"agents",
		"agentview",
		"changelog",
		"conversations",
		"help",
		"install",
		"login",
		"logout",
		"mcp",
		"mic-serve",
		"models",
		"plugin",
		"plugins",
	},
	flags = {
		["--model"] = { "keep", values = 1 },
		["--effort"] = { "keep", values = 1 },
		["--mode"] = { "keep", values = 1 },
		["--agent"] = { "keep", values = 1 },
		["--project"] = { "keep", values = 1 },
		["--add-dir"] = { "keep", values = 1 },
		["--settings"] = { "keep", values = 1 },
		["--log-file"] = { "keep", values = 1 },
		["--sandbox"] = "keep",
		["--dangerously-skip-permissions"] = "keep",
		["--remote-control"] = "keep",
		["--remote-agent"] = "keep",
		["--no-server"] = "keep",
		["--server"] = "keep",
		["--continue"] = "drop",
		["-c"] = "drop",
		["--resume"] = { "drop", values = "optional" },
		["--conversation"] = { "drop", values = "optional" },
		["-r"] = { "drop", values = "optional" },
		["--prompt-interactive"] = { "drop", values = 1 },
		["-i"] = { "drop", values = 1 },
		["--new-project"] = "drop",
	},
})

-- oh-my-pi (omp)
rex.set("resume.trust.omp", {
	command = { "omp", { "--session", "--resume", "-r" }, rex.match.uuid },
	flags = {
		["--model"] = { "keep", values = 1 },
		["--smol"] = { "keep", values = 1 },
		["--slow"] = { "keep", values = 1 },
		["--plan"] = { "keep", values = 1 },
		["--preset"] = { "keep", values = 1 },
		["--provider"] = { "keep", values = 1 },
		["--profile"] = { "keep", values = 1 },
		["--add-dir"] = { "keep", values = 1 },
		["--cwd"] = { "keep", values = 1 },
		["--config"] = { "keep", values = 1 },
		["--agent-name"] = { "keep", values = 1 },
		["--session-dir"] = { "keep", values = 1 },
		["--models"] = { "keep", values = 1 },
		["--prewalk"] = "keep",
		["--no-prewalk"] = "keep",
		["--prewalk-into"] = { "keep", values = 1 },
		["--plan-yolo"] = "keep",
		["--plan-yolo-into"] = { "keep", values = 1 },
		["--allow-home"] = "keep",
		["--no-tools"] = "keep",
		["--no-judge"] = "keep",
		["-c"] = "drop",
		["--continue"] = "drop",
		["-r"] = { "drop", values = "optional" },
		["--resume"] = { "drop", values = "optional" },
		["--session"] = { "drop", values = "optional" },
		["--restore"] = { "drop", values = 1 },
		["--fork"] = { "drop", values = 1 },
		["--session-id"] = { "drop", values = 1 },
	},
})

-- Harmless read-only system monitor auto-detected on restart
rex.set("resume.trust.htop", {
	command = { "htop" },
	detect = true,
})

-- Neovim OSC 7577 session restore constrained strictly to its session dir
rex.set("resume.trust.nvim", {
	command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/sessions") },
})
