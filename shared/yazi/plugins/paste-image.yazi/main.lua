--- @since 26.5.6

local function notify(content, level)
	ya.notify {
		title   = "Paste image",
		content = content,
		level   = level or "warn",
		timeout = 3,
	}
end

local get_cwd = ya.sync(function()
	return cx.active.current.cwd
end)

local function reveal(url)
	ya.emit("reveal", { tostring(url), raw = true })
end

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

local function entry()
	local cwd = get_cwd()
	if not (cwd.spec or cwd).is_regular then
		notify("Please paste into a local directory")
		return
	end

	local which, werr = Command("which"):arg("pngpaste"):output()
	if not which then
		notify("Failed to check pngpaste: " .. tostring(werr), "error")
		return
	end
	if not which.status.success then
		notify("pngpaste is not installed. Run: brew install pngpaste", "error")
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
		notify("Failed to run pngpaste: " .. tostring(oerr), "error")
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

	local default_name = saved.name or (stamp .. ".png")
	local default_stem = saved.stem or stamp
	local value, event = ya.input {
		pos = { "top-center", y = 2, w = 50 },
		title = "Rename image (.png)",
		value = default_stem,
		obscure = false,
	}

	if event ~= 1 then
		reveal(saved)
		return
	end

	local name = value or ""
	if name:match("^%s*$") then
		reveal(saved)
		return
	end

	local trimmed = name:match("^%s*(.-)%s*$") or ""
	if trimmed:lower() == ".png" then
		reveal(saved)
		return
	end

	if name:find("/", 1, true) or name:find("\0", 1, true) then
		notify("Invalid filename: '/' is not allowed", "error")
		reveal(saved)
		return
	end

	if name:lower():sub(-4) ~= ".png" then
		name = name .. ".png"
	end

	if name == default_name then
		reveal(saved)
		return
	end

	local target, terr = fs.unique("file", cwd:join(name))
	if not target then
		if is_writable_error(terr) then
			notify("Current directory is not writable: " .. tostring(terr), "error")
		else
			notify("Failed to rename image: " .. tostring(terr), "error")
		end
		reveal(saved)
		return
	end

	local ok, rerr = fs.rename(saved, target)
	if not ok then
		remove_placeholder(target)
		notify("Failed to rename image: " .. tostring(rerr), "error")
		reveal(saved)
		return
	end

	reveal(target)
end

return { entry = entry }
