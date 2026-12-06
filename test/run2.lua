dofile("test/mock.lua")
assert(pcall(dofile, "ScriptHubAMOLED.lua"))
local hub = _G.GENV.AMOLEDHub
print("engine", hub.hub.engine, "rows", #hub.hub.rows)
local row = hub.hub.rows[1]
print("row title", row.title, "source", tostring(row.source), "provider", row.provider)

-- direct provider parse checks
for name, provider in pairs(hub.providers) do
	local url = provider.url("test query", 2, "keyless", hub.hub)
	local ok, rows, pages = pcall(provider.parse, { data = {}, result = {} }, 2)
	print(string.format("%-14s url=%s", name, url))
end

local conns = _G.__CONNS
for i = #conns, 1, -1 do
	local c = conns[i]
	local okh, err = pcall(c.fn, { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.RightShift, Position = Vector2.new(0,0) }, false)
	if not okh then print("FAIL", c.name, err) end
	if _G.__CLIPBOARD then
		print("CLIPBOARD SET BY", c.name, #_G.__CLIPBOARD)
		break
	end
end
print("clipboard:", tostring(_G.__CLIPBOARD))
