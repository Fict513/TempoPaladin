local _,ns=...
local L=ns.L

-- Effective plans never write to saved options. Each mode/strategy pair
-- gets one read-only overlay shared by snapshots with the same plan.
local plans={}
local lowHP,lowMana,recoverySeal,since,confirmed
function ns.ResetAutomatic()
    lowHP,lowMana,recoverySeal,since,confirmed=nil,nil,nil,nil,nil
end

-- A utility seal applied independently belongs to the player. Only offer
-- the return trip after a successful cast matching our own recovery cue.
function ns.AutoSealCast(key)
    if not ns.db.automatic then return end
    if key=="lightSeal" or key=="wisdomSeal" then
        local matched=ns.key==key and (ns.reason=="LIGHT" or ns.reason=="WISDOM")
        recoverySeal,since,confirmed=matched and key or nil,GetTime(),nil
    elseif not key or key=="command" or key=="righteous" or key=="crusader" or key:match("Seal$") then
        recoverySeal=nil
    end
end

local function plan(mode,strategy)
    local key=mode..strategy
    if not plans[key] then
        plans[key]=setmetatable({mode=mode,strategy=strategy},{__index=ns.db})
    end
    return plans[key]
end

function ns.AutoPlan(s)
    local hp=s.projected
    local mana=s.mana and s.mana/s.maximum
    local heal=math.max(55,s.cfg.healAt)
    local reserve=math.max(35,s.cfg.reserve)
    -- Different entry and exit thresholds prevent a regeneration tick
    -- or a small heal from flipping the icon back and forth.
    lowHP=s.cfg.survival and hp and (hp<=heal/100 or lowHP and hp<(heal+15)/100)
    lowMana=mana and (mana<=reserve/100 or lowMana and mana<(reserve+15)/100)
    local mode=s.boss and "boss" or s.pack and "pack" or "level"
    s.cfg=plan(mode,(lowHP or lowMana) and "sustain" or "balanced")
    if recoverySeal then
        if s.active==recoverySeal then
            confirmed=true
            if not s.hold and s.combat and s.cfg.seal=="auto" and hp and hp>=.70 and mana and mana>=.60
                and not lowHP and not lowMana and s.targetHP and s.targetHP>.25 and (not s.ttk or s.ttk>6) then
                if s.now>=since+4 then s.resumeDamage=true else s.sealCheck=since+4 end
            end
        elseif confirmed or s.now-since>1 then recoverySeal=nil end
    end
    if lowHP and hp<=heal/100 then s.pressure=L.autoHealth
    elseif lowMana and mana<=reserve/100 then s.pressure=L.autoMana
    elseif lowHP or lowMana then s.pressure=L.autoRecover end
end

function ns.AutoStatus()
    if not ns.db.automatic then return L.autoOff end
    local s=ns.last
    if not ns.db.enabled or ns.db.unlocked or ns.replayStep then return L.automatic.."   ·   "..L.autoPaused end
    if not s or not s.cfg.automatic then return L.autoOn end
    local why
    if s.pause=="HIDDEN" then why=L.autoPaused
    elseif not s.valid then why=L.autoIdle
    elseif s.manualCount then why=L.autoPinned:format(s.enemies)
    elseif s.boss then why=L.autoBoss
    elseif s.pack then why=L.autoPackCount:format(s.enemies)
    elseif s.areaBlocked then why=L.autoUnsafe
    else why=L.autoNormal end
    if s.pressure then why=why.."   ·   "..s.pressure end
    return L.autoSummary:format(L[s.cfg.mode],L[s.cfg.strategy],why)
end
