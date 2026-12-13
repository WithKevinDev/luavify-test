-- Luavify per-script runtime loader template
-- The Worker replaces __SCRIPT_HASH__ with each script's own hash.
-- This is a template for the Worker route, not a shared fixed-hash loader.

local H = "__SCRIPT_HASH__"
local A = "https://luavify.dpdns.org"
local U = A .. "/runtime/v1/init.lua?v=5.6.3"

local function stop(message)
    warn("[Luavify] " .. tostring(message or "Loader failed."))
    return nil
end

if type(H) ~= "string" or not H:match("^[a-fA-F0-9]+$") or #H < 16 or #H > 64 then
    return stop("Invalid script identifier.")
end
if type(A) ~= "string" or not A:match("^https://") then
    return stop("Invalid service address.")
end
if type(U) ~= "string" or not U:match("^https://") then
    return stop("Invalid runtime address.")
end
if not game or type(game.HttpGet) ~= "function" then
    return stop("HTTP support is unavailable.")
end
if type(loadstring) ~= "function" then
    return stop("loadstring is unavailable.")
end

local function readKey(t)
    if type(t) ~= "table" then return "" end
    local v = t.script_key or t.ScriptKey or t.key
    return type(v) == "string" and v or ""
end

local K = ""
if type(getgenv) == "function" then
    local ok, env = pcall(getgenv)
    if ok then K = readKey(env) end
end
if K == "" then K = readKey(_G) end
if K == "" then K = readKey(shared) end
if K == "" then pcall(function() if type(script_key) == "string" then K = script_key end end) end

local fetchOK, source = pcall(function() return game:HttpGet(U) end)
if not fetchOK then return stop("Could not contact the Luavify runtime.") end
if type(source) ~= "string" or #source < 100 or #source > 1048576 then
    return stop("Invalid runtime response size.")
end
if source:find("<!DOCTYPE", 1, true) or source:find("<html", 1, true) then
    return stop("The server returned a webpage instead of Lua.")
end

local compileOK, runtimeChunk = pcall(loadstring, source)
source = nil
if not compileOK or type(runtimeChunk) ~= "function" then
    return stop("Runtime compilation failed.")
end
local initOK, entry = pcall(runtimeChunk)
runtimeChunk = nil
if not initOK or type(entry) ~= "function" then
    return stop("Runtime initialization failed.")
end

-- No verification URL, ALTCHA challenge, or verification ticket is sent.
-- The Worker still enforces script-key access and server-side authorization.
local runOK, runError = pcall(entry, H, A, K)
if not runOK then
    return stop("Protected script startup failed: " .. tostring(runError):sub(1, 180))
end
return true
