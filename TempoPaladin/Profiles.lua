local _, ns = ...

local messages = {
    PROFILE_HELP = "/tpal profile list, save NAME, load NAME, overwrite NAME or delete NAME.",
    PROFILE_NAME = "Use 1–24 letters (a-z), digits, hyphens or underscores.",
    PROFILE_EMPTY = "No profiles yet. Use /tpal profile save NAME.",
    PROFILE_LIST = "Profiles  %s",
    PROFILE_EXISTS = "Already saved. Use /tpal profile overwrite %s to replace it.",
    PROFILE_MISSING = "No profile named %s.",
    PROFILE_INVALID = "Invalid profile. No settings changed.",
    PROFILE_SAVE_FAILED = "Invalid settings. Profile was not saved.",
    PROFILE_SAVED = "Saved profile %s.",
    PROFILE_LOADED = "Loaded profile %s.",
    PROFILE_DELETED = "Deleted profile %s.",
    COMBAT = "Wait until combat ends to change this setting.",
}

local function say(key, ...)
    local message = (ns.L and ns.L[key]) or messages[key]
    print("|cffffce52TempoPaladin|r  " .. string.format(message, ...))
end

local function validName(name)
    return type(name) == "string" and #name <= 24 and name:match("^[a-z0-9_-]+$")
end

local function snapshot(source)
    if type(source)~="table" then return end
    local copy={}
    for key in pairs(ns.defaults) do
        if key~="enabled" and key~="unlocked" then
            local v=source[key]
            if v==nil and ns.newOptions[key]~=nil then v=ns.newOptions[key] end
            if not ns.ValidOption(key,v) then return end
            copy[key]=v
        end
    end
    return copy
end
ns.ProfileSnapshot = snapshot

function ns.ProfileNames(profiles)
    if type(profiles)~="table" then return {} end
    local names = {}
    for name in pairs(profiles) do
        if validName(name) then names[#names+1] = name end
    end
    table.sort(names)
    return names
end

local function list(profiles)
    local names=ns.ProfileNames(profiles)
    if #names == 0 then return say("PROFILE_EMPTY") end
    for i = 1, #names, 8 do
        say("PROFILE_LIST", table.concat(names, ", ", i, math.min(i+7, #names)))
    end
end

function ns.ProfileCommand(arg)
    if type(arg) ~= "string" or type(ns.db) ~= "table" then return say("PROFILE_HELP") end
    local cmd, name = arg:lower():match("^%s*(%S*)%s*(.-)%s*$")
    local profiles = ns.db.profiles
    if type(profiles) ~= "table" or profiles == ns.db then profiles = {} end
    if (cmd == "" or cmd == "list") and name == "" then return list(profiles) end
    if cmd ~= "save" and cmd ~= "overwrite" and cmd ~= "load" and cmd ~= "delete" then
        return say("PROFILE_HELP")
    end
    if not validName(name) then return say("PROFILE_NAME") end
    if InCombatLockdown() then return say("COMBAT") end

    local saved = profiles[name]
    if cmd == "save" and saved ~= nil then return say("PROFILE_EXISTS", name) end
    if cmd ~= "save" and saved == nil then return say("PROFILE_MISSING", name) end
    if cmd == "delete" then
        profiles[name] = nil
        return say("PROFILE_DELETED", name)
    elseif cmd == "load" then
        local values = snapshot(saved)
        if not values or not ns.ApplyProfile(values) then return say("PROFILE_INVALID") end
        return say("PROFILE_LOADED", name)
    end

    local values = snapshot(ns.db)
    if not values then return say("PROFILE_SAVE_FAILED") end
    profiles[name] = values
    ns.db.profiles = profiles
    say("PROFILE_SAVED", name)
end
