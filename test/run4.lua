dofile("test/mock.lua")
assert(pcall(dofile, "ScriptHubAMOLED.lua"))
local api = _G.GENV.AMOLEDHub
local hub = api.hub

local function findButton(root, text)
	local found
	local function walk(node)
		if found then return end
		local props = rawget(node, "__props")
		if props and props.Text == text and rawget(node, "__class") == "TextButton" then
			found = node
			return
		end
		for _, child in ipairs(rawget(node, "__children")) do
			walk(child)
		end
	end
	walk(root)
	return found
end

local function click(button)
	if not button then return false end
	local sig = button.MouseButton1Click
	for _, fn in ipairs(sig.__handlers) do
		local ok, err = pcall(fn)
		if not ok then print("  click error:", err) end
	end
	return true
end

local function check(label, got, want)
	local pass = got == want
	print(string.format("%s %-42s got=%s", pass and "PASS" or "FAIL", label, tostring(got)))
	if not pass then print("     want=" .. tostring(want)) end
	return pass
end

-- ScriptBlox row shape
local row = hub.rows[1]
check("scriptblox placeId from gameId", row.placeId, "123")
check("scriptblox relative image absolutised", row.imageUrl, "https://scriptblox.com/images/sb/123.jpg")
check("scriptblox key flag", row.key, true)
check("scriptblox paid flag", row.paid, true)
check("scriptblox verified flag", row.verified, true)

-- COPY must emit loadstring(game:HttpGet("..."))()
local copyButton = findButton(api.gui, "COPY")
print("found COPY button:", copyButton ~= nil)
click(copyButton)
local expected = 'loadstring(game:HttpGet("https://scriptblox.com/raw/test-slug"))()'
check("copy emits loadstring window", _G.__CLIPBOARD, expected)

-- HaxHell flags
hub.engine = "HaxHell"
hub.query = ""
hub.page = 1
api.refresh()
local hax = hub.rows[1]
check("haxhell key from flags", hax.key, true)
check("haxhell paid from flags", hax.paid, true)
check("haxhell mobileSupported false -> pc only", hax.mobile, false)
check("haxhell media thumbnail used", hax.imageUrl, "https://tr.rbxcdn.com/haxhell.webp")
check("haxhell placeId numeric string", hax.placeId, "11729688377")

-- RoScripts result.scripts envelope + big integer place
hub.engine = "RoScripts"
api.refresh()
local ro = hub.rows[1]
check("roscripts result.scripts parsed", #hub.rows, 1)
check("roscripts 14-digit placeId intact", ro.placeId, "120219252362013")
check("roscripts author from owner", ro.author, "exeyon")

-- RobloxScripts variant split
hub.engine = "RobloxScripts"
api.refresh()
check("robloxscripts variant rows", #hub.rows, 2)
check("robloxscripts accessType free -> not paid", hub.rows[1].paid, false)

-- RScripts relative image
hub.engine = "RScripts"
api.refresh()
check("rscripts relative image", hub.rows[1].imageUrl, "https://rscripts.net/new.webp")

-- saved entries keep the game thumbnail
hub.engine = "RScripts"
hub.query = ""
hub.page = 1
api.refresh()
click(findButton(api.gui, "SAVE"))
local record
for _, id in ipairs(hub.savedOrder) do record = hub.saved[id] end
check("saved record keeps image", record and record.imageUrl, "https://rscripts.net/new.webp")
click(findButton(api.gui, "SAVED"))
print("saved tab render survived")

-- join validates the place first (mock returns universeId), back on PUBLIC
click(findButton(api.gui, "PUBLIC"))
hub.engine = "RScripts"
api.refresh()
check("join validates and teleports", click(findButton(api.gui, "JOIN")) and _G.__LAST_TELEPORT, 444)
