local _,ns=...
local L=ns.L

-- Effective plans never write to saved options. Each mode/strategy pair
-- gets one read-only overlay shared by snapshots with the same plan.
local plans={}
local lowHP,lowMana,recoverySeal,since,confirmed
-- Public aura IDs from ForeverRet Data.lua. Fury is deliberately excluded:
-- a tank's taunt seal must never enter a damage twist.
ns.echoIDs={command=1311703,righteous=1311704,justiceSeal=1311705,lightSeal=1328198,wisdomSeal=1328206}
local twist,building,avoidAt
function ns.ResetAutomatic(reason)
    lowHP,lowMana,recoverySeal,since,confirmed=nil,nil,nil,nil,nil
    if reason~="settings" or not InCombatLockdown() then
        if twist and not twist.returning then ns.ReviewReset("reset") end
        twist,building,avoidAt=nil,nil,nil
    end
end

-- PLAYER_SWING is a clock, not proof of a hit. Require both an eligible
-- main-hand swing and consumption of the old public stack. A short swing,
-- avoidance, or an event simultaneous with the seal cast cannot confirm it.
function ns.EchoMiss(kind)
    avoidAt=GetTime()
    if twist and not twist.returning then
        ns.ReviewAvoid(kind)
        twist.swung=false
        twist.deadline=math.min(twist.limit,avoidAt+twist.speed+twist.grace)
    end
end
function ns.EchoSwing(duration)
    local s=ns.last
    if not twist or twist.returning or not s or s.active~=twist.to or not s.melee then return end
    local now=GetTime()
    if now-twist.at<.25 or avoidAt and now-avoidAt<=.3 then return end
    if duration<.6*twist.speed then return ns.EchoMiss() end
    twist.swung=now
    ns.ReviewSwing()
end
function ns.EchoSnapshot(s)
    if not s.cfg.echo or s.cfg.seal=="manual" or not s.valid or not s.combat or not s.echoKnown or s.role=="tank" then
        if twist and not twist.returning then ns.ReviewReset("reset") end
        twist,building=nil,nil
        return
    end
    if building and s.active==building.seal then
        s.echoBuild,s.echoOther=building.seal,building.other
    elseif s.active~=nil then building=nil end
    local t=twist
    if not t then return end
    if s.active==t.to then t.seen=true
    elseif s.active~=nil and (t.seen or s.now-t.at>1) then ns.ReviewReset("reset") twist=nil return end
    local count=s.echoStacks and s.echoStacks[t.from]
    local released=t.seen and t.swung and s.now-t.swung<=1.6 and count==0
        and (not t.stackEnd or s.now<t.stackEnd)
    if not t.returning and ns.ReviewStacks(s,t,count,released)=="release" then ns.TwistReleased(s,t.from,t.to) end
    if not t.returning and (released or s.now>=t.deadline) then
        if s.cfg.twistMode=="mana" then
            -- Stay on the second seal until its own threshold is reached.
            -- Timeout ends the guard without manufacturing an Echo hit.
            if s.active==t.to then
                building={seal=t.to,other=t.from}
                s.echoBuild,s.echoOther=t.to,t.from
            end
            twist=nil
            return
        end
        t.returning,t.deadline=true,s.now+4
    end
    if s.now>=t.deadline then twist=nil return end
    s.twistGuard,s.echoReturnEnd=true,t.deadline
    if s.hold or s.active~=t.to or count==nil then return end
    s.echoFrom,s.echoTo=t.from,t.to
    if t.returning then
        s.echoPhase,s.echoReturn="RETURN",t.from
    else
        s.echoPhase="HIT"
    end
end

-- A utility seal applied independently belongs to the player. Only offer
-- the return trip after a successful cast matching our own recovery cue.
function ns.AutoSealCast(key)
    if key then ns.NoteCast(key) end
    if key and (key=="command" or key=="righteous" or key=="crusader" or key:match("Seal$")) then
        if twist and not twist.returning then ns.ReviewReset("reset") end
        twist,building=nil,nil
        local s=ns.last
        if ns.db.echo and s and s.combat and s.valid and not s.hold and ns.echoIDs[s.active]
            and ns.echoIDs[key] and ns.MatchedEchoCast(s,key) then
            local now=GetTime()
            local speed=math.min(6,math.max(1,s.speed or s.swingDuration or 3.6))
            -- Allow a bounded round trip for a delayed stack update. This
            -- extends the wait only, and can never predict a successful swing.
            local grace=1+math.min(250,ns.NetworkMS(now) or 0)/1000
            twist={from=s.active,to=key,at=now,speed=speed,grace=grace,deadline=now+speed+grace,limit=now+2*speed+grace,
                stackEnd=s.echoExpires and s.echoExpires[s.active]}
            ns.ReviewSwap(s.active,key,s.cfg.twistMode,twist.deadline)
        end
    end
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
