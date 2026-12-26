local _,ns=...
local plates={}
local target,player={},{}
local swingEnd,swingDuration,lastSwing,swingConfirmed,regenAt,lastFight
function ns.ClearSwing()
    swingEnd,swingDuration,lastSwing,swingConfirmed=nil,nil,nil,nil
end
local function clear(t)
    t.start,t.last,t.hp,t.initial,t.losses,t.rate=nil,nil,nil,nil,0,nil
end

-- Use at least two distinct losses over 750 ms. Healing, stale samples and
-- inaccessible readings invalidate the trend instead of inventing a slope.
local function trend(t,hp,now)
    if not hp then clear(t) return end
    if not t.start or now-t.last>=4 or hp>t.hp then
        t.start,t.last,t.initial,t.hp,t.losses,t.rate=now,now,hp,hp,0,nil
    elseif hp<t.hp then
        t.losses=t.losses+1
        local dt=now-t.start
        if t.losses>=2 and dt>=.75 then
            local sample=(t.initial-hp)/dt
            t.rate=t.rate and .65*t.rate+.35*sample or sample
            if dt>=5 then t.start,t.initial,t.losses=now,hp,0 end
        end
        t.last,t.hp=now,hp
    end
    if t.rate and t.rate>0 then return t.rate,t.last+4 end
end

function ns.ResetTracking(event)
    ns.ClockReset(event)
    clear(target)
    ns.ClearSwing()
    if event=="PLAYER_TARGET_CHANGED" then return end
    clear(player)
    if event=="PLAYER_REGEN_ENABLED" then lastFight=GetTime() return end
    if event=="PLAYER_REGEN_DISABLED" then lastFight=nil return end
    regenAt,lastFight=nil,nil
    if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_ENTERING_WORLD" then plates={} end
end

function ns.TrackSwing(duration,kind)
    if ns.Number(kind)==0 and ns.Number(duration) and duration>0 and duration<30 then
        local now=GetTime()
        swingConfirmed=lastSwing and math.abs(now-lastSwing-swingDuration)<=.20
            and math.abs(swingDuration-duration)<=.20 or false
        swingEnd,swingDuration,lastSwing=now+duration,duration,now
    end
end
function ns.ManaSpent(amount)
    if amount and amount>0 then regenAt=GetTime()+5 end
end
function ns.Plate(event,unit)
    if not ns.Readable(unit) or type(unit)~="string" then return end
    local n=tonumber(unit:match("^nameplate(%d+)$"))
    if not n or n<1 or n>40 or unit~="nameplate"..n then return end
    plates[unit]=event=="NAME_PLATE_UNIT_ADDED" or nil
    return true
end

local breakable={
    [118]=true,[12824]=true,[12825]=true,[12826]=true,
    [6770]=true,[2070]=true,[11297]=true,[2094]=true,
    [1776]=true,[1777]=true,[8629]=true,[11285]=true,[11286]=true,
}

-- This check can veto damage on a known controlled unit outside the pull.
-- Unknown or untracked nameplates never establish that a pack is clear.
local function nearbyControl(strike)
    if not strike or not C_Secrets or not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex then return end
    local get=ns.GetPublic
    local checked=0
    for unit in pairs(plates) do
        if get(C_Spell.IsSpellInRange,strike,unit)==true and get(UnitCanAttack,"player",unit)==true
            and get(UnitIsPlayer,unit)==false and get(UnitIsDeadOrGhost,unit)==false then
            for index=1,12 do
                if get(C_Secrets.ShouldUnitAuraIndexBeSecret,unit,index,"HARMFUL")~=false then break end
                local data=get(C_UnitAuras.GetAuraDataByIndex,unit,index,"HARMFUL")
                if type(data)~="table" or not canaccesstable or not canaccesstable(data) then break end
                local id=ns.Number(data.spellId)
                if id and breakable[id] then return true end
            end
            checked=checked+1
            if checked==8 then return end
        end
    end
end

function ns.TracksPlate(unit)
    return ns.Readable(unit) and type(unit)=="string" and plates[unit]==true
end

local function count(s)
    -- A lower bound only. Never add the selected target separately because
    -- it can already be one of the counted plates.
    local strike=s.known.strike
    if not s.combat or not s.melee or not strike or not C_Secrets or not C_Spell then return end
    local get=ns.GetPublic
    local n=0
    for unit in pairs(plates) do
        if get(C_Spell.IsSpellInRange,strike,unit)==true
            and get(UnitCanAttack,"player",unit)==true and get(UnitIsPlayer,unit)==false
            and get(UnitIsDeadOrGhost,unit)==false and get(UnitAffectingCombat,unit)==true
            and get(C_Secrets.ShouldUnitThreatStateBeSecret,"player",unit)==false
            and ns.Number(get(UnitThreatSituation,"player",unit)) then
            n=n+1
        end
    end
    if n>0 then return n end
end

function ns.Track(s,now)
    local cfg=s.cfg
    local loadout=ns.loadout or {}
    s.shieldEquipped=loadout.shield
    s.twoHand=loadout.twoHand
    s.instantWrath=loadout.instantWrath
    s.arbiter=loadout.sacredArbiter
    s.speed=loadout.speed or s.speed
    if s.combat and s.valid then
        local rate,expiry=trend(target,s.targetHP,now)
        if rate then s.ttk=math.min(180,s.targetHP/rate) s.targetTrendEnd=expiry end
    else clear(target) end
    if s.combat then
        s.lossRate,s.playerTrendEnd=trend(player,s.health,now)
    else clear(player) end
    if s.health then
        s.projected=math.max(0,s.health-(s.lossRate or 0)*1.6)
        s.danger=s.projected<=cfg.healAt/100
    end
    if regenAt and regenAt>now then s.regenAt=regenAt end
    if swingEnd and swingEnd>now then
        s.swingEnd,s.swingDuration,s.swingConfirmed=swingEnd,swingDuration,swingConfirmed
    end
    if not s.combat and lastFight and now<lastFight+12 then s.restEnd=lastFight+12 end
    ns.EncounterTarget(s)
    if not s.valid then return ns.ObservePull(s) end
    if cfg.targets>0 then s.enemies=cfg.targets s.manualCount=true
    elseif cfg.mode=="pack" then s.enemies=3 s.assumedPack=true
    elseif cfg.mode~="boss" and (cfg.autoPack or cfg.strategy=="aoe") then s.enemies=count(s) end
    local minEnemies=(cfg.strategy=="aoe" or s.shieldEquipped or s.manualCount) and 2 or 3
    s.pack=s.enemies and s.enemies>=minEnemies or false
    if s.pack and s.combat and s.melee and not s.hold then
        s.nearbyControl=nearbyControl(s.known.strike)
    end
    ns.ObservePull(s)
end
