-- minimal Roblox mock so ScriptHubAMOLED.lua can be executed outside Roblox
local CONNS = {}
_G.__CONNS = CONNS

local function signal(name)
	local sig = {}
	sig.__handlers = {}
	function sig:Connect(fn)
		table.insert(sig.__handlers, fn)
		table.insert(CONNS, { name = name, fn = fn })
		return { Disconnect = function() end, Connected = true }
	end
	sig.Once = sig.Connect
	sig.Wait = function() end
	return sig
end

local EVENT_NAMES = {
	MouseEnter = true, MouseLeave = true, MouseButton1Click = true, MouseButton1Down = true,
	MouseButton1Up = true, InputBegan = true, InputChanged = true, InputEnded = true,
	FocusLost = true, Focused = true, Activated = true, Changed = true, Destroying = true,
	AncestryChanged = true, TouchTap = true,
}

local Methods = {}
local InstMT = {}

function Methods:GetChildren()
	local out = {}
	for i, child in ipairs(rawget(self, "__children")) do
		out[i] = child
	end
	return out
end
Methods.GetDescendants = Methods.GetChildren

function Methods:FindFirstChild(name)
	for _, child in ipairs(rawget(self, "__children")) do
		if rawget(child, "__props").Name == name then
			return child
		end
	end
	return nil
end

function Methods:FindFirstChildWhichIsA(class)
	for _, child in ipairs(rawget(self, "__children")) do
		if rawget(child, "__class") == class then
			return child
		end
	end
	return nil
end

function Methods:IsA(class)
	local own = rawget(self, "__class")
	if own == class then
		return true
	end
	if class == "Instance" or class == "GuiObject" then
		return true
	end
	return false
end

function Methods:Destroy()
	rawset(self, "__destroyed", true)
	local parent = rawget(self, "__props").Parent
	if parent then
		local kids = rawget(parent, "__children")
		for i = #kids, 1, -1 do
			if kids[i] == self then
				table.remove(kids, i)
			end
		end
	end
	rawset(self, "__children", {})
end

function Methods:WaitForChild(name)
	return self:FindFirstChild(name) or Instance.new("Frame")
end

function Methods:GetPropertyChangedSignal(prop)
	local signals = rawget(self, "__propsignals")
	if not signals then
		signals = {}
		rawset(self, "__propsignals", signals)
	end
	local key = "Changed:" .. tostring(prop)
	if not signals[key] then
		signals[key] = signal(key)
	end
	return signals[key]
end

function Methods:Clone()
	return Instance.new(rawget(self, "__class"))
end

function Methods:SetAttribute(key, value)
	rawget(self, "__props")["__attr_" .. key] = value
end

function Methods:GetAttribute(key)
	return rawget(self, "__props")["__attr_" .. key]
end

Instance = {}
function Instance.new(class)
	local self = setmetatable({}, InstMT)
	rawset(self, "__class", class)
	rawset(self, "__props", {})
	rawset(self, "__children", {})
	rawset(self, "__signals", {})
	return self
end

InstMT.__index = function(self, key)
	local props = rawget(self, "__props")
	if props[key] ~= nil then
		return props[key]
	end
	local signals = rawget(self, "__signals")
	if EVENT_NAMES[key] then
		if not signals[key] then
			signals[key] = signal(key)
		end
		return signals[key]
	end
	return Methods[key]
end

InstMT.__newindex = function(self, key, value)
	local props = rawget(self, "__props")
	if key == "Parent" then
		local old = props.Parent
		if old then
			local kids = rawget(old, "__children")
			for i = #kids, 1, -1 do
				if kids[i] == self then
					table.remove(kids, i)
				end
			end
		end
		props.Parent = value
		if value then
			table.insert(rawget(value, "__children"), self)
		end
		return
	end
	props[key] = value
end

InstMT.__tostring = function(self)
	return "Instance<" .. tostring(rawget(self, "__class")) .. ">"
end

-- enums
local function enumFamily(family)
	return setmetatable({}, { __index = function(_, item)
		return { __family = family, __item = item, __tostring = function() return family .. "." .. item end }
	end })
end
Enum = setmetatable({}, { __index = function(_, family)
	return enumFamily(family)
end })

-- datatypes
local ColorMT = { __index = { Lerp = function(self)
	return setmetatable({ R = 1, G = 1, B = 1 }, ColorMT)
end } }
Color3 = {
	new = function(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, ColorMT) end,
}
Color3.fromRGB = function(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end

UDim = { new = function(scale, offset) return { Scale = scale or 0, Offset = offset or 0 } end }
UDim2 = {
	new = function(xs, xo, ys, yo)
		return { X = { Scale = xs or 0, Offset = xo or 0 }, Y = { Scale = ys or 0, Offset = yo or 0 } }
	end,
}
UDim2.fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end
UDim2.fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end

Vector2 = {
	new = function(x, y)
		return setmetatable({ X = x or 0, Y = y or 0 }, { __sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end })
	end,
}
Vector3 = { new = function(x, y, z) return { X = x or 0, Y = y or 0, Z = z or 0 } end }

NumberSequenceKeypoint = { new = function(t, v) return { Time = t, Value = v } end }
NumberSequence = { new = function(t) return { keypoints = t } end }
ColorSequence = { new = function(t) return { colors = t } end }
NumberRange = { new = function(a, b) return { Min = a, Max = b or a } end }
TweenInfo = { new = function(a, b, c, d, e) return { time = a, style = b } end }

-- services
local services = {}

local camera = Instance.new("Camera")
rawget(camera, "__props").ViewportSize = Vector2.new(1280, 720)

local userInput = Instance.new("UserInputService")
services.UserInputService = userInput
services.Players = Instance.new("Players")
services.HttpService = Instance.new("HttpService")
services.TweenService = Instance.new("TweenService")
services.CoreGui = Instance.new("CoreGui")
services.TeleportService = Instance.new("TeleportService")
services.RunService = Instance.new("RunService")
services.MarketplaceService = Instance.new("MarketplaceService")

local localPlayer = Instance.new("Player")
rawget(localPlayer, "__props").Name = "MockPlayer"
rawget(services.Players, "__props").LocalPlayer = localPlayer

local function payloadFor(url)
	if url:find("jsdelivr", 1, true) then
		return 'local HUB_VERSION  = "1.2.0"\n-- ' .. string.rep("y", 3000) .. '\nprint("fresh mirror")'
	end
	if url:find("apis.roblox.com/universes", 1, true) then
		return '{"universeId":4154513353}'
	end
	if url:find("scriptblox", 1, true) then
		return {
			result = {
				scripts = { {
					_id = "a1", title = "ScriptBlox Entry", description = "<p>auto farm &amp; more</p>",
					script = 'loadstring(game:HttpGet("https://scriptblox.com/raw/test-slug"))()',
					game = { name = "Doors", gameId = 123 },
					verified = true, key = true, scriptType = "paid",
					image = "/images/sb/123.jpg", views = 42,
				} },
				totalPages = 12, nextPage = 2,
			},
		}
	elseif url:find("robloxscripts", 1, true) then
		return {
			data = { {
				id = "6b1", title = "RobloxScripts Bundle",
				image = "https://tr.rbxcdn.com/x.png",
				author = { username = "rift", verified = true },
				accessType = "free", key = false, isUniversal = false,
				game = { name = "Arsenal", slug = "arsenal" },
				rawScriptUrl = "https://robloxscripts.com/raw/slug",
				script = 'loadstring(game:HttpGet("https://robloxscripts.com/raw/slug?src=1"))()',
				hasMultipleScripts = true,
				variants = { { name = "Normal", script = "print(1)" }, { name = "Alt", rawScriptUrl = "https://robloxscripts.com/raw/alt" } },
			} },
			pagination = { pages = 5 },
		}
	elseif url:find("roscripts", 1, true) then
		return {
			result = { scripts = { {
				id = "lst_ff5", title = "RoScripts Entry", scriptType = "free", verified = false,
				key = true, universal = false, views = 1, viewsTotal = 9,
				game = { placeId = 120219252362013, name = "Throw Food For Animals" },
				image = "https://roscripts.io/api/listings/x/thumbnail",
				owner = { username = "exeyon", verified = false },
				loadstring = "https://script.roscripts.io/bTaf3Oz",
				rawUrl = nil,
			} } },
			meta = { totalPages = 3 },
		}
	elseif url:find("rscripts", 1, true) then
		return {
			scripts = { {
				_id = "6a8a8ef288d37fbdc41591ba", title = "RScripts Entry",
				description = "auto farm, pvp, raid", slug = "rscripts-entry",
				rawScript = "https://rscripts.net/raw/test.txt",
				game = { _id = "65c80f19", placeId = "2753915549", title = "Blox Fruits", imgurl = "https://tr.rbxcdn.com/g.png" },
				image = "/new.webp", keySystem = true, mobileReady = false, paid = false,
				private = false, user = { username = "rsdev" }, views = 20000,
			} },
			info = { currentPage = 1, maxPages = 2768 },
		}
	elseif url:find("haxhell", 1, true) then
		return {
			data = { { id = "6b1d", title = "HaxHell Entry", type = "game",
				author = { username = "KingOfRoblox", isScripterVerified = true },
				game = { name = "Booga Booga", placeId = "11729688377" },
				stats = { views = 3 },
				flags = { patched = false, verified = false, isPaid = true, keySystem = true, mobileSupported = false },
				media = { thumbnailUrl = "https://tr.rbxcdn.com/haxhell.webp" },
				links = { self = "https://haxhell.com/api/v1/scripts/x", raw = "https://haxhell.com/api/raw/x" },
			} },
			pagination = { page = 1, hasMore = true },
		}
	end
	return {}
end

local payloads = {}
local payloadCounter = 0

game = {}
function game:GetService(name)
	return services[name] or Instance.new(name)
end
function game:HttpGet(url)
	local direct = payloadFor(url)
	if type(direct) == "string" then
		return direct
	end
	payloadCounter = payloadCounter + 1
	local key = "MOCKBODY:" .. tostring(payloadCounter)
	payloads[key] = payloadFor(url)
	return key
end

workspace = { CurrentCamera = camera }

-- service behaviour
local HttpService = services.HttpService
function HttpService:JSONDecode(body)
	if type(body) == "string" then
		local uid = body:match('"universeId"%s*:%s*(%d+)')
		if uid then return { universeId = tonumber(uid) } end
	end
	if type(body) == "string" and payloads[body] then
		return payloads[body]
	end
	if type(body) == "table" then
		return body
	end
	return {}
end
function HttpService:JSONEncode(value)
	return "[]"
end
function HttpService:UrlEncode(value)
	return (tostring(value):gsub("[^%w%-_%.~]", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end

function services.TweenService:Create(inst, info, props)
	return { Play = function() end, Cancel = function() end }
end

function services.TeleportService:Teleport(placeId, player)
	_G.__LAST_TELEPORT = placeId
end

-- task / globals
task = {
	spawn = function(fn, ...)
		if type(fn) == "function" then fn(...) end
	end,
	delay = function(_, fn) end,
	wait = function() end,
	defer = function(fn, ...) if type(fn) == "function" then fn(...) end end,
}
function wait() end
function typeof(value)
	if type(value) == "table" and rawget(value, "__class") then
		return "Instance"
	end
	return type(value)
end

_G.GENV = {}
function getgenv() return _G.GENV end
function gethui() return services.CoreGui end

-- filesystem mock
local FS = {}
_G.__FS = FS
function isfolder(path) return FS[path] ~= nil and FS[path].__folder == true end
function makefolder(path) FS[path] = { __folder = true } end
function isfile(path) return FS[path] ~= nil and FS[path].__folder == nil end
function writefile(path, data) FS[path] = { __folder = nil, data = data } end
function readfile(path)
	local node = FS[path]
	if node and node.data then return node.data end
	error("no such file: " .. tostring(path))
end
function delfile(path) FS[path] = nil end
function getcustomasset(path) return "rbxasset://" .. tostring(path) end

_G.__CLIPBOARD = nil
function setclipboard(text)
	_G.__CLIPBOARD = text
end

print("[mock] loaded")
