--- @since 26.1.22
--- @sync entry

local function notify(content, level)
	ya.notify {
		title   = "Copy content",
		content = content,
		level   = level or "warn",
		timeout = 3,
	}
end

local TEXT_EXT = {
	md=1, markdown=1, txt=1, log=1, conf=1, cfg=1, ini=1, env=1,
	toml=1, yaml=1, yml=1, json=1, jsonl=1, ndjson=1, xml=1, csv=1, tsv=1,
	lua=1, py=1, ipynb=1, js=1, mjs=1, cjs=1, ts=1, tsx=1, jsx=1,
	sh=1, zsh=1, bash=1, fish=1, ps1=1,
	go=1, rs=1, c=1, h=1, cpp=1, hpp=1, cc=1, hh=1,
	java=1, kt=1, swift=1, rb=1, php=1, sql=1,
	html=1, htm=1, css=1, scss=1, sass=1, vim=1, el=1, rst=1, tex=1, bib=1,
}

local TEXT_BASENAME = {
	gitignore=1, gitconfig=1, gitattributes=1,
	[".gitignore"]=1, [".gitconfig"]=1, [".gitattributes"]=1,
	dockerfile=1, makefile=1, rakefile=1, gemfile=1,
	[".env"]=1, [".bashrc"]=1, [".zshrc"]=1, [".profile"]=1,
}

local IMG_CLASS = {
	png  = "«class PNGf»",
	jpg  = "JPEG picture",
	jpeg = "JPEG picture",
	gif  = "GIF picture",
	tif  = "TIFF picture",
	tiff = "TIFF picture",
}

local function basename_and_ext(path)
	local base = path:match("([^/]+)$") or path
	local lower = base:lower()
	local ext = lower:match("%.([^.]+)$")
	return lower, ext
end

local function as_str(s)
	return '"' .. s:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
end

local function copy(path, mime)
	local base, ext = basename_and_ext(path)
	local is_text = (ext and TEXT_EXT[ext]) or TEXT_BASENAME[base]

	-- A leading dot alone (e.g. .editorconfig) doesn't give a file an extension.
	if not is_text and not IMG_CLASS[ext] and (not ext or base == "." .. ext) then
		if mime == "" then
			notify("File type unavailable, try again shortly")
			return
		end
		is_text = mime:match("^text/") or mime == "application/json" or mime == "application/xml"
		if not is_text then
			notify("Unsupported file type: " .. mime)
			return
		end
	end

	local cmd
	if is_text then
		cmd = Command("sh"):arg({ "-c", 'pbcopy < "$1"', "sh", path })
	elseif ext and IMG_CLASS[ext] then
		local script = string.format(
			'set the clipboard to (read (POSIX file %s) as %s)',
			as_str(path), IMG_CLASS[ext]
		)
		cmd = Command("osascript"):arg({ "-e", script })
	else
		notify("Unsupported extension: " .. (ext or "(none)"))
		return
	end

	local status, err = cmd:status()
	if not status then
		notify("Failed to copy: " .. tostring(err), "error")
	elseif not status.success then
		notify("Failed to copy " .. base, "error")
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
	elseif h.cha.is_dir then
		notify("Cannot copy a directory")
	else
		ya.async(copy, tostring(h.path), h:mime() or "")
	end
end

return { entry = entry }
