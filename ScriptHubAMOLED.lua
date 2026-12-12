--[[
	==================================================================
	AMOLED SCRIPT HUB
	==================================================================
	providers : ScriptBlox | RobloxScripts | RoScripts | RScripts | HaxHell
	tabs      : Public | Saved
	filter    : All | Keyless | Key required
	actions   : Run | Safe Run | Copy | Save | Join | Delete

	COPY: copies the raw script source into the clipboard.
	Never a loadstring wrapper.
	==================================================================
]]

local HUB_VERSION = "1.6.2"
local DEFAULT_RS_KEY = "rsc_live_PEB0V6LNnWjWfK0UXgtPoM7-JLgE1ffn"

local Players         = game:GetService("Players")
local UIS             = game:GetService("UserInputService")
local HttpService     = game:GetService("HttpService")
local TweenService    = game:GetService("TweenService")
local CoreGui         = game:GetService("CoreGui")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer  = Players.LocalPlayer
local HTTP_REQUEST = request or http_request or (syn and syn.request) or (fluxus and fluxus.request) or (http and http.request)

local C = {
	base    = Color3.fromRGB(0, 0, 0),
	panel   = Color3.fromRGB(6, 6, 8),
	card    = Color3.fromRGB(11, 11, 14),
	cardOn  = Color3.fromRGB(19, 19, 24),
	line    = Color3.fromRGB(28, 28, 34),
	text    = Color3.fromRGB(244, 244, 248),
	dim     = Color3.fromRGB(132, 132, 145),
	faint   = Color3.fromRGB(84, 84, 96),
	accent  = Color3.fromRGB(139, 92, 246),
	good    = Color3.fromRGB(52, 211, 153),
	warn    = Color3.fromRGB(251, 191, 36),
	bad     = Color3.fromRGB(244, 63, 94),
}

local FONT   = Enum.Font.GothamMedium
local FONT_B = Enum.Font.GothamBold

--------------------------------------------------------------------
-- tiny ui helpers
--------------------------------------------------------------------
local function versionNumber(text)
	local major, minor, patch = tostring(text or ""):match("(%d+)%.(%d+)%.(%d+)")
	if not major then
		return 0
	end
	return tonumber(major) * 100000 + tonumber(minor) * 1000 + tonumber(patch)
end

local function clamp(value, minimum, maximum)
	value = tonumber(value) or 0
	if value < minimum then
		return minimum
	elseif value > maximum then
		return maximum
	end
	return value
end

local function mk(class, props)
	local inst = Instance.new(class)
	local parent = nil
	if props then
		for key, value in pairs(props) do
			if key == "Parent" then
				parent = value
			else
				inst[key] = value
			end
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(inst, radius)
	return mk("UICorner", { Parent = inst, CornerRadius = UDim.new(0, radius or 8) })
end

local function stroke(inst, color, thickness, transparency)
	return mk("UIStroke", {
		Parent = inst,
		Color = color or C.line,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function pad(inst, all, right, bottom, left)
	return mk("UIPadding", {
		Parent = inst,
		PaddingTop = UDim.new(0, all or 0),
		PaddingRight = UDim.new(0, right or all or 0),
		PaddingBottom = UDim.new(0, bottom or all or 0),
		PaddingLeft = UDim.new(0, left or right or all or 0),
	})
end

local function label(parent, text, size, position, color, font, textSize, align)
	return mk("TextLabel", {
		Parent = parent,
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color or C.text,
		Font = font or FONT,
		TextSize = textSize or 13,
		TextXAlignment = align or Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		RichText = false,
	})
end

local function tween(inst, time, props, style)
	local info = TweenInfo.new(time or 0.12, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local t = TweenService:Create(inst, info, props)
	t:Play()
	return t
end

local function makeButton(parent, text, size, position, bg, fg, callback, radius, textSize)
	local button = mk("TextButton", {
		Parent = parent,
		Size = size,
		Position = position,
		BackgroundColor3 = bg,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = text,
		Font = FONT,
		TextSize = textSize or 12,
		TextColor3 = fg or C.text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ClipsDescendants = true,
	})
	corner(button, radius or 8)
	button.MouseEnter:Connect(function()
		tween(button, 0.12, { BackgroundColor3 = bg:Lerp(Color3.new(1, 1, 1), 0.08) })
	end)
	button.MouseLeave:Connect(function()
		tween(button, 0.12, { BackgroundColor3 = bg })
	end)
	if callback then
		button.MouseButton1Click:Connect(callback)
	end
	return button
end

--------------------------------------------------------------------
-- http / json / clipboard
--------------------------------------------------------------------
local function httpGet(url, headers)
	if HTTP_REQUEST then
		local ok, res = pcall(HTTP_REQUEST, { Url = url, Method = "GET", Headers = headers or {} })
		if ok and type(res) == "table" and type(res.Body) == "string" and res.Body ~= "" then
			return res.Body, tonumber(res.StatusCode) or 200
		end
	end
	local ok, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if ok and type(body) == "string" and body ~= "" then
		return body, 200
	end
	return nil, 0
end

local function jsonDecode(body)
	local ok, data = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if ok and type(data) == "table" then
		return data
	end
	return nil
end

local function setClipboard(text)
	local fn = setclipboard or toclipboard or (clipboard and clipboard.set)
	if type(fn) == "function" then
		local ok = pcall(fn, text)
		if ok then
			return true
		end
	end
	return false
end

local function hash(str)
	local h = 5381
	for i = 1, #str do
		h = (h * 33 + string.byte(str, i)) % 4294967296
	end
	return string.format("%08x", h)
end

local function clip(str, max)
	str = tostring(str or "")
	if #str > max then
		return str:sub(1, max - 1) .. "..."
	end
	return str
end

local function hasText(value)
	return type(value) == "string" and value:find("%S") ~= nil
end

local function absoluteImage(value, base)
	if not hasText(value) then
		return nil
	end
	if value:match("^https?://") or value:match("^rbxasset") or value:match("^rbxthumb") then
		return value
	end
	if value:match("^/") and hasText(base) then
		return base .. value
	end
	return nil
end

-- returns the raw script URL carried by an entry, if any
local function loaderURL(value)
	if not hasText(value) then
		return nil
	end
	local trimmed = value:gsub("^%s+", ""):gsub("%s+$", "")
	if trimmed:match("^https?://%S+$") then
		return trimmed
	end
	local pattern = "^loadstring%s*%(%s*game%s*:%s*HttpGet%s*%(%s*[\"']([^\"']+)[\"']%s*%)%s*%)"
	local url = trimmed:match(pattern)
	if url and url:match("^https?://") then
		return url
	end
	url = trimmed:match("^game%s*:%s*HttpGet%s*%(%s*[\"']([^\"']+)[\"']%s*%)")
	if url and url:match("^https?://") then
		return url
	end
	return nil
end

--------------------------------------------------------------------
-- state
--------------------------------------------------------------------
local ENGINE_ORDER = { "ScriptBlox", "RobloxScripts", "RoScripts", "RScripts", "HaxHell" }

local hub = {
	engine = "ScriptBlox",
	tab = "public",
	filter = "all",
	filters = { "all", "keyless", "key" },
	query = "",
	filterText = "",
	page = 1,
	pages = 1,
	rows = {},
	token = 0,
	busy = false,
	rsKey = DEFAULT_RS_KEY,
	saved = {},
	savedOrder = {},
}

local notify = function() end

--------------------------------------------------------------------
-- storage
--------------------------------------------------------------------
local ROOT      = "AMOLEDHub"
local SAVED_DIR = ROOT .. "/saved"
local IMG_DIR   = ROOT .. "/images"
local INDEX     = SAVED_DIR .. "/index.json"
local FILES_OK  = type(writefile) == "function" and type(readfile) == "function"

local function ensureDir(path)
	if type(isfolder) ~= "function" or type(makefolder) ~= "function" then
		return false
	end
	local ok, exists = pcall(isfolder, path)
	if ok and exists then
		return true
	end
	local okMake = pcall(makefolder, path)
	return okMake
end

--------------------------------------------------------------------
-- providers
--------------------------------------------------------------------
local function urlencode(value)
	return HttpService:UrlEncode(tostring(value or ""))
end

local function newRow(t)
	t = t or {}
	return {
		id          = t.id or (tostring(t.provider) .. ":" .. tostring(t.title)),
		title       = clip(t.title or "Untitled", 92),
		description = t.description,
		author      = t.author or "unknown",
		verified    = t.verified == true,
		gameName    = t.gameName,
		placeId     = t.placeId,
		imageUrl    = t.imageUrl,
		source      = t.source,
		key         = t.key == true,
		paid        = t.paid == true,
		mobile      = t.mobile ~= false,
		universal   = t.universal == true,
		views       = t.views,
		provider    = t.provider,
		savedPath   = t.savedPath,
		saved       = t.saved,
	}
end

local function firstGame(entry)
	local node = entry.game or entry.place or (entry.games and entry.games[1])
	if type(node) ~= "table" then
		return nil, nil
	end
	local name = node.name or node.title or node.displayName
	local place = tonumber(node.placeId or node.gameId or node.place_id or node.universeId)
	if place and place > 0 then
		return name, tostring(math.floor(place))
	end
	return name, nil
end

local function firstAuthor(entry)
	local fields = { "creator", "author", "owner", "user", "uploader" }
	for _, field in ipairs(fields) do
		local who = entry[field]
		if type(who) == "table" then
			local name = who.username or who.name or who.displayName
			if hasText(name) then
				return name, who.isVerified == true or who.verified == true or who.isScripterVerified == true
			end
		elseif hasText(who) then
			return who, false
		end
	end
	if hasText(entry.authorName) then
		return entry.authorName, entry.verified == true
	end
	return "unknown", false
end

local function listOf(data, keys)
	if type(data) ~= "table" then
		return {}
	end
	for _, key in ipairs(keys) do
		local value = data[key]
		if type(value) == "table" then
			if value[1] ~= nil then
				return value
			end
			if type(value.scripts) == "table" and value.scripts[1] ~= nil then
				return value.scripts
			end
		end
	end
	if data[1] ~= nil then
		return data
	end
	return {}
end

local PROVIDERS = {}

PROVIDERS.ScriptBlox = {
	label = "ScriptBlox",
	site = "https://scriptblox.com/script/",
	headers = function()
		return { ["User-Agent"] = "Roblox/WinInet", ["Accept"] = "application/json" }
	end,
	url = function(query, page, filter)
		local url
		if query ~= "" then
			url = string.format("https://scriptblox.com/api/script/search?q=%s&page=%d&max=20&sortBy=accuracy&order=desc", urlencode(query), page)
		else
			url = string.format("https://scriptblox.com/api/script/fetch?page=%d&max=20&sortBy=updatedAt&order=desc", page)
		end
		if filter == "keyless" then
			url = url .. "&key=0"
		elseif filter == "key" then
			url = url .. "&key=1"
		end
		return url
	end,
	parse = function(data, page)
		local root = data.result or data
		local list = listOf(root, { "scripts" })
		local rows = {}
		for _, entry in ipairs(list) do
			local gameName, placeId = firstGame(entry)
			local author, verified = firstAuthor(entry)
			rows[#rows + 1] = newRow({
				id = "sb:" .. tostring(entry._id or entry.id or entry.slug or entry.title),
				title = entry.title,
				description = entry.description,
				author = author,
				verified = verified or entry.verified == true,
				gameName = gameName,
				placeId = placeId,
				imageUrl = absoluteImage(entry.image or entry.imageUrl or entry.thumbnail, "https://scriptblox.com"),
				source = entry.script or entry.rawScript or entry.scriptUrl or entry.raw,
				key = entry.key == true or entry.isKeySystem == true,
				paid = entry.isPaid == true or entry.scriptType == "paid",
				mobile = entry.isMobileReady,
				universal = entry.isUniversal == true or entry.universal == true,
				views = entry.views or entry.viewsCount,
				provider = "ScriptBlox",
			})
		end
		local pages = tonumber(root.totalPages or root.pages or root.total_pages)
		if not pages then
			local nextPage = tonumber(root.nextPage)
			pages = nextPage and math.max(nextPage - 1, page) or page
		end
		return rows, pages
	end,
}

PROVIDERS.RobloxScripts = {
	label = "RobloxScripts",
	site = "https://robloxscripts.com/script/",
	headers = function()
		return { ["Accept"] = "application/json" }
	end,
	url = function(query, page, filter)
		page = math.min(page, 200)
		local url = string.format("https://robloxscripts.com/api/v1/scripts?page=%d&limit=24&sort=newest", page)
		if query ~= "" then
			url = url .. "&q=" .. urlencode(clip(query, 100))
		end
		if filter == "key" then
			url = url .. "&access=key"
		end
		return url
	end,
	parse = function(data, page)
		local list = listOf(data, { "data", "scripts", "results" })
		local rows = {}
		for _, entry in ipairs(list) do
			local gameName, placeId = firstGame(entry)
			local author, verified = firstAuthor(entry)
			local base = {
				description = entry.description,
				author = author,
				verified = verified,
				gameName = gameName,
				placeId = placeId,
				imageUrl = absoluteImage(entry.image or entry.imageUrl or entry.thumbnail, "https://robloxscripts.com"),
				key = entry.key == true or entry.keySystem == true or entry.isKeySystem == true,
				paid = entry.paid == true or entry.isPaid == true or (hasText(entry.accessType) and entry.accessType ~= "free"),
				mobile = entry.isMobileReady,
				universal = entry.universal == true or entry.isUniversal == true,
				provider = "RobloxScripts",
			}
			if type(entry.variants) == "table" and entry.variants[1] ~= nil then
				for index, variant in ipairs(entry.variants) do
					local copy = {}
					for key, value in pairs(base) do
						copy[key] = value
					end
					copy.title = tostring(entry.title or "Script") .. " . " .. tostring(variant.name or ("variant " .. index))
					copy.id = "rbs:" .. tostring(entry.id or entry.slug or entry.title) .. ":" .. index
					copy.source = variant.rawScriptUrl or variant.rawScript or variant.script or variant.raw
					rows[#rows + 1] = newRow(copy)
				end
			else
				base.title = entry.title or entry.name
				base.id = "rbs:" .. tostring(entry.id or entry.slug or entry.title)
				base.source = entry.rawScriptUrl or entry.script or entry.raw or entry.scriptUrl
				rows[#rows + 1] = newRow(base)
			end
		end
		local pag = data.pagination or data.meta or {}
		local pages = tonumber(pag.pages or pag.totalPages or pag.total_pages or pag.last_page) or page
		return rows, pages
	end,
}

PROVIDERS.RoScripts = {
	label = "RoScripts",
	site = "https://roscripts.io/s/",
	headers = function()
		return { ["Accept"] = "application/json" }
	end,
	url = function(query, page, filter)
		local url
		if query ~= "" then
			url = string.format("https://api.roscripts.io/v1/scripts/search?q=%s&page=%d&max=20&sortBy=accuracy&order=desc", urlencode(query), page)
		else
			url = string.format("https://api.roscripts.io/v1/scripts?page=%d&max=20&sortBy=updatedAt&order=desc", page)
		end
		if filter == "keyless" then
			url = url .. "&key=0"
		elseif filter == "key" then
			url = url .. "&key=1"
		end
		return url
	end,
	parse = function(data, page)
		local list = listOf(data, { "data", "scripts", "results", "result" })
		local rows = {}
		if #list == 0 and type(data.result) == "table" and type(data.result.scripts) == "table" then
			list = data.result.scripts
		end
		for _, entry in ipairs(list) do
			local gameName, placeId = firstGame(entry)
			local author, verified = firstAuthor(entry)
			rows[#rows + 1] = newRow({
				id = "ro:" .. tostring(entry.id or entry.slug or entry.title),
				title = entry.title or entry.name,
				description = entry.description,
				author = author,
				verified = verified,
				gameName = gameName,
				placeId = placeId,
				imageUrl = absoluteImage(entry.image or entry.imageUrl or entry.thumbnail, "https://roscripts.io"),
				source = entry.loadstring or entry.rawUrl or entry.script or entry.raw,
				key = entry.key == true or entry.keySystem == true or entry.isKeySystem == true,
				paid = entry.paid == true or entry.isPaid == true or (hasText(entry.scriptType) and entry.scriptType == "paid"),
				universal = entry.universal == true or entry.isUniversal == true,
				verified = verified or entry.verified == true,
				views = entry.views or entry.viewsTotal,
				provider = "RoScripts",
			})
		end
		local pag = data.pagination or data.meta or {}
		local pages = tonumber(pag.pages or pag.totalPages or pag.total_pages or pag.lastPage) or page
		return rows, pages
	end,
}

PROVIDERS.RScripts = {
	label = "RScripts",
	site = "https://rscripts.net/script/",
	headers = function(state)
		local h = {
			["Accept"] = "application/json",
			["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
			["Referer"] = "https://rscripts.net/",
			["Origin"] = "https://rscripts.net",
		}
		if HTTP_REQUEST and hasText(state.rsKey) then
			h["Authorization"] = "Bearer " .. state.rsKey
		end
		return h
	end,
	url = function(query, page, filter, state)
		if HTTP_REQUEST and hasText(state.rsKey) then
			page = math.min(page, 200)
			local url = string.format("https://api.rscripts.net/v1/scripts?page=%d&limit=20&sort=newest", page)
			if filter == "keyless" then
				url = url .. "&noKeySystem=true"
			end
			if query ~= "" then
				url = url .. "&q=" .. urlencode(clip(query, 100))
			end
			return url
		end
		local url = string.format("https://rscripts.net/api/v2/scripts?page=%d&orderBy=date&sort=desc", page)
		if query ~= "" then
			url = url .. "&q=" .. urlencode(clip(query, 100))
		end
		return url
	end,
	fallback = function(query, page)
		local url = string.format("https://rscripts.net/api/v2/scripts?page=%d&orderBy=date&sort=desc", page)
		if query ~= "" then
			url = url .. "&q=" .. urlencode(clip(query, 100))
		end
		return url
	end,
	fallbackHeaders = function()
		return {
			["Accept"] = "application/json",
			["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
			["Referer"] = "https://rscripts.net/",
		}
	end,
	parse = function(data, page)
		local root = data.data or data
		local list = root
		if type(root) == "table" and type(root.scripts) == "table" and root.scripts[1] ~= nil then
			list = root.scripts
		elseif type(root) == "table" and type(root.item) == "table" then
			list = root.item
		end
		if type(list) ~= "table" then
			list = {}
		end
		if list[1] == nil and (list.title or list.id) then
			list = { list }
		end
		local rows = {}
		for _, entry in ipairs(list) do
			local gameName, placeId = firstGame(entry)
			local author, verified = firstAuthor(entry)
			local mobileFlag = entry.mobileReady
			if mobileFlag == nil then
				mobileFlag = entry.isMobileReady
			end
			rows[#rows + 1] = newRow({
				id = "rs:" .. tostring(entry._id or entry.id or entry.slug or entry.title),
				title = entry.title or entry.name,
				description = entry.description,
				author = author,
				verified = verified,
				gameName = gameName,
				placeId = placeId,
				imageUrl = absoluteImage(entry.imageUrl or entry.image or entry.thumbnail, "https://rscripts.net"),
				source = entry.rawScript or entry.scriptLink or entry.raw or entry.script,
				key = entry.keySystem == true or entry.isKeySystem == true or entry.key == true,
				paid = entry.isPaid == true or entry.paid == true,
				mobile = mobileFlag,
				universal = entry.universal == true or entry.isUniversal == true,
				views = entry.views,
				provider = "RScripts",
			})
		end
		local meta = data.meta or {}
		local pages = page
		local candidates = {
			{ meta.totalPages },
			{ data.info and data.info.maxPages },
			{ data.info and data.info.totalPages },
			{ meta.pagination and meta.pagination.scripts and meta.pagination.scripts.totalPages },
			{ data.pagination and (data.pagination.totalPages or data.pagination.pages) },
		}
		for _, slot in ipairs(candidates) do
			if tonumber(slot[1]) then
				pages = tonumber(slot[1])
				break
			end
		end
		return rows, pages
	end,
}

PROVIDERS.HaxHell = {
	label = "HaxHell",
	site = "https://haxhell.com/scripts/",
	headers = function()
		return { ["Accept"] = "application/json" }
	end,
	url = function(query, page, filter)
		local url
		if query ~= "" then
			url = string.format("https://haxhell.com/api/v1/search/scripts?q=%s&page=%d&limit=24&sort=latest", urlencode(query), page)
		else
			url = string.format("https://haxhell.com/api/v1/scripts?page=%d&limit=24&sort=latest", page)
		end
		if filter == "keyless" then
			url = url .. "&keySystem=false"
		elseif filter == "key" then
			url = url .. "&keySystem=true"
		end
		return url
	end,
	parse = function(data, page)
		local list = listOf(data, { "data", "scripts", "results" })
		local rows = {}
		for _, entry in ipairs(list) do
			local gameName, placeId = firstGame(entry)
			local author, verified = firstAuthor(entry)
			local links = type(entry.links) == "table" and entry.links or {}
			local source_ = type(entry.source) == "table" and entry.source or {}
			local flags = type(entry.flags) == "table" and entry.flags or {}
			local media = type(entry.media) == "table" and entry.media or {}
			local stats = type(entry.stats) == "table" and entry.stats or {}
			rows[#rows + 1] = newRow({
				id = "hx:" .. tostring(entry.id or entry.slug or entry.title),
				title = entry.title or entry.name,
				description = entry.description,
				author = author,
				verified = verified,
				gameName = gameName,
				placeId = placeId,
				imageUrl = absoluteImage(entry.image or media.thumbnailUrl or entry.thumbnailUrl, "https://haxhell.com"),
				source = links.raw or source_.rawUrl or source_.code or entry.rawScriptUrl or entry.script,
				key = flags.keySystem == true or entry.keySystem == true or entry.isKeySystem == true,
				paid = flags.isPaid == true or entry.paid == true or entry.isPaid == true,
				verified = verified or flags.verified == true,
				mobile = flags.mobileSupported ~= false and entry.isMobileReady,
				views = stats.views or entry.views,
				universal = entry.universal == true,
				provider = "HaxHell",
			})
		end
		local pag = data.pagination or data.meta or {}
		local pages = tonumber(pag.pages or pag.totalPages or pag.total_pages)
		if not pages then
			pages = pag.hasMore and (page + 1) or page
		end
		return rows, pages
	end,
}

--------------------------------------------------------------------
-- interface
--------------------------------------------------------------------
local render, fetchPage, setTab, openKeyPrompt, showSource

local function viewport()
	local camera = workspace.CurrentCamera
	return camera and camera.ViewportSize or Vector2.new(1280, 720)
end

local gui = mk("ScreenGui", {
	Name = "AMOLEDHub",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999999,
})

do
	local host = CoreGui
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			host = hui
		end
	end
	local ok = pcall(function()
		gui.Parent = host
	end)
	if not ok or not gui.Parent then
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
end

local main = mk("Frame", {
	Parent = gui,
	Name = "Main",
	BackgroundColor3 = C.base,
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = false,
})
corner(main, 16)
stroke(main, C.line, 1, 0.2)

local function sizeMain()
	local v = viewport()
	local w = clamp(v.X - 40, 280, 560)
	local h = clamp(v.Y - 56, 330, 500)
	main.Size = UDim2.fromOffset(w, h)
	main.Position = UDim2.fromOffset(math.floor((v.X - w) / 2), math.floor((v.Y - h) / 2))
end
sizeMain()

--------------------------------------------------------------------
-- header
--------------------------------------------------------------------
local header = mk("Frame", {
	Parent = main,
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
})
corner(header, 16)
mk("Frame", {
	Parent = header,
	Size = UDim2.new(1, 0, 0, 1),
	Position = UDim2.new(0, 0, 1, -1),
	BackgroundColor3 = C.line,
	BorderSizePixel = 0,
})

local accentDot = mk("Frame", {
	Parent = header,
	Size = UDim2.fromOffset(6, 6),
	Position = UDim2.fromOffset(18, 19),
	BackgroundColor3 = C.accent,
	BorderSizePixel = 0,
})
corner(accentDot, 3)

label(header, "SCRIPT HUB", UDim2.fromOffset(200, 44), UDim2.fromOffset(32, 0), C.text, FONT_B, 14)
label(header, "v" .. HUB_VERSION, UDim2.fromOffset(60, 44), UDim2.fromOffset(124, 0), C.faint, FONT, 10)

local closeButton = makeButton(header, "X", UDim2.fromOffset(28, 26), UDim2.new(1, -40, 0, 9), C.cardOn, C.dim, function()
	gui:Destroy()
end, 8, 13)

local keyButton = makeButton(header, "KEY", UDim2.fromOffset(32, 26), UDim2.new(1, -76, 0, 9), C.cardOn, C.dim, function()
	openKeyPrompt()
end, 8, 11)

local providerButton = makeButton(header, "ScriptBlox  v", UDim2.fromOffset(126, 26), UDim2.new(1, -248, 0, 9), C.cardOn, C.text, function()
	local menu = header.Parent and main:FindFirstChild("EngineMenu")
	if menu then
		menu.Visible = not menu.Visible
	end
end, 8, 12)

-- engine dropdown
local engineMenu = mk("Frame", {
	Parent = main,
	Name = "EngineMenu",
	Size = UDim2.new(0, 126, 0, 0),
	Position = UDim2.new(1, -248, 0, 40),
	BackgroundColor3 = C.card,
	BorderSizePixel = 0,
	Visible = false,
	ClipsDescendants = true,
	ZIndex = 20,
	AutomaticSize = Enum.AutomaticSize.Y,
})
corner(engineMenu, 10)
stroke(engineMenu, C.line, 1, 0)
pad(engineMenu, 6)
mk("UIListLayout", {
	Parent = engineMenu,
	Padding = UDim.new(0, 2),
	SortOrder = Enum.SortOrder.LayoutOrder,
})

local engineEntries = {}
for index, name in ipairs(ENGINE_ORDER) do
	local entry = mk("TextButton", {
		Parent = engineMenu,
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = name,
		Font = FONT,
		TextSize = 12,
		TextColor3 = C.dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = index,
	})
	corner(entry, 7)
	pad(entry, 0, 0, 0, 10)
	entry.MouseEnter:Connect(function()
		tween(entry, 0.1, { BackgroundColor3 = C.cardOn, TextColor3 = C.text })
	end)
	entry.MouseLeave:Connect(function()
		if hub.engine ~= name then
			tween(entry, 0.1, { BackgroundColor3 = C.card, TextColor3 = C.dim })
		end
	end)
	entry.MouseButton1Click:Connect(function()
		hub.engine = name
		engineMenu.Visible = false
		for key, other in pairs(engineEntries) do
			other.TextColor3 = key == name and C.accent or C.dim
		end
		providerButton.Text = name .. "  v"
		if hub.tab ~= "public" then
			setTab("public")
		else
			hub.page = 1
			fetchPage()
		end
	end)
	engineEntries[name] = entry
end
engineEntries[hub.engine].TextColor3 = C.accent

--------------------------------------------------------------------
-- search row
--------------------------------------------------------------------
local searchRow = mk("Frame", {
	Parent = main,
	Size = UDim2.new(1, -28, 0, 34),
	Position = UDim2.fromOffset(14, 52),
	BackgroundColor3 = C.card,
	BorderSizePixel = 0,
})
corner(searchRow, 9)
stroke(searchRow, C.line, 1, 0.35)

local searchBox = mk("TextBox", {
	Parent = searchRow,
	Size = UDim2.new(1, -90, 1, 0),
	Position = UDim2.fromOffset(12, 0),
	BackgroundTransparency = 1,
	Text = "",
	PlaceholderText = "Search scripts...",
	PlaceholderColor3 = C.faint,
	Font = FONT,
	TextSize = 13,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	ClearTextOnFocus = false,
})
pcall(function()
	searchBox.TextEditable = true
end)

local function submitSearch()
	local text = (searchBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	hub.query = text
	hub.filterText = string.lower(text)
	hub.page = 1
	if hub.tab ~= "public" then
		setTab("public")
	else
		fetchPage()
	end
end

searchBox.FocusLost:Connect(function()
	submitSearch()
end)

-- live search: narrows what is already on screen on every keystroke,
-- and re-queries the provider once typing pauses (450 ms).
local searchToken = 0
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local raw = (searchBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	hub.filterText = string.lower(raw)
	searchToken = searchToken + 1
	local token = searchToken

	if hub.tab == "saved" then
		render()
		return
	end

	render()

	if #raw < 2 then
		if #raw == 0 and hub.query ~= "" then
			task.delay(0.45, function()
				if token ~= searchToken then
					return
				end
				hub.query = ""
				hub.page = 1
				fetchPage()
			end)
		end
		return
	end

	if hub.query == raw then
		return
	end

	task.delay(0.45, function()
		if token ~= searchToken then
			return
		end
		hub.query = raw
		hub.page = 1
		fetchPage()
	end)
end)

local searchClear = makeButton(searchRow, "CLEAR", UDim2.fromOffset(64, 24), UDim2.new(1, -76, 0.5, -12), C.panel, C.dim, function()
	searchBox.Text = ""
	hub.query = ""
	hub.filterText = ""
	hub.page = 1
	if hub.tab == "public" then
		fetchPage()
	else
		render()
	end
end, 7, 10)

--------------------------------------------------------------------
-- tabs
--------------------------------------------------------------------
local tabsRow = mk("Frame", {
	Parent = main,
	Size = UDim2.new(1, -28, 0, 28),
	Position = UDim2.fromOffset(14, 92),
	BackgroundTransparency = 1,
})

local tabs = {}

local function makeTab(name, text, index)
	local button = mk("TextButton", {
		Parent = tabsRow,
		Size = UDim2.new(0.5, -3, 1, 0),
		Position = UDim2.new((index - 1) * 0.5, (index - 1) * 6, 0, 0),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = text,
		Font = FONT,
		TextSize = 12,
		TextColor3 = C.dim,
	})
	corner(button, 8)
	button.MouseButton1Click:Connect(function()
		setTab(name)
	end)
	tabs[name] = button
	return button
end

makeTab("public", "PUBLIC", 1)
makeTab("saved", "SAVED", 2)

--------------------------------------------------------------------
-- result list
--------------------------------------------------------------------
local list = mk("ScrollingFrame", {
	Parent = main,
	Size = UDim2.new(1, -28, 1, -186),
	Position = UDim2.fromOffset(14, 126),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.accent,
	ScrollBarImageTransparency = 0.4,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
})
mk("UIListLayout", {
	Parent = list,
	Padding = UDim.new(0, 8),
	SortOrder = Enum.SortOrder.LayoutOrder,
})

--------------------------------------------------------------------
-- bottom bar
--------------------------------------------------------------------
local bottom = mk("Frame", {
	Parent = main,
	Size = UDim2.new(1, -28, 0, 36),
	Position = UDim2.new(0, 14, 1, -48),
	BackgroundTransparency = 1,
})

local statusLabel = label(bottom, "", UDim2.new(0.5, -120, 0, 20), UDim2.new(0, 0, 0, 10), C.faint, FONT, 11)

local prevButton = makeButton(bottom, "< PREV", UDim2.fromOffset(60, 26), UDim2.new(1, -206, 0, 5), C.card, C.dim, function()
	if hub.page > 1 and not hub.busy then
		hub.page = hub.page - 1
		fetchPage()
	end
end, 8, 11)

local pageLabel = label(bottom, "1 / 1", UDim2.fromOffset(84, 26), UDim2.new(1, -146, 0, 5), C.dim, FONT, 11, Enum.TextXAlignment.Center)

local nextButton = makeButton(bottom, "NEXT >", UDim2.fromOffset(60, 26), UDim2.new(1, -60, 0, 5), C.card, C.dim, function()
	if hub.page < hub.pages and not hub.busy then
		hub.page = hub.page + 1
		fetchPage()
	end
end, 8, 11)

--------------------------------------------------------------------
-- notifications
--------------------------------------------------------------------
local toasts = mk("Frame", {
	Parent = gui,
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -18, 1, -18),
	Size = UDim2.fromOffset(260, 0),
	BackgroundTransparency = 1,
	AutomaticSize = Enum.AutomaticSize.Y,
	ZIndex = 200,
})
mk("UIListLayout", {
	Parent = toasts,
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
})

notify = function(text, tone, actionLabel, actionFn)
	local toneColor = C.accent
	if tone == "good" then
		toneColor = C.good
	elseif tone == "bad" then
		toneColor = C.bad
	elseif tone == "warn" then
		toneColor = C.warn
	end
	local toast = mk("Frame", {
		Parent = toasts,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
	})
	corner(toast, 9)
	local toastStroke = stroke(toast, toneColor, 1, 0.45)
	pad(toast, 9, 12, 9, 12)
	mk("UIListLayout", {
		Parent = toast,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local body = mk("TextLabel", {
		Parent = toast,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = tostring(text),
		Font = FONT,
		TextSize = 12,
		TextColor3 = C.text,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
	})

	local fadeTargets = { body }

	if actionLabel and actionFn then
		local action = mk("TextButton", {
			Parent = toast,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = toneColor,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = tostring(actionLabel),
			Font = FONT,
			TextSize = 11,
			TextColor3 = C.text,
			LayoutOrder = 2,
		})
		corner(action, 7)
		action.MouseButton1Click:Connect(function()
			toast:Destroy()
			local ok, err = pcall(actionFn)
			if not ok then
				notify("Action failed: " .. tostring(err), "bad")
			end
		end)
		fadeTargets[#fadeTargets + 1] = action
	end

	task.delay(actionLabel and 25 or 4.5, function()
		if not toast.Parent then
			return
		end
		local info = TweenInfo.new(0.25)
		TweenService:Create(toast, info, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(toastStroke, info, { Transparency = 1 }):Play()
		for _, target in ipairs(fadeTargets) do
			pcall(function()
				if target:IsA("TextButton") then
					TweenService:Create(target, info, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
				else
					TweenService:Create(target, info, { TextTransparency = 1 }):Play()
				end
			end)
		end
		task.delay(0.3, function()
			if toast.Parent then
				toast:Destroy()
			end
		end)
	end)
end

--------------------------------------------------------------------
-- modals
--------------------------------------------------------------------
local overlay = mk("Frame", {
	Parent = gui,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.5,
	Visible = false,
	ZIndex = 50,
})

local function modalCard(width, height)
	local card = mk("Frame", {
		Parent = overlay,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 51,
	})
	corner(card, 14)
	stroke(card, C.line, 1, 0)
	return card
end

-- key card
local keyCard = modalCard(clamp(viewport().X - 80, 280, 400), 208)
label(keyCard, "RScripts API key", UDim2.new(1, -32, 0, 20), UDim2.fromOffset(16, 14), C.text, FONT_B, 13)
label(keyCard, "Optional. Stored in memory for this session only.", UDim2.new(1, -32, 0, 16), UDim2.fromOffset(16, 34), C.faint, FONT, 11)

local keyBox = mk("TextBox", {
	Parent = keyCard,
	Size = UDim2.new(1, -32, 0, 34),
	Position = UDim2.fromOffset(16, 62),
	BackgroundColor3 = C.card,
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "paste key here",
	PlaceholderColor3 = C.faint,
	Font = FONT,
	TextSize = 12,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	ClearTextOnFocus = false,
})
corner(keyBox, 8)
pad(keyBox, 0, 10, 0, 10)
stroke(keyBox, C.line, 1, 0.3)

makeButton(keyCard, "SAVE", UDim2.fromOffset(96, 30), UDim2.new(1, -112, 1, -46), C.accent, C.text, function()
	local value = keyBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
	hub.rsKey = value ~= "" and value or nil
	overlay.Visible = false
	keyCard.Visible = false
	notify(hub.rsKey and "RScripts key saved" or "RScripts key cleared", "good")
end, 8, 12)

makeButton(keyCard, "CLEAR", UDim2.fromOffset(96, 30), UDim2.new(1, -216, 1, -46), C.card, C.dim, function()
	hub.rsKey = nil
	keyBox.Text = ""
	notify("RScripts key cleared", "warn")
end, 8, 12)

makeButton(keyCard, "CLOSE", UDim2.fromOffset(96, 30), UDim2.fromOffset(16, 162), C.cardOn, C.dim, function()
	overlay.Visible = false
	keyCard.Visible = false
end, 8, 12)

local sourceCard

openKeyPrompt = function()
	overlay.Visible = true
	sourceCard.Visible = false
	keyCard.Visible = true
	keyBox.Text = hasText(hub.rsKey) and hub.rsKey or ""
end

-- source card (clipboard fallback viewer)
sourceCard = modalCard(520, 420)
local sourceTitle = label(sourceCard, "Source", UDim2.new(1, -32, 0, 20), UDim2.fromOffset(16, 14), C.text, FONT_B, 13)
local sourceScroll = mk("ScrollingFrame", {
	Parent = sourceCard,
	Size = UDim2.new(1, -32, 1, -110),
	Position = UDim2.fromOffset(16, 44),
	BackgroundColor3 = C.card,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.accent,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
corner(sourceScroll, 8)
stroke(sourceScroll, C.line, 1, 0.4)
pad(sourceScroll, 8)

local sourceBox = mk("TextBox", {
	Parent = sourceScroll,
	Size = UDim2.new(1, -6, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
	Text = "",
	Font = Enum.Font.Code,
	TextSize = 12,
	TextColor3 = C.text,
	MultiLine = true,
	TextWrapped = true,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
})

makeButton(sourceCard, "COPY", UDim2.fromOffset(96, 30), UDim2.new(1, -112, 1, -46), C.accent, C.text, function()
	if setClipboard(sourceBox.Text) then
		notify("Script copied (" .. #sourceBox.Text .. " bytes)", "good")
	else
		notify("Clipboard still unavailable - select the text manually", "warn")
	end
end, 8, 12)

makeButton(sourceCard, "CLOSE", UDim2.fromOffset(96, 30), UDim2.new(1, -216, 1, -46), C.cardOn, C.dim, function()
	overlay.Visible = false
	sourceCard.Visible = false
end, 8, 12)

do
	local backdrop = mk("TextButton", {
		Parent = overlay,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 50,
	})
	backdrop.MouseButton1Click:Connect(function()
		overlay.Visible = false
		keyCard.Visible = false
		sourceCard.Visible = false
	end)
end

showSource = function(title, text)
	sourceCard.Size = UDim2.fromOffset(clamp(viewport().X - 80, 280, 560), clamp(viewport().Y - 140, 260, 460))
	sourceTitle.Text = clip(title or "Source", 64)
	sourceBox.Text = text or ""
	sourceScroll.CanvasPosition = Vector2.new(0, 0)
	overlay.Visible = true
	keyCard.Visible = false
	sourceCard.Visible = true
end

--------------------------------------------------------------------
-- drag + responsive
--------------------------------------------------------------------
do
	local dragging = false
	local dragStart, startPos

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			main.Position = UDim2.fromOffset(
				math.floor(startPos.X.Offset + delta.X),
				math.floor(startPos.Y.Offset + delta.Y)
			)
		end
	end)

	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local camera = workspace.CurrentCamera
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		sizeMain()
	end)
end

--------------------------------------------------------------------
-- minimize -> 50px floating square
--------------------------------------------------------------------
local floating = mk("TextButton", {
	Parent = gui,
	Size = UDim2.fromOffset(50, 50),
	Position = UDim2.new(0, 14, 0, 96),
	BackgroundColor3 = C.base,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
	ZIndex = 5,
})
corner(floating, 12)
stroke(floating, C.line, 1, 0.05)
local floatingDot = mk("Frame", {
	Parent = floating,
	Size = UDim2.fromOffset(12, 12),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = C.accent,
	BorderSizePixel = 0,
})
corner(floatingDot, 6)

local minimized = false
local function setMinimized(state)
	minimized = state
	main.Visible = not state
	floating.Visible = state
	engineMenu.Visible = false
	overlay.Visible = false
end

makeButton(header, "-", UDim2.fromOffset(28, 26), UDim2.new(1, -110, 0, 9), C.cardOn, C.dim, function()
	setMinimized(true)
end, 8, 15)

do
	local dragging, moved = false, false
	local dragStart, startPos

	floating.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = floating.Position
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			if math.abs(delta.X) > 6 or math.abs(delta.Y) > 6 then
				moved = true
			end
			floating.Position = UDim2.fromOffset(
				math.floor(startPos.X.Offset + delta.X),
				math.floor(startPos.Y.Offset + delta.Y)
			)
		end
	end)

	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if dragging and not moved then
				setMinimized(false)
			end
			dragging = false
		end
	end)
end

UIS.InputBegan:Connect(function(input, busy)
	if busy then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setMinimized(not minimized)
	end
end)

--------------------------------------------------------------------
-- saved storage
--------------------------------------------------------------------
local function readIndex()
	hub.saved = {}
	hub.savedOrder = {}
	if not FILES_OK or type(isfile) ~= "function" then
		return
	end
	local ok, exists = pcall(isfile, INDEX)
	if not ok or not exists then
		return
	end
	local okRead, raw = pcall(readfile, INDEX)
	if not okRead or type(raw) ~= "string" or raw == "" then
		return
	end
	local data = jsonDecode(raw)
	if type(data) ~= "table" then
		return
	end
	for _, record in ipairs(data) do
		if type(record) == "table" and hasText(record.id) then
			hub.saved[record.id] = record
			hub.savedOrder[#hub.savedOrder + 1] = record.id
		end
	end
end

local function writeIndex()
	if not FILES_OK then
		return false
	end
	ensureDir(ROOT)
	ensureDir(SAVED_DIR)
	local records = {}
	for _, id in ipairs(hub.savedOrder) do
		if hub.saved[id] then
			records[#records + 1] = hub.saved[id]
		end
	end
	local okEncode, encoded = pcall(function()
		return HttpService:JSONEncode(records)
	end)
	if not okEncode then
		return false
	end
	return (pcall(writefile, INDEX, encoded))
end

local function resolveSource(row)
	if row.savedPath then
		if type(readfile) ~= "function" then
			return nil, "filesystem unavailable"
		end
		local ok, body = pcall(readfile, row.savedPath)
		if ok and type(body) == "string" and body ~= "" then
			return body
		end
		return nil, "saved file unreadable"
	end
	if not hasText(row.source) then
		return nil, "no source"
	end
	local loaderUrl = loaderURL(row.source)
	if loaderUrl then
		local body, code = httpGet(loaderUrl, { ["Accept"] = "text/plain,*/*" })
		if not body then
			return nil, "download failed (" .. tostring(code) .. ")"
		end
		return body
	end
	if row.source:match("^https?://") then
		local body, code = httpGet(row.source, { ["Accept"] = "text/plain,*/*" })
		if not body then
			return nil, "download failed (" .. tostring(code) .. ")"
		end
		return body
	end
	return row.source
end

--------------------------------------------------------------------
-- actions
--------------------------------------------------------------------
local function actionRun(row, safe)
	task.spawn(function()
		local source_, err = resolveSource(row)
		if not source_ then
			notify("Cannot run: " .. tostring(err), "bad")
			return
		end
		local loader = loadstring or load
		local chunk, compileError = loader(source_, "@AMOLED/" .. tostring(row.title))
		if not chunk then
			notify("Compile error: " .. tostring(compileError), "bad")
			return
		end
		if safe then
			local ok, runtimeError = pcall(chunk)
			if ok then
				notify("Executed: " .. tostring(row.title), "good")
			else
				notify("Runtime error: " .. tostring(runtimeError), "bad")
			end
		else
			task.spawn(chunk)
			notify("Executed: " .. tostring(row.title), "good")
		end
	end)
end

-- COPY: loadstring(game:HttpGet("<raw url>"))()
local function actionCopy(row)
	task.spawn(function()
		local url = (not row.savedPath) and loaderURL(row.source) or nil
		if url then
			local line = string.format('loadstring(game:HttpGet("%s"))()', url)
			if setClipboard(line) then
				notify("Loadstring copied", "good")
			else
				notify("Clipboard unavailable - line opened in the viewer", "warn")
				showSource("Loadstring", line)
			end
			return
		end
		local source_, err = resolveSource(row)
		if not source_ then
			notify("Copy failed: " .. tostring(err), "bad")
			return
		end
		source_ = source_:gsub("^%s+", ""):gsub("%s+$", "")
		if setClipboard(source_) then
			notify("No raw URL on this entry - source copied instead", "warn")
		else
			showSource(row.title, source_)
		end
	end)
end

local function actionSave(row)
	task.spawn(function()
		if not FILES_OK then
			notify("Filesystem unavailable - cannot save", "bad")
			return
		end
		ensureDir(ROOT)
		ensureDir(SAVED_DIR)
		local source_, err = resolveSource(row)
		if not source_ then
			notify("Save failed: " .. tostring(err), "bad")
			return
		end
		local id = hash(tostring(row.provider) .. "|" .. tostring(row.title) .. "|" .. tostring(row.gameName))
		local path = SAVED_DIR .. "/" .. id .. ".lua"
		local okWrite = pcall(writefile, path, source_)
		if not okWrite then
			notify("Save failed: writefile error", "bad")
			return
		end
		if not hub.saved[id] then
			hub.savedOrder[#hub.savedOrder + 1] = id
		end
		hub.saved[id] = {
			id = id,
			title = row.title,
			author = row.author,
			provider = row.provider,
			gameName = row.gameName,
			placeId = row.placeId,
			imageUrl = row.imageUrl,
			path = path,
			bytes = #source_,
			at = os.time and os.time() or 0,
		}
		writeIndex()
		notify("Saved: " .. tostring(row.title), "good")
	end)
end

local function actionDelete(record)
	if not record then
		return
	end
	hub.saved[record.id] = nil
	local kept = {}
	for _, id in ipairs(hub.savedOrder) do
		if id ~= record.id then
			kept[#kept + 1] = id
		end
	end
	hub.savedOrder = kept
	if record.path and type(delfile) == "function" then
		pcall(delfile, record.path)
	end
	writeIndex()
	notify("Deleted: " .. tostring(record.title), "warn")
	render()
end

local function actionJoin(row)
	local place = tonumber(row.placeId)
	if not place or place <= 0 then
		notify("This entry has no place id", "warn")
		return
	end
	place = math.floor(place)
	task.spawn(function()
		-- a bogus id (universeId, listing id, patched place) raises Roblox error 773,
		-- so the id is resolved first and a clean toast replaces the dialog
		local body = httpGet(string.format("https://apis.roblox.com/universes/v1/places/%d/universe", place), { ["Accept"] = "application/json" })
		local data = body and jsonDecode(body)
		if not (type(data) == "table" and tonumber(data.universeId)) then
			notify("Place " .. tostring(place) .. " is not joinable - no valid Roblox place", "warn")
			return
		end
		-- Teleport() first: on the client TeleportAsync throws
		-- "TeleportUnknown must be called from a Server"
		local attempts = {
			function()
				TeleportService:Teleport(place, LocalPlayer)
			end,
			function()
				TeleportService:Teleport(place)
			end,
			function()
				TeleportService:TeleportAsync(place, { LocalPlayer })
			end,
		}
		local ok, failure = false, nil
		for _, attempt in ipairs(attempts) do
			local attemptOk, attemptErr = pcall(attempt)
			if attemptOk then
				ok = true
				break
			end
			failure = attemptErr
		end
		if ok then
			notify("Joining place " .. tostring(place), "good")
		else
			notify("Teleport blocked by this executor - link copied", "warn")
			pcall(function()
				setClipboard("https://www.roblox.com/games/" .. tostring(place))
			end)
			if warn then
				warn("[AMOLED] teleport failed: " .. tostring(failure))
			end
		end
	end)
end

--------------------------------------------------------------------
-- thumbnails
--------------------------------------------------------------------
local imageCache = {}

local function loadImage(imageLabel, url)
	if not hasText(url) then
		return
	end
	local cached = imageCache[url]
	if cached then
		imageLabel.Image = cached
		return
	end
	task.spawn(function()
		local ok = pcall(function()
			if type(getcustomasset) == "function" and FILES_OK and ensureDir(ROOT) and ensureDir(IMG_DIR) then
				local path = IMG_DIR .. "/" .. hash(url) .. ".png"
				local exists = false
				if type(isfile) == "function" then
					local okFile, present = pcall(isfile, path)
					exists = okFile and present
				end
				if not exists then
					local body = game:HttpGet(url)
					if type(body) == "string" and #body > 0 then
						writefile(path, body)
						exists = true
					end
				end
				if exists then
					local asset = getcustomasset(path)
					if asset then
						imageCache[url] = asset
						imageLabel.Image = asset
						return
					end
				end
			end
			if url:match("^rbxassetid://") or url:match("^rbxthumb://") then
				imageCache[url] = url
				imageLabel.Image = url
			end
		end)
		if not ok and imageLabel.Parent then
			imageLabel.ImageTransparency = 1
		end
	end)
end

--------------------------------------------------------------------
-- cards
--------------------------------------------------------------------
local function makeBadge(parent, text, color)
	local badge = mk("TextLabel", {
		Parent = parent,
		Size = UDim2.fromOffset(0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.cardOn,
		BorderSizePixel = 0,
		Text = text,
		Font = FONT,
		TextSize = 10,
		TextColor3 = color or C.dim,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	corner(badge, 5)
	pad(badge, 0, 6, 0, 6)
	return badge
end

local function createCard(row, order)
	local card = mk("Frame", {
		Parent = list,
		Size = UDim2.new(1, -8, 0, 112),
		BackgroundColor3 = C.card,
		BorderSizePixel = 0,
		LayoutOrder = order,
	})
	corner(card, 12)
	local cardStroke = stroke(card, C.line, 1, 0.5)

	card.MouseEnter:Connect(function()
		tween(card, 0.12, { BackgroundColor3 = C.cardOn })
		tween(cardStroke, 0.12, { Transparency = 0.25 })
		cardStroke.Color = C.accent
	end)
	card.MouseLeave:Connect(function()
		tween(card, 0.12, { BackgroundColor3 = C.card })
		tween(cardStroke, 0.12, { Transparency = 0.5 })
		cardStroke.Color = C.line
	end)

	-- thumbnail
	local thumb = mk("Frame", {
		Parent = card,
		Size = UDim2.fromOffset(86, 62),
		Position = UDim2.fromOffset(10, 10),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	corner(thumb, 9)
	mk("UIGradient", {
		Parent = thumb,
		Rotation = 45,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.72),
			NumberSequenceKeypoint.new(1, 0.96),
		}),
		Color = ColorSequence.new(C.accent, C.accent),
	})
	label(thumb, string.upper(string.sub(tostring(row.title or "?"), 1, 1)), UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), C.accent, FONT_B, 22, Enum.TextXAlignment.Center)

	local thumbImage = mk("ImageLabel", {
		Parent = thumb,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = "",
		ImageTransparency = 0,
		ScaleType = Enum.ScaleType.Crop,
	})
	corner(thumbImage, 9)

	local imageUrl = row.imageUrl
	if not hasText(imageUrl) and hasText(row.placeId) then
		imageUrl = string.format("https://www.roblox.com/Thumbs/PlaceThumbnail.ashx?width=256&height=160&format=png&placeId=%s", tostring(row.placeId))
	end
	loadImage(thumbImage, imageUrl)

	-- text block
	local titleLabel = label(card, clip(row.title or "Untitled", 76), UDim2.new(1, -116, 0, 18), UDim2.fromOffset(108, 8), C.text, FONT_B, 13)
	titleLabel.TextTruncate = Enum.TextTruncate.AtEnd

	local metaBits = {}
	if hasText(row.author) then
		metaBits[#metaBits + 1] = "@" .. tostring(row.author)
	end
	if hasText(row.gameName) then
		metaBits[#metaBits + 1] = clip(tostring(row.gameName), 34)
	end
	metaBits[#metaBits + 1] = tostring(row.provider or "?")
	local metaLabel = label(card, table.concat(metaBits, "  ·  "), UDim2.new(1, -116, 0, 14), UDim2.fromOffset(108, 26), C.dim, FONT, 11)
	metaLabel.TextTruncate = Enum.TextTruncate.AtEnd

	local description = tostring(row.description or "")
	description = description:gsub("<[^>]->", ""):gsub("%s+", " ")
	local descLabel = label(card, clip(description, 118), UDim2.new(1, -116, 0, 26), UDim2.fromOffset(108, 42), C.faint, FONT, 11)
	descLabel.TextWrapped = true
	descLabel.TextYAlignment = Enum.TextYAlignment.Top

	-- badges
	local badgeRow = mk("Frame", {
		Parent = card,
		Size = UDim2.new(1, -116, 0, 16),
		Position = UDim2.fromOffset(108, 66),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})
	mk("UIListLayout", {
		Parent = badgeRow,
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local badges = {}
	if row.verified then
		badges[#badges + 1] = { "VERIFIED", C.good }
	end
	if row.key then
		badges[#badges + 1] = { "KEY", C.warn }
	end
	if row.paid then
		badges[#badges + 1] = { "PAID", C.bad }
	end
	if row.universal then
		badges[#badges + 1] = { "UNIVERSAL", C.accent }
	end
	if row.mobile == false then
		badges[#badges + 1] = { "PC ONLY", C.faint }
	end
	if row.savedPath then
		badges[#badges + 1] = { "SAVED", C.good }
	end
	for index, badge in ipairs(badges) do
		local built = makeBadge(badgeRow, badge[1], badge[2])
		built.LayoutOrder = index
	end

	-- action row
	local buttonRow = mk("Frame", {
		Parent = card,
		Size = UDim2.new(1, -20, 0, 22),
		Position = UDim2.fromOffset(10, 84),
		BackgroundTransparency = 1,
	})

	local actions = {}
	if row.savedPath then
		actions[#actions + 1] = { "RUN", C.accent, function() actionRun(row, false) end }
		actions[#actions + 1] = { "SAFE", C.cardOn, function() actionRun(row, true) end }
		actions[#actions + 1] = { "COPY", C.cardOn, function() actionCopy(row) end }
		actions[#actions + 1] = { "DELETE", C.bad, function() actionDelete(hub.saved[row.savedId]) end }
	else
		actions[#actions + 1] = { "RUN", C.accent, function() actionRun(row, false) end }
		actions[#actions + 1] = { "SAFE", C.cardOn, function() actionRun(row, true) end }
		actions[#actions + 1] = { "COPY", C.cardOn, function() actionCopy(row) end }
		actions[#actions + 1] = { "SAVE", C.cardOn, function() actionSave(row) end }
		if hasText(row.placeId) then
			actions[#actions + 1] = { "JOIN", C.cardOn, function() actionJoin(row) end }
		end
	end

	local count = #actions
	for index, definition in ipairs(actions) do
		local fill = definition[2]
		local button = makeButton(
			buttonRow,
			definition[1],
			UDim2.new(1 / count, -6, 1, 0),
			UDim2.new((index - 1) / count, 3, 0, 0),
			fill,
			fill == C.accent and C.text or C.dim,
			definition[3],
			7,
			10
		)
		button.MouseEnter:Connect(function()
			button.TextColor3 = C.text
		end)
		button.MouseLeave:Connect(function()
			button.TextColor3 = fill == C.accent and C.text or C.dim
		end)
	end

	return card
end

--------------------------------------------------------------------
-- render
--------------------------------------------------------------------
local function clearList()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("ImageLabel") then
			child:Destroy()
		end
	end
end

local function passesLocalFilter(row, term)
	if not hasText(term) then
		return true
	end
	local haystack = string.lower(
		tostring(row.title or "") .. " " .. tostring(row.author or "") .. " " ..
		tostring(row.gameName or "") .. " " .. tostring(row.provider or "")
	)
	return haystack:find(term, 1, true) ~= nil
end

render = function()
	clearList()

	tabs.public.BackgroundColor3 = hub.tab == "public" and C.cardOn or C.card
	tabs.public.TextColor3 = hub.tab == "public" and C.text or C.dim
	tabs.saved.BackgroundColor3 = hub.tab == "saved" and C.cardOn or C.card
	tabs.saved.TextColor3 = hub.tab == "saved" and C.text or C.dim

	local rows
	if hub.tab == "saved" then
		local term = string.lower(searchBox.Text or "")
		rows = {}
		for _, id in ipairs(hub.savedOrder) do
			local record = hub.saved[id]
			if record then
				local haystack = string.lower(tostring(record.title or "") .. " " .. tostring(record.author or "") .. " " .. tostring(record.gameName or ""))
				if term == "" or haystack:find(term, 1, true) then
					rows[#rows + 1] = {
						id = "saved:" .. id,
						savedId = id,
						savedPath = record.path,
						title = record.title,
						author = record.author,
						provider = record.provider or "LOCAL",
						gameName = record.gameName,
						placeId = record.placeId,
						imageUrl = record.imageUrl,
						description = string.format("%d bytes stored locally", tonumber(record.bytes) or 0),
					}
				end
			end
		end
	else
		rows = {}
		local term = hub.filterText or ""
		for _, row in ipairs(hub.rows) do
			if passesLocalFilter(row, term) then
				rows[#rows + 1] = row
			end
		end
	end

	for index, row in ipairs(rows) do
		createCard(row, index)
	end

	if #rows == 0 then
		local message
		if hub.tab == "saved" then
			message = "No saved scripts yet - hit SAVE on any card"
		else
			message = hub.busy and "Loading..." or "No scripts found"
		end
		local empty = label(list, message, UDim2.new(1, -8, 0, 64), UDim2.new(0, 0, 0, 8), C.faint, FONT, 12, Enum.TextXAlignment.Center)
		empty.LayoutOrder = 1
	end

	if hub.tab == "saved" then
		pageLabel.Text = "local"
		statusLabel.Text = string.format("saved   %d script%s", #rows, #rows == 1 and "" or "s")
	else
		pageLabel.Text = string.format("%d / %d", hub.page, math.max(hub.pages, 1))
		if #rows ~= #hub.rows then
			statusLabel.Text = string.format("%s   %d of %d", tostring(hub.engine), #rows, #hub.rows)
		else
			statusLabel.Text = string.format("%s   %d results", tostring(hub.engine), #rows)
		end
	end
	prevButton.TextColor3 = hub.page > 1 and C.text or C.faint
	nextButton.TextColor3 = hub.page < hub.pages and C.text or C.faint
end

--------------------------------------------------------------------
-- fetching
--------------------------------------------------------------------
fetchPage = function()
	local provider = PROVIDERS[hub.engine]
	if not provider then
		return
	end
	hub.token = hub.token + 1
	local token = hub.token
	hub.busy = true
	statusLabel.Text = "Loading..."
	prevButton.TextColor3 = C.faint
	nextButton.TextColor3 = C.faint

	local url = provider.url(hub.query, hub.page, hub.filter, hub)
	local headers = provider.headers and provider.headers(hub) or {}

	task.spawn(function()
		local body, code = httpGet(url, headers)
		if token ~= hub.token then
			return
		end
		hub.busy = false

		if not body then
			hub.rows = {}
			hub.pages = hub.page
			render()
			notify(string.format("%s request failed (%s)", hub.engine, tostring(code)), "bad")
			return
		end

		local data = jsonDecode(body)
		if not data and provider.fallback then
			local altUrl = provider.fallback(hub.query, hub.page, hub.filter, hub)
			if altUrl then
				local altHeaders = provider.fallbackHeaders and provider.fallbackHeaders(hub) or headers
				local altBody = httpGet(altUrl, altHeaders)
				data = altBody and jsonDecode(altBody)
			end
		end
		if not data then
			hub.rows = {}
			hub.pages = hub.page
			render()
			local blocked = body:find("<html", 1, true) or body:find("<!doctype", 1, true) or body:find("<!DOCTYPE", 1, true)
			if blocked then
				notify(hub.engine .. " blocked the request (Cloudflare) - tap the tab to retry", "warn")
			else
				notify(hub.engine .. " returned an unexpected response", "bad")
			end
			return
		end

		local ok, rows, pages = pcall(provider.parse, data, hub.page)
		if not ok then
			hub.rows = {}
			hub.pages = hub.page
			render()
			notify(hub.engine .. " parse error: " .. tostring(rows), "bad")
			return
		end

		hub.rows = rows or {}
		hub.pages = math.max(tonumber(pages) or hub.page, 1)
		render()
		list.CanvasPosition = Vector2.new(0, 0)
	end)
end

setTab = function(name)
	hub.tab = name
	if name == "public" then
		if #hub.rows == 0 and not hub.busy then
			fetchPage()
		else
			render()
		end
	else
		readIndex()
		render()
	end
end

--------------------------------------------------------------------
-- teleport init failures (async path) -> toast instead of silence
--------------------------------------------------------------------
if TeleportService and TeleportService.TeleportInitFailed then
	pcall(function()
		TeleportService.TeleportInitFailed:Connect(function(_, result, message)
			notify("Teleport failed: " .. tostring(message or result), "bad")
		end)
	end)
end

--------------------------------------------------------------------
-- boot
--------------------------------------------------------------------
readIndex()
render()
fetchPage()

if getgenv then
	getgenv().AMOLEDHub = {
		hub = hub,
		gui = gui,
		providers = PROVIDERS,
		refresh = function() fetchPage() end,
		version = HUB_VERSION,
		open = function()
			main.Visible = true
		end,
		close = function()
			gui:Destroy()
		end,
	}
end

notify("AMOLED Script Hub ready - RightShift hides the window", "good")
