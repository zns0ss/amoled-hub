dofile("test/mock.lua")
assert(pcall(dofile, "ScriptHubAMOLED.lua"))
local api = _G.GENV.AMOLEDHub
local function walk(node, path)
	if type(node) ~= "table" then
		print("NON-TABLE CHILD at", path, tostring(node))
		return
	end
	local kids = rawget(node, "__children")
	if type(kids) ~= "table" then
		print("NO __children at", path, rawget(node, "__class"))
		return
	end
	for i, child in ipairs(kids) do
		if child == nil then print("NIL HOLE at", path, i) end
		walk(child, path .. "/" .. tostring(i))
	end
end
walk(api.gui, "")
print("walk done")
