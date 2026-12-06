dofile("test/mock.lua")
assert(pcall(dofile, "ScriptHubAMOLED.lua"))
local api = _G.GENV.AMOLEDHub
local hub = api.hub

print("local version:", api.version)
print("remote raw fetch:", tostring(game:HttpGet("https://raw.githubusercontent.com/x/y/main/ScriptHubAMOLED.lua")):sub(1, 40))

api.checkUpdate()
local state = api.updateState
print("checked:", state.checked)
print("remote:", state.remote)
print("available:", state.available)

local function check(label, got, want)
	print(string.format("%s %-38s got=%s want=%s", got == want and "PASS" or "FAIL", label, tostring(got), tostring(want)))
end
check("update detected", state.available, true)
check("remote version parsed", state.remote, "1.2.0")
check("fresh mirror chosen over stale", state.source:match("jsdelivr") ~= nil, true)
check("running version", api.version, "1.1.1")

-- toast with action must have been created (one more child in toast host)
local toasts
for _, child in ipairs(rawget(api.gui, "__children")) do
	local props = rawget(child, "__props")
	if props.Name == nil and #rawget(child, "__children") > 0 then toasts = child end
end
print("toast children:", toasts and #rawget(toasts, "__children") or 0)

-- applyUpdate path runs the downloaded chunk
api.applyUpdate()
print("apply survived")
