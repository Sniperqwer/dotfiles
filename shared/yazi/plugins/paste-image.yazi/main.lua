--- @since 26.5.6

local function notify(content, level)
	ya.notify {
		title   = "Paste image",
		content = content,
		level   = level or "warn",
		timeout = 3,
	}
end

local get_context = ya.sync(function()
	return cx.active.id.value, cx.active.current.cwd
end)

local same_context = ya.sync(function(_, tab, cwd)
	return cx.active.id.value == tab
		and tostring(cx.active.current.cwd) == cwd
		and tostring(cx.layer) == "mgr"
		and tostring(cx.active.mode) == "normal"
end)

local function reveal_if_here(tab, cwd, url)
	if same_context(tab, cwd) then
		ya.emit("reveal", { tostring(url), raw = true })
	else
		notify("Image saved to " .. tostring(url), "info")
	end
end

local try_lock = ya.sync(function(state)
	if state.busy then
		return false
	end
	state.busy = true
	return true
end)

local unlock = ya.sync(function(state)
	state.busy = false
end)

local function is_writable_error(err)
	return err
		and (err.code == 13
			or err.code == 30
			or err.kind == "PermissionDenied"
			or err.kind == "ReadOnlyFilesystem")
end

local function remove_placeholder(url)
	local ok, err = fs.remove("file", url)
	if ok or (err and (err.code == 2 or err.kind == "NotFound")) then
		return true
	end
	notify("Failed to remove temporary file " .. tostring(url) .. ": " .. tostring(err), "error")
	return false
end

local function trim_name(name)
	-- Match U+3000 explicitly because Lua's %s checks individual bytes.
	local fullwidth = "\227\128\128"
	while true do
		local before = name
		name = name:gsub("^%s+", ""):gsub("%s+$", "")
		if name:sub(1, 3) == fullwidth then
			name = name:sub(4)
		end
		if #name >= 3 and name:sub(-3) == fullwidth then
			name = name:sub(1, -4)
		end
		if name == before then
			return name
		end
	end
end

local function run()
	local tab, cwd = get_context()
	local dir = tostring(cwd)

	if not (cwd.spec or cwd).is_regular then
		notify("Please paste into a local directory")
		return
	end

	local stamp = os.date("%Y%m%d-%H%M%S")
	local saved, uerr = fs.unique("file", cwd:join(stamp .. ".png"))
	if not saved then
		if is_writable_error(uerr) then
			notify("Current directory is not writable: " .. tostring(uerr), "error")
		else
			notify("Failed to create image file: " .. tostring(uerr), "error")
		end
		return
	end

	local out, oerr = Command("pngpaste"):arg(tostring(saved)):output()
	if not out then
		remove_placeholder(saved)
		local reason = tostring(oerr)
		local lower = reason:lower()
		if lower:find("no such file", 1, true) or lower:find("not found", 1, true) then
			notify("pngpaste is not installed. Run: brew install pngpaste", "error")
		else
			notify("Failed to run pngpaste: " .. reason, "error")
		end
		return
	end
	if not out.status.success then
		remove_placeholder(saved)
		local stderr = (out.stderr or ""):gsub("%s+$", "")
		if stderr:lower():find("no image", 1, true) then
			notify("No image in clipboard")
		else
			local reason = stderr ~= "" and stderr or ("exit " .. tostring(out.status.code))
			notify("Failed to save image: " .. reason, "error")
		end
		return
	end

	-- Skip the prompt if the user switched tabs, directories, or modes during the save.
	if not same_context(tab, dir) then
		notify("Image saved to " .. tostring(saved), "info")
		return
	end

	local default_name = saved.name or (stamp .. ".png")
	local default_stem = saved.stem or stamp
	local value, event = ya.input {
		pos = { "top-center", y = 2, w = 50 },
		title = "Rename image (.png)",
		value = default_stem,
		obscure = false,
	}

	if event ~= 1 then
		reveal_if_here(tab, dir, saved)
		return
	end

	local name = trim_name(value or "")
	if name == "" or name == "." or name == ".." or name:lower() == ".png" then
		reveal_if_here(tab, dir, saved)
		return
	end

	if name:find("/", 1, true) or name:find("\0", 1, true) then
		notify("Invalid filename: '/' and NUL are not allowed", "error")
		reveal_if_here(tab, dir, saved)
		return
	end

	if name:lower():sub(-4) ~= ".png" then
		name = name .. ".png"
	end

	if name == default_name then
		reveal_if_here(tab, dir, saved)
		return
	end

	local target, terr = fs.unique("file", cwd:join(name))
	if not target then
		if is_writable_error(terr) then
			notify("Current directory is not writable: " .. tostring(terr), "error")
		else
			notify("Failed to rename image: " .. tostring(terr), "error")
		end
		reveal_if_here(tab, dir, saved)
		return
	end

	local ok, rerr = fs.rename(saved, target)
	if not ok then
		-- Keep the saved image and remove only the placeholder from fs.unique.
		remove_placeholder(target)
		notify("Failed to rename image: " .. tostring(rerr), "error")
		reveal_if_here(tab, dir, saved)
		return
	end

	reveal_if_here(tab, dir, target)
end

local function entry()
	if not try_lock() then
		return
	end
	local ok, err = pcall(run)
	unlock()
	if not ok then
		notify("Paste image failed: " .. tostring(err), "error")
	end
end

return { entry = entry }
