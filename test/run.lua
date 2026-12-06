dofile("test/mock.lua")
local ok, err = pcall(dofile, "ScriptHubAMOLED.lua")
print("[hub] load:", ok, err)
if not ok then os.exit(1) end

local conns = _G.__CONNS
print("[hub] handlers registered:", #conns)

local fakeInput = {
	UserInputType = Enum.UserInputType.Touch,
	KeyCode = Enum.KeyCode.RightShift,
	Position = Vector2.new(10, 10),
}

local fails, lastConn = 0, nil
for i = #conns, 1, -1 do
	local c = conns[i]
	local okHandler, handlerErr = pcall(c.fn, fakeInput, false)
	if not okHandler then
		fails = fails + 1
		print(string.format("  FAIL [%s] %s", c.name, tostring(handlerErr)))
		lastConn = c.name
	end
end
print("[hub] handler failures:", fails, lastConn or "")

print("[hub] clipboard bytes:", _G.__CLIPBOARD and #tostring(_G.__CLIPBOARD) or 0)
print("[hub] clipboard preview:", tostring(_G.__CLIPBOARD):sub(1, 60))
print("[hub] last teleport:", _G.__LAST_TELEPORT)
print("[hub] provider state:", _G.GENV.AMOLEDHub and _G.GENV.AMOLEDHub.hub.engine, "rows:", _G.GENV.AMOLEDHub and #_G.GENV.AMOLEDHub.hub.rows)

print("[hub] files:")
for path, node in pairs(_G.__FS) do
	if not node.__folder then
		print("   ", path, #tostring(node.data))
	end
end
