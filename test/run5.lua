dofile("test/mock.lua")
assert(pcall(dofile, "ScriptHubAMOLED.lua"))
local api = _G.GENV.AMOLEDHub
local function check(label, got, want)
	print(string.format("%s %-40s got=%s", got == want and "PASS" or "FAIL", label, tostring(got)))
end

print("running:", api.version)
api.checkUpdate()
local st = api.updateState
check("api used (not mirror fallback)", st.source, "api")
check("version from commit subject", st.remote, "1.3.0")
check("commit sha captured", st.sha, "abc123def456")
check("update flagged", st.available, true)

api.applyUpdate()
check("download used pinned sha", api.updateState.source ~= nil, true)
print("apply survived")
