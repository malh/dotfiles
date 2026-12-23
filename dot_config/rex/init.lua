-- Rex configuration entry point.
-- Managed globally in ~/.config/rex (synced via chezmoi).
-- Validate: rex config check
-- Reload:   rex config reload

require("resume")
require("actions")
require("keys")

-- Optional untracked machine-local overrides (e.g. ~/.config/rex/local.lua)
local ok, err = pcall(require, "local")
if not ok and not tostring(err):find("module 'local' not found", 1, true) then
	rex.log("warn", "failed to load local.lua: " .. tostring(err))
end
