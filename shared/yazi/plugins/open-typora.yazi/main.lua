--- @since 26.1.22
--- @sync entry

local function notify(content, level)
	ya.notify {
		title   = "Typora",
		content = content,
		level   = level or "warn",
		timeout = 3,
	}
end

local function open_typora(path)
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

local function is_local(url)
	local spec = url.spec or url.scheme
	-- Older Yazi builds may return nil or raise on unknown fields.
	local ok, value = pcall(function() return spec.is_local end)
	if ok and value ~= nil then
		return value
	end
	return spec.is_virtual == false
end

local function entry()
	local h = cx.active.current.hovered
	if not h then
		notify("No file hovered")
	elseif not is_local(h.url) then
		notify("Only local files are supported")
	else
		ya.async(open_typora, tostring(h.path))
	end
end

return { entry = entry }
