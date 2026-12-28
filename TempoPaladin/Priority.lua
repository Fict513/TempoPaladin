local _,ns=...

-- The client adapter supplies plain, readable data only. Every cast cue
-- needs a learned rank, a live icon and affirmative readiness and range.
local function available(s,k)
    return k and s.known[k] and s.ready[k]==true
end

-- Strategies tune the same chooser. User-selected floors, manual counts,
-- explicit seals, Hold and survival switches remain authoritative.
local policies={
    balanced={finish=.08,swings=.85,long=13,heal=1,area=3.5,rest=.25},
    speed={finish=.04,swings=.45,long=17,heal=.65,area=2.5,rest=.15},
    sustain={finish=.13,swings=1.25,long=20,heal=1.5,area=5,rest=.40},
    aoe={finish=.06,swings=.60,long=15,heal=1,area=2,rest=.30},
}
local function policy(s) return policies[s.cfg.strategy] or policies.balanced end

function ns.Reserve(s)
    if not s.maximum then return end
    local minimum=s.maximum*s.cfg.reserve/100
    if minimum<=0 or not s.cfg.adaptiveMana or not s.cfg.survival then return minimum end
    local price=s.cost.flash or s.cost.holy
    if not price then return minimum end
    local factor=policy(s).heal
    if s.health and s.health<=.55 then factor=math.max(1.3,factor) end
    return math.min(s.maximum,math.max(minimum,math.ceil(price*factor)))
end

local function saving(s,k)
    if s.cfg.reserve==0 then return false end
    if not s.mana or not s.maximum then return true end
    return s.mana-(s.cost[k] or 0)<(s.floor or ns.Reserve(s))
end
function ns.Long(s)
    if s.pack or s.cfg.mode=="pack" then return false end
    if s.cfg.mode=="boss" then return true end
    if s.ttk then return s.ttk>=policy(s).long end
    return s.elite==true
end
local function closing(s)
    if s.pack or s.cfg.mode~="level" or not s.melee then return false end
    local p=policy(s)
    local swing=math.min(4,math.max(1,s.speed or 2))
    return s.targetHP and s.targetHP<=p.finish or s.ttk and s.ttk<=swing*p.swings
end

local function safety(s)
    if not s.cfg.survival then return end
    local hp=s.projected or s.health
    if s.combat and hp and hp<=.35 and s.role=="tank" and s.shieldEquipped and not s.hold
        and s.bubble==false and s.forbearance==false and available(s,"bulwark") then return "bulwark","BULWARK" end
    if s.combat and hp and hp<=.18 and s.bubble==false and not s.hold then
        if s.forbearance==false then
            if available(s,"shield") then return "shield","DEFEND" end
            if available(s,"protection") then return "protection","DEFEND" end
        end
        if hp<=.12 and available(s,"hands") then return "hands","RESCUE" end
    end
    if hp and hp<=s.cfg.healAt/100 and s.moving==false then
        -- Prefer the fast cast under pressure. A stable, large deficit can
        -- justify the slower Holy Light even when Flash is available.
        local stable=s.combat and s.lossRate and s.lossRate<.035 and hp>.23 and
            s.missing and s.flashBase and s.missing>s.flashBase*1.8
        if s.combat and not stable and available(s,"flash") then return "flash","HEAL" end
        if available(s,"holy") then return "holy","HEAL" end
        if available(s,"flash") then return "flash","HEAL" end
    end
    if s.cfg.dispel and s.dispel then
        if s.dispel~="Magic" and available(s,"purify") then return "purify","DISPEL" end
        if available(s,"cleanse") then return "cleanse","DISPEL" end
    end
end

local spenders={judge=true,strike=true,wrath=true,exorcism=true}
local function preserveNextPull(s,key)
    if not spenders[key] or not s.cfg.levelMomentum or not s.cfg.adaptiveMana or not s.cfg.swings
        or s.cfg.reserve==0 or not s.recovery or s.recoveryUsed or s.cfg.strategy=="speed" or s.cfg.strategy=="aoe"
        or s.pack or s.elite or s.cast or not s.health or s.danger or not s.melee or not s.active or not s.known[s.active]
        or not s.swingConfirmed or not s.swingEnd or not s.ttk or not s.targetHP or s.targetHP>.22
        or not s.mana or not s.floor then return end
    local wait=s.swingEnd-s.now
    local cost=s.cost[key]
    if wait<=.05 or wait>.55 or s.ttk>math.min(3.5,s.swingDuration) or not s.left or s.left<=wait
        or not cost or cost<=0 then return end
    local extra=math.min(s.maximum*.08,s.recovery.spend*.25)
    local remainder=s.mana-cost
    return extra>0 and s.recovery.life>=2 and remainder>=s.floor and remainder<s.floor+extra
end

function ns.LevelingChoice(s,key,reason)
    if (reason=="JUDGE" or reason=="STRIKE" or reason=="FINISH" or reason=="EXORCISE")
        and preserveNextPull(s,key) then return s.active,"NEXT_PULL" end
    return key,reason
end

local auraOrder={"sanctity","retribution","devotion","concentration"}
local function preparation(s)
    if s.combat then return end
    local aura=s.cfg.aura
    local occupied=s.occupiedAuras or {}
    if aura=="auto" then
        if s.ppAura then aura=s.ppAura
        elseif s.pp then aura="off"
        elseif s.raidAura and s.known[s.raidAura] and not occupied[s.raidAura] then aura=s.raidAura
        elseif s.role=="tank" and s.known.devotion and not occupied.devotion then aura="devotion"
        else
            for _,key in ipairs(auraOrder) do
                if s.known[key] and not occupied[key] then aura=key break end
            end
        end
    end
    if aura~="off" and not occupied[aura] and s.hasAura==false and available(s,aura) then return aura,"AURA" end
    if s.pp and not s.ppBlessing and s.cfg.blessing=="auto" then return end
    local blessing=s.preferredBlessing or s.cfg.blessing
    if blessing~="off" and s.blessed==false and available(s,blessing) then return blessing,"BLESS" end
end

local function damageSeal(s)
    local choice=s.cfg.seal
    if s.echoBuild then return s.echoBuild end
    if choice=="auto" then
        if s.role=="shock" and s.known.righteous and not s.cfg.echo then return "righteous" end
        if s.cfg.role=="tank" and not s.cfg.offtank and not s.hold and s.known.furySeal
            and (not s.grouped or s.cfg.taunt) then return "furySeal" end
        local current=s.active=="command" or s.active=="righteous"
        local threshold=s.echoKnown and s.role=="ret" and 2.95 or 3.4
        if s.cfg.automatic then
            -- Never waste an active seal after a weapon swap. Re-evaluate
            -- at refresh time with confirmed gear and respect Echo cycling.
            if current and (s.cfg.echo or s.hold or not s.left or s.left>s.cfg.refresh
                or s.twoHand==nil or s.twoHand and not s.speed) then return s.active end
            choice=s.twoHand and s.speed and s.speed>=threshold and "command" or "righteous"
        else
            if current then return s.active end
            choice=s.speed and s.speed>=threshold and s.twoHand~=false and "command" or "righteous"
        end
    end
    if s.known[choice] then return choice end
    if s.known.righteous then return "righteous" end
    if s.known.command and (not s.cfg.automatic or s.twoHand or s.cfg.seal~="auto") then return "command" end
end

local function support(s)
    if s.cfg.seal~="auto" or s.echoBuild or not s.combat or s.hold or (s.ttk and s.ttk<6) then return end
    if s.active and s.active~="righteous" and s.active~="command" and s.active~="crusader" then return end
    if s.cfg.role=="tank" and s.cfg.taunt and s.grouped then return end
    if s.cfg.strategy=="aoe" and not s.cfg.offtank and s.pack and s.shieldEquipped and s.known.furySeal then
        return "furySeal","GUARD"
    end
    if s.cfg.strategy=="speed" then return end
    if s.cfg.survival and s.health and s.health<.60 and s.known.lightSeal then return "lightSeal","LIGHT" end
    local fraction=s.cfg.strategy=="sustain" and .52 or .28
    if s.mana and s.maximum and s.mana/s.maximum<fraction and s.known.wisdomSeal then
        return "wisdomSeal","WISDOM"
    end
end

local function stackCount(s,key)
    if s.echoStacks then return s.echoStacks[key] end
    if key=="command" then return s.commandStacks end
    if key=="righteous" then return s.righteousStacks end
end
local function echoSwap(s,preferred)
    if not s.cfg.echo or s.role=="tank" or s.echoKnown==false or s.hold or s.twistGuard
        or not preferred or s.active~=preferred then return end
    local other=s.echoOther
    if not other then
        if preferred=="command" then other="righteous"
        elseif preferred=="righteous" then other="command"
        elseif preferred=="wisdomSeal" or preferred=="lightSeal" or preferred=="justiceSeal" then
            other=s.known.righteous and "righteous" or "command"
        end
    end
    local count=stackCount(s,preferred)
    if other and s.known[other] and count and count>=(s.cfg.echoAt or 3) and stackCount(s,other)==0 then
        return other
    end
end
function ns.MatchedEchoCast(s,key)
    -- A higher-priority heal or interrupt can temporarily cover a swap.
    -- Accept only the configured pair and a fully readable stack threshold.
    return s.cfg.seal~="manual" and echoSwap(s,damageSeal(s))==key
end

-- Restrict live spell queries to candidates for this particular pull.
function ns.CheckSeals(s,check)
    if s.active==nil or s.cfg.seal=="manual" or closing(s) then return end
    if s.echoReturn then check(s,s.echoReturn) end
    if s.twistGuard then return end
    if s.resumeDamage then
        local preferred=damageSeal(s)
        if preferred then check(s,preferred) end
        return
    end
    if s.cfg.seal=="auto" and s.active and s.active~="righteous"
        and s.active~="command" and s.active~="crusader" then return end
    local utility=support(s)
    if utility then check(s,utility) end
    if s.cfg.opener and ns.Long(s) and not s.mark and s.cool.judge and s.active~="crusader" then
        check(s,"crusader")
    end
    local preferred=damageSeal(s)
    if preferred and (preferred~=s.active or s.left and s.left<=s.cfg.refresh) then check(s,preferred) end
    local other=echoSwap(s,preferred)
    if other then
        check(s,other)
        if s.cfg.twistMode~="mana" then s.cost[preferred]=ns.SpellCost(s.known[preferred]) end
    end
end

local function sealPlan(s)
    if s.active==nil or s.cfg.seal=="manual" then return end
    if s.echoReturn and available(s,s.echoReturn) and s.cost[s.echoReturn] and not saving(s,s.echoReturn) then
        return s.echoReturn,"ECHO_BACK"
    end
    if s.twistGuard then return end
    if s.resumeDamage then
        local preferred=damageSeal(s)
        if preferred and s.cost[preferred] and not saving(s,preferred) then return preferred,"SEAL" end
        return
    end
    local utility,why=support(s)
    if available(s,utility) and not saving(s,utility) then return utility,why end
    if s.cfg.seal=="auto" and s.active and s.active~="righteous"
        and s.active~="command" and s.active~="crusader" then return end
    local preferred=damageSeal(s)
    -- A visible Crusader debuff, including another Paladin's, suppresses
    -- another opener. A fresh success waits for aura delivery before retry.
    local needsMark=not s.mark and (not s.judged or s.mark==false and s.retryMark)
    if ns.Long(s) and s.cfg.opener and preferred~="furySeal" and needsMark and s.known.judge and s.known.crusader
        and (not s.targetHP or s.targetHP>.35) and not saving(s,"crusader") then
        if s.active=="crusader" then return "crusader","OPEN" end
        if s.cool.judge==true and available(s,"crusader") then return "crusader","OPEN" end
    end
    if not preferred then return end
    local other=echoSwap(s,preferred)
    if other and not saving(s,other) then
        -- In fast mode budget for the return trip before proposing a swap.
        local back=s.cfg.twistMode=="mana" and 0 or s.cost[preferred]
        if not s.echoStacks or back and s.cost[other] and s.mana and s.mana-s.cost[other]-back>=(s.floor or 0) then
            return other,"ECHO"
        end
    end
    return preferred,"SEAL"
end

local function area(s)
    if s.hold or s.areaBlocked or not s.melee or not (s.pack or s.pack==nil and s.cfg.mode=="pack") then return end
    if s.shieldEquipped and s.holyShieldUp==false and available(s,"holyShield") and not saving(s,"holyShield") then
        return "holyShield","BLOCK"
    end
    if s.nearbyControl then return end
    local count=s.enemies or 3
    local worth=(not s.ttk or s.ttk>=policy(s).area or count>=4)
    local cost=s.cost.consecrate
    if cost and s.maximum and cost/s.maximum>.09*count and s.cfg.strategy~="aoe" then worth=false end
    if worth and available(s,"consecrate") and not saving(s,"consecrate") then return "consecrate","AREA" end
    if worth and s.undeadOrDemon and s.moving==false and available(s,"holyWrath")
        and s.cost.holyWrath and not saving(s,"holyWrath") then return "holyWrath","WRATH" end
    if s.twoHand~=true and available(s,"cleave") and not saving(s,"cleave") then return "cleave","AREA" end
end

-- Grouped Fury Judgement is a taunt, and is handled exclusively by the
-- explicit recovery rule. Auto recovery seals belong to the player.
local function mayJudge(s)
    if s.twistGuard or s.cfg.offtank and s.grouped and s.heldByPlayer~=true then return false end
    if s.active=="righteous" or s.active=="command" then return true end
    if s.active=="furySeal" then
        return s.cfg.role=="tank" and not s.grouped and not s.hold and not s.cfg.offtank
    end
    return s.cfg.seal==s.active and (s.active=="lightSeal" or s.active=="wisdomSeal" or s.active=="justiceSeal")
end

local function groundReady(s)
    if not s.cfg.ground or not s.combat or s.hold or s.pack or not s.melee or s.areaBlocked or s.nearbyControl
        or not s.mana or not s.maximum or not available(s,"consecrate") or not s.cost.consecrate then return end
    local floor=s.role=="tank" and s.cfg.tankMana or s.role=="shock" and s.cfg.shockMana or s.cfg.groundMana
    -- Preserve the shared leveling floor when Auto is choosing both the
    -- role and the leveling strategy. Explicit roles use their own floors.
    if s.cfg.automatic and s.cfg.role=="auto" and s.cfg.mode=="level" then floor=math.max(floor,s.cfg.groundMana) end
    return s.mana*100>=s.maximum*floor and not saving(s,"consecrate")
end
local function canFinish(s)
    return s.targetHP and s.targetHP<=.20 and available(s,"wrath")
        and (s.moving==false or s.instantWrath) and not saving(s,"wrath")
end

function ns.ShouldRest(s)
    if not s.cfg.rest or not s.restEnd or not s.mana or not s.maximum or s.combat then return false end
    return s.mana<math.max(s.floor or 0,s.maximum*policy(s).rest)
end

function ns.Choose(s)
    if s.pause then return nil,s.pause end
    local key,why=safety(s)
    if key then return key,why end
    if ns.ShouldRest(s) and not s.melee then return nil,"REST" end
    if not s.valid then return nil,"TARGET" end
    local stun=s.cfg.stun
    local pressure=s.lossRate and s.lossRate>=.06 and s.projected and s.projected<=.50
    if s.combat and s.cast and available(s,"stun") and
        (stun=="all" or stun~="off" and s.priorityCast or stun=="heals" and s.healing
        or stun=="smart" and (s.healing or pressure)) then
        return "stun",s.priorityCast and "PRIORITY_CAST" or s.healing and "STOPHEAL" or "STUN"
    end
    local dying=closing(s)
    local explicit=s.combat and (s.cfg.role=="tank" or s.cfg.role=="shock" or s.cfg.role=="ret")
    if not dying and not explicit and canFinish(s) then return "wrath","FINISH" end
    if not dying then
        key,why=preparation(s)
        if key then return key,why end
        if s.combat and not s.hold and s.cfg.role=="tank" and s.cfg.taunt and not s.cfg.offtank and s.lostAggro then
            if s.active=="furySeal" and available(s,"judge") and not saving(s,"judge") then return "judge","TAUNT" end
            if available(s,"swift") and not saving(s,"swift") then return "swift","TAUNT" end
        end
        if s.combat and s.role=="tank" and (s.cfg.role=="tank" or s.heldByPlayer) and not s.hold
            and s.melee and s.shieldEquipped and s.holyShieldUp==false and available(s,"holyShield")
            and not saving(s,"holyShield") then return "holyShield","BLOCK" end
        local seal,reason=sealPlan(s)
        if seal and available(s,seal) then
            if s.active~=seal then return seal,reason end
            if s.left and s.left<=s.cfg.refresh and (not s.ttk or s.ttk>s.left) then return seal,"REFRESH" end
        end
        if s.active=="crusader" and not s.twistGuard and not s.mark and (not s.judged or s.mark==false and s.retryMark)
            and available(s,"judge") and not saving(s,"judge") then
            return "judge","MARK"
        end
        if not explicit or s.role=="tank" then
            key,why=area(s)
            if key then return key,why end
        end
    end
    local conserve=false
    if not dying then
        local recover=s.cfg.strategy=="sustain" and s.regenAt and s.regenAt-s.now<=1.5
            and s.mana and s.mana<s.maximum*.65 and s.melee and not s.pack
        if recover and s.active and s.known[s.active] then
            if s.cfg.swings then return s.active,"REGEN" end
            return nil,"REGEN"
        end
        if s.arbiter and s.markLeft and s.markLeft<=3 and available(s,"strike") and not saving(s,"strike") then
            return "strike","EXTEND"
        end
        if mayJudge(s) and available(s,"judge") then
            if not saving(s,"judge") then return "judge","JUDGE" end
            conserve=true
        end
        if explicit and s.role~="tank" then
            key,why=area(s)
            if key then return key,why end
        end
        local ground=groundReady(s)
        if ground and s.role=="shock" then return "consecrate","GROUND" end
        if explicit and s.role~="tank" and canFinish(s) then return "wrath","FINISH" end
        if available(s,"strike") then
            if not saving(s,"strike") then return "strike","STRIKE" end
            conserve=true
        elseif not s.known.strike and available(s,"crusaderStrike") and not saving(s,"crusaderStrike") then
            return "crusaderStrike","CRUSADER"
        end
        if ground and s.role=="tank" then return "consecrate","GROUND" end
        if s.role~="tank" and (s.role=="shock" or s.cfg.retShock~=false)
            and available(s,"holyShock") and s.cost.holyShock and not saving(s,"holyShock") then
            return "holyShock","SHOCK"
        end
        if s.cfg.exorcism and s.undeadOrDemon and available(s,"exorcism") and not s.hold
            and (s.moving==false or s.instantExorcism or not s.combat and s.instantExorcism==nil) then
            if not saving(s,"exorcism") then return "exorcism","EXORCISE" end
            conserve=true
        end
        if ground then return "consecrate","GROUND" end
    end
    if s.cfg.swings and s.melee and s.active and s.known[s.active] then
        if dying then return s.active,"CLOSE" end
        if conserve or s.low then return s.active,"SAVE" end
        return s.active,"SWING"
    end
    return nil,s.melee==false and "RANGE" or "IDLE"
end

-- Only show a conditional follow-up if both actions are independently
-- confirmed and affordable together. Never promote a preview on a timer.
function ns.FollowUp(s,key,reason)
    if not (s.cfg.nextAction or s.cfg.momentumHUD) or not s.mana or not s.cost[key] then return end
    if s.cfg.momentumHUD and (not s.combat or not s.valid or not s.targetHP or s.targetHP<=.22
        or s.ttk and s.ttk<=4 or s.cast or not s.health or s.danger or s.active==nil
        or not s.left or s.left<=4 or s.pack) then return end
    local candidate
    if reason=="JUDGE" or reason=="AREA" or reason=="BLOCK" then candidate="strike"
    elseif reason=="STRIKE" and s.undeadOrDemon and not s.hold
        and (s.moving==false or s.instantExorcism) then candidate="exorcism" end
    if candidate and available(s,candidate) and s.cost[candidate] and
        s.mana-s.cost[key]-s.cost[candidate]>=(s.floor or 0) then
        if s.cfg.momentumHUD and reason=="JUDGE" and s.undeadOrDemon and not s.hold
            and (s.moving==false or s.instantExorcism)
            and available(s,"exorcism") and s.cost.exorcism
            and s.mana-s.cost[key]-s.cost[candidate]-s.cost.exorcism>=(s.floor or 0) then
            return candidate,"exorcism"
        end
        return candidate
    end
end
