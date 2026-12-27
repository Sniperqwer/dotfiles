--- @since 26.1.22

local function notify(content, level)
	ya.notify {
		title   = "Typora",
		content = content,
		level   = level or "warn",
		timeout = 3,
	}
end

local hovered_path = ya.sync(function()
	local h = cx.active.current.hovered
	if not h then
		notify("No file hovered")
	elseif h.url.scheme.is_virtual then
		notify("Only local files are supported")
	else
		return tostring(h.path)
	end
end)

local function entry()
	local path = hovered_path()
	if not path then
		return
	end

	local lower = path:lower()
	if not (lower:match("%.md$") or lower:match("%.markdown$")) then
		notify("Not a markdown file")
		return
	end

	local status, err = Command("open"):arg({ "-a", "Typora", path }):status()
	if not status then
		notify("Failed to launch Typora: " .. tostring(err), "error")
	elseif not status.success then
		notify("Failed to open file in Typora", "error")
	end
end

return { entry = entry }
