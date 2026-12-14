-- Rex config. Apply with `rex config reload` or ctrl+a shift+r.
-- App settings (theme, font, padding) live in scripts/apply-settings.lua.
-- Pi and Claude Code resume after a restart through Rex's built-in rules.
require("keys")
require("scrollback")
require("copymode")
require("nav")
require("sesh")
require("workmux")
-- Last, so it copies every module's ctrl+a bindings (copymode.lua).
require("copymode").mirror_prefix()
