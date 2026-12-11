dofile("test/mock.lua")
assert(pcall(dofile, "ScriptHubAMOLED.lua"))
local api = _G.GENV.AMOLEDHub
local hub = api.hub

for _, name in ipairs({ "ScriptBlox", "RobloxScripts", "RoScripts", "RScripts", "HaxHell" }) do
	hub.engine = name
	hub.query = ""
	hub.page = 1
	api.refresh()
	print(string.format("%-14s rows=%d pages=%d", name, #hub.rows, hub.pages))
	for index, row in ipairs(hub.rows) do
		print(string.format("   [%d] %-26s author=%-8s game=%-12s place=%-4s key=%s src=%s",
			index, row.title, tostring(row.author), tostring(row.gameName), tostring(row.placeId), tostring(row.key), tostring(row.source):sub(1, 34)))
	end
end

-- filter variants on the URL builder
local sb = api.providers.ScriptBlox
print("keyless:", sb.url("", 1, "keyless"))
print("key    :", sb.url("", 1, "key"))
local rs = api.providers.RScripts
hub.rsKey = "secret"
print("rscripts+key:", rs.url("aim", 1, "keyless", hub), "auth:", rs.headers(hub).Authorization)
hub.rsKey = nil
print("rscripts pub:", rs.url("aim", 1, "all", hub), "auth:", tostring(rs.headers(hub).Authorization))

local fb = api.providers.RScripts.fallback("tower", 2, "all", hub)
print("rscripts fallback:", fb)
print("  has v2:", fb:find("rscripts.net/api/v2/scripts", 1, true) ~= nil, "| has q:", fb:find("q=tower", 1, true) ~= nil)
