-- Sane, non-conflicting macOS keybindings that complement Rex's built-in
-- defaults without stealing terminal Ctrl+* shortcuts.

-- Exclusive pane resize mode (Alt+Cmd+R, leaves Cmd+R for session.refresh)
rex.mode("resize", { exclusive = true })
rex.bind("alt+cmd+r", "client.mode.enter", { name = "resize" })

-- Fine resize (5%) with arrows or Vim keys
rex.bind("resize/left", "pane.resize", { direction = "left", amount = 5 })
rex.bind("resize/right", "pane.resize", { direction = "right", amount = 5 })
rex.bind("resize/up", "pane.resize", { direction = "up", amount = 5 })
rex.bind("resize/down", "pane.resize", { direction = "down", amount = 5 })
rex.bind("resize/h", "pane.resize", { direction = "left", amount = 5 })
rex.bind("resize/l", "pane.resize", { direction = "right", amount = 5 })
rex.bind("resize/k", "pane.resize", { direction = "up", amount = 5 })
rex.bind("resize/j", "pane.resize", { direction = "down", amount = 5 })

-- Coarse resize (15%) with Shift
rex.bind("resize/shift+left", "pane.resize", { direction = "left", amount = 15 })
rex.bind("resize/shift+right", "pane.resize", { direction = "right", amount = 15 })
rex.bind("resize/shift+up", "pane.resize", { direction = "up", amount = 15 })
rex.bind("resize/shift+down", "pane.resize", { direction = "down", amount = 15 })
rex.bind("resize/shift+h", "pane.resize", { direction = "left", amount = 15 })
rex.bind("resize/shift+l", "pane.resize", { direction = "right", amount = 15 })
rex.bind("resize/shift+k", "pane.resize", { direction = "up", amount = 15 })
rex.bind("resize/shift+j", "pane.resize", { direction = "down", amount = 15 })

-- Balance and exit resize mode (Escape also exits automatically)
rex.bind("resize/=", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/q", "client.mode.exit")

-- Unbound built-in Rex for Mac actions filled into clean slots
rex.bind("alt+cmd+=", "pane.balance")
rex.bind("alt+shift+cmd+n", "pane.new_floating")
rex.bind("alt+shift+cmd+r", "client.config.reload")
rex.bind("shift+cmd+.", "pane.view_activity")
rex.bind("ctrl+cmd+up", "session.previous")
rex.bind("ctrl+cmd+down", "session.next")

-- Custom workspace & workflow actions (defined in actions.lua)
rex.bind("alt+cmd+a", "agent_split")
rex.bind("alt+cmd+b", "file_browser_split")
rex.bind("alt+cmd+g", "worktree_session")
rex.bind("alt+cmd+k", "mise_task")
rex.bind("alt+cmd+o", "project_session")
rex.bind("alt+cmd+p", "open_port")
