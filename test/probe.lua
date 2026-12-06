dofile("test/mock.lua")
assert(pcall(dofile, "ScriptHubAMOLED.lua"))
local api = _G.GENV.AMOLEDHub
print("api keys:", api and "ok" or "nil")
print("gui:", tostring(api.gui), api.gui and rawget(api.gui, "__class"))
local kids = rawget(api.gui, "__children")
print("#children:", kids and #kids)
for i, c in ipairs(kids) do
	print(i, rawget(c, "__class"), tostring(rawget(c, "__props").Name))
end
local main = kids[1]
print("main children:", #rawget(main, "__children"))
-- walk down to find any TextButton with Text COPY
local function walk(node, depth)
	local props = rawget(node, "__props") or {}
	print(string.rep(" ", depth), rawget(node, "__class"), tostring(props.Name or props.Text))
	for _, child in ipairs(rawget(node, "__children") or {}) do
		if depth < 4 then walk(child, depth + 1) end
	end
end
walk(api.gui, 0)
