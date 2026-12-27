local _,ns=...
local ranks=ns.ranks
local mana=Enum.PowerType.Mana

-- Keep restricted values out of comparisons, saved data and UI text.
local function readable(v)
    if not issecretvalue or issecretvalue(v) then return false end
    return v == nil or (canaccessvalue and canaccessvalue(v))
end

local function inspectable(t)
    return readable(t) and type(t) == "table" and canaccesstable and canaccesstable(t)
end

local function get(fn, ...)
    if not fn then return nil end
    local ok, value = pcall(fn, ...)
    if ok and readable(value) then return value end
    return nil
end

-- Only a successful query returning no cast confirms the player is idle.
local function idle(fn)
    if not fn then return nil end
    local ok, name = pcall(fn, "player")
    if not ok or not readable(name) then return nil end
    return name == nil
end

local function number(v)
    if readable(v) and type(v)=="number" and v>-math.huge and v<math.huge then return v end
    return nil
end

function ns.IsPaladin()
    if WOW_PROJECT_CAMELOT then
        if WOW_PROJECT_ID ~= WOW_PROJECT_CAMELOT then return false end
    else
        local version, _, _, interface = GetBuildInfo()
        if interface ~= 16001 or not version:match("^1%.60%.") then return false end
    end
    local _, class = UnitClass("player")
    if not readable(class) or class == nil then return nil end
    return class == "PALADIN"
end

ns.GetPublic=get
ns.Readable=readable
ns.Number=number

local function knownRank(ids)
    for i = #ids, 1, -1 do
        local base = ids[i]
        local id = number(get(C_Spell.GetOverrideSpell, base, 0, true))
        if id and id > 0 and id ~= base and get(C_SpellBook.IsSpellKnown, id)==true then
            return id, base
        end
        local learned=get(C_SpellBook.IsSpellKnown,base)
        if learned==true then return base,base end
    end
end

local watched, requests = {}, {}
local retryDelays = { 0.5, 2 }

local function requestData(id, request)
    request.attempts = request.attempts + 1
    request.pending = true
    C_Spell.RequestLoadSpellData(id)
end

local function retryData(id, request)
    local delay = retryDelays[request.attempts]
    if not delay or request.timer or request.pending then return end
    request.timer = C_Timer.NewTimer(delay, function()
        request.timer = nil
        if requests[id] == request then requestData(id, request) end
    end)
end

function ns.SpellLoaded(id, success)
    if not number(id) or not readable(success) then return false end
    local request = requests[id]
    if not request then return false end
    request.pending = false
    -- Even after the last failure, a late success can refresh the current ID.
    if success == true then return true end
    retryData(id, request)
    return false
end

function ns.RefreshBook()
    local book = { known = {}, labels = {}, icons = {}, order = {}, keys={}, auraIDs={}, heals={}, minHeal={} }
    ns.book = book
    -- Retain the retry budget only while the same effective ID lacks data.
    local previous = requests
    requests = {}
    if not (C_SpellBook and C_Spell and C_SpellBook.IsSpellKnown) then return end
    for key, ids in pairs(ranks) do
        local id, base = knownRank(ids)
        if id then
            book.known[key] = id
            book.order[key] = base
            book.keys[id],book.keys[base]=key,key
            local list={id}
            for _,rank in ipairs(ids) do
                if rank~=id then list[#list+1]=rank end
            end
            book.auraIDs[key]=list
            book.labels[key] = get(C_Spell.GetSpellName, id)
            -- GetSpellTexture returns the effective file ID before the original.
            -- A missing/invalid ID hides the suggestion until spell data loads.
            local fileID = number(get(C_Spell.GetSpellTexture, id))
            if fileID and fileID>0 then book.icons[key] = fileID end
            if (not book.icons[key] or not book.labels[key]) and C_Spell.RequestLoadSpellData then
                local request = requests[id] or previous[id] or { attempts = 0 }
                requests[id] = request
                if request.attempts == 0 then
                    requestData(id, request)
                else
                    -- A successful notification can precede the texture or name.
                    retryData(id, request)
                end
            end
        end
    end
    for id, request in pairs(previous) do
        if not requests[id] and request.timer then request.timer:Cancel() end
    end
    -- Ranks are discovered on spellbook changes, never in the frame loop.
    for key,amounts in pairs(ns.healBase) do
        local list={}
        book.heals[key]=list
        for rank,id in ipairs(ranks[key]) do
            if get(C_SpellBook.IsSpellKnown,id)==true then
                book.keys[id],book.minHeal[id]=key,amounts[rank]
                local icon=number(get(C_Spell.GetSpellTexture,id))
                if icon and icon>0 and get(C_Spell.GetOverrideSpell,id,0,true)==id then
                    list[#list+1]={id=id,rank=rank,base=amounts[rank],icon=icon}
                end
            end
        end
    end
    book.echo=get(C_SpellBook.IsSpellKnown,1310735)
    ns.WatchRange(ns.db.enabled)
end

function ns.WatchRange(enable)
    local nextWatch={}
    if enable then
        for k in pairs(ns.enemy) do
            local id=ns.book.known[k]
            if id then nextWatch[id]=true end
        end
        nextWatch.swing=true
    end
    local function toggle(id,on)
        if id=="swing" then
            if C_SwingTimer and C_SwingTimer.EnableRangeCheck then
                pcall(C_SwingTimer.EnableRangeCheck,Enum.PlayerSwingType.MainHand,on)
            end
        elseif C_Spell and C_Spell.EnableSpellRangeCheck then
            pcall(C_Spell.EnableSpellRangeCheck,id,on)
        end
    end
    for id in pairs(watched) do if not nextWatch[id] then toggle(id,false) end end
    for id in pairs(nextWatch) do if not watched[id] then toggle(id,true) end end
    watched=nextWatch
end

local function healthFraction(unit)
    if not C_Secrets or get(C_Secrets.ShouldUnitHealthMaxBeSecret,unit)~=false then return end
    local current=number(get(UnitHealth,unit,false))
    if not current or not (current>0 and current<math.huge) then return end
    local maximum=number(get(UnitHealthMax,unit))
    if maximum and maximum>=current and maximum<math.huge then return current/maximum,maximum-current,maximum end
end

-- The two flags are public. Only read optional animation times if the
-- cooldown permission and each field are explicitly readable.
local function ready(id,s,key)
    local cd=get(C_Spell.GetSpellCooldown,id)
    if not inspectable(cd) or not readable(cd.isActive) or not readable(cd.isEnabled) then return end
    if s and cd.isActive==true and cd.isEnabled==true and C_Secrets and
        (key=="judge" or key=="strike" or key=="consecrate" or key=="holyShield" or key=="stun")
        and get(C_Secrets.ShouldSpellCooldownBeSecret,id)==false then
        local start,duration=number(cd.startTime),number(cd.duration)
        local rate=number(cd.modRate)
        if start and duration and start>0 and duration>0 and duration<180 and (not rate or rate==1) then
            local at=start+duration
            if key=="stun" and at>s.now then s.stunEnd=at end
            if at>s.now and (not s.cdEnd or at<s.cdEnd) then
                s.cdEnd,s.cdSpan,s.cdKey=at,duration,key
            end
        end
    end
    if cd.isEnabled == false or cd.isActive == true then return false end
    if cd.isEnabled == true and cd.isActive == false then return true end
end

-- A missing aura, an aura with no duration, and unreadable data are
-- separate states. Never use an unknown result to infer a missing buff.
function ns.DefenseStatus(key)
    local id=ns.book.known[key]
    if not id then return ns.L.notLearned end
    if key~="hands" and ns.last and ns.last.forbearance then return ns.L.lockedOut end
    local r=ready(id)
    return r==nil and ns.L.missing or r and ns.L.ready or ns.L.cooling
end
local function aura(ids,unit)
    if not ids then return false end
    if not C_Secrets or not C_UnitAuras then return end
    local query=C_UnitAuras.GetPlayerAuraBySpellID
    if unit then query=C_UnitAuras.GetUnitAuraBySpellID end
    if not query then return end
    local uncertain=false
    for _,id in ipairs(ids) do
        if get(C_Secrets.ShouldSpellAuraBeSecret,id)~=false then
            uncertain=true
        else
            local ok,a
            if unit then ok,a=pcall(query,unit,id) else ok,a=pcall(query,id) end
            if not ok or not readable(a) then uncertain=true
            elseif a~=nil then
                if not inspectable(a) then return end
                local expiry=number(a.expirationTime)
                if not expiry or expiry<=0 or expiry==math.huge then expiry=nil end
                return true,expiry,number(a.applications),number(a.duration)
            end
        end
    end
    if not uncertain then return false end
end

local function any(a,b,c)
    if a or b or c then return true end
    if a==false and b==false and c==false then return false end
end
local function stacks(id)
    local found,_,count=aura({id})
    if found==false then return 0 end
    if count and count>=0 and count<=3 then return count end
end

local function dispellable()
    if not C_Secrets or not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex then return end
    local physical
    for i=1,40 do
        if get(C_Secrets.ShouldUnitAuraIndexBeSecret,"player",i,"HARMFUL")~=false then break end
        local data=get(C_UnitAuras.GetAuraDataByIndex,"player",i,"HARMFUL")
        if not inspectable(data) then break end
        local kind=data.dispelName
        if readable(kind) then
            if kind=="Magic" and ns.book.known.cleanse then return kind end
            if kind=="Poison" or kind=="Disease" then physical=kind end
        end
    end
    return physical
end

-- Invalidate on UNIT_AURA, book and restriction changes, and world transitions.
local buffs,mark
function ns.InvalidateBuffs(unit)
    if unit~="target" then buffs=nil end
    if unit~="player" then mark=nil end
end
local function readMark(s)
    if not s.known.crusader or not s.cfg.opener then return end
    if mark and mark.expires and mark.expires<=s.now then mark=nil end
    if not mark then
        local found,expires=aura(ns.crusaderMarks,"target")
        mark={found=found,expires=expires}
    end
    s.mark=mark.found
    if s.mark and mark.expires and mark.expires>s.now then
        s.markEnd=mark.expires
        s.markLeft=mark.expires-s.now
    end
end
local procIDs={{20007},{17152},{20050,20052,20053,20054,20055},{20128,20131,20132,20133,20134}}
local function readBuffs(s,now)
    -- A health or cooldown event may win the race with the expiry timer.
    if buffs and (buffs.expires and buffs.expires<=now or buffs.forbearanceEnd and buffs.forbearanceEnd<=now
        or buffs.procEnd and buffs.procEnd<=now or buffs.blessingEnd and buffs.blessingEnd<=now
        or buffs.holyShieldEnd and buffs.holyShieldEnd<=now) then buffs=nil end
    if not buffs then
        local ids=ns.book.auraIDs
        local b={active=false}
        for _,k in ipairs(ns.seals) do
            local found,expiry,_,duration=aura(ids[k])
            if found then
                b.active,b.expires=k,expiry
                if duration and duration>0 and duration<math.huge then b.span=duration end
                break
            end
            if found==nil then b.active=nil end
        end
        if not s.combat then
            -- Respect concentration/resistance auras, group blessings and temporary protections.
            if s.cfg.aura~="off" then
                b.hasAura=any(aura(ids.devotion),aura(ids.retribution),aura({19746,20218,19876,19895,19896,19888,19897,19898,19891,19899,19900}))
            end
            if s.cfg.blessing~="off" then
                local other=aura({20911,20912,20913,20914,25782,25916,25894,25918,25898,25899,1022,5599,10278,1044,6940,20729})
                local might,mEnd=aura(ids.might)
                local wisdom,wEnd=aura(ids.wisdom)
                local kings,kEnd=aura({20217})
                b.blessed=any(might,wisdom,any(kings,other,false))
                if other==false and s.cfg.renew then
                    b.blessingEnd=({might=mEnd,wisdom=wEnd,kings=kEnd})[s.preferredBlessing]
                end
            end
            if ids.rf and s.cfg.furyAlert then b.rfUp=aura(ids.rf) end
        end
        if s.combat and s.cfg.procs then
            for _,list in ipairs(procIDs) do
                local on,at,count=aura(list)
                if on and at and at>now then
                    local tex=number(get(C_Spell.GetSpellTexture,list[1]))
                    if tex and tex>0 then
                        b.procIcon,b.procEnd,b.procCount=tex,at,count
                        break
                    end
                end
            end
        end
        b.bubble=any(aura(ids.shield),aura(ids.protection),false)
        if ids.shield or ids.protection or ids.bulwark then
            local unit=C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID and "player" or nil
            b.forbearance,b.forbearanceEnd=aura({25771},unit)
        end
        if ids.holyShield then b.holyShieldUp,b.holyShieldEnd=aura(ids.holyShield) end
        if s.cfg.dispel and (ids.purify or ids.cleanse) then b.dispel=dispellable() end
        if s.echoKnown and (s.cfg.echo or s.cfg.echoMeter) and ids.command and ids.righteous then
            b.commandStacks,b.righteousStacks=stacks(1311703),stacks(1311704)
        end
        buffs=b
    end
    for key,v in pairs(buffs) do s[key]=v end
    if s.blessingEnd then
        s.blessingRefresh=s.blessingEnd-120
        if now>=s.blessingRefresh then s.blessed=false end
    end
    if s.expires then
        if s.expires<=now then s.active,s.expires=nil,nil
        else s.left=s.expires-now end
    end
end

local function checkMana(s)
    if not C_Secrets or get(C_Secrets.ShouldUnitPowerBeSecret,"player",mana)~=false or
       get(C_Secrets.ShouldUnitPowerMaxBeSecret,"player",mana)~=false then return end
    local value=number(get(UnitPower,"player",mana))
    local max=number(get(UnitPowerMax,"player",mana))
    if value and max and max>0 and max<math.huge and value>=0 and value<=max then
        s.mana,s.maximum=value,max
    end
end

local function cost(id)
    if not C_Spell or not id then return end
    local rows=get(C_Spell.GetSpellPowerCost,id)
    if not inspectable(rows) then return end
    for _,row in ipairs(rows) do
        if inspectable(row) and number(row.type)==mana and readable(row.hasRequiredAura)
            and (row.hasRequiredAura==true or number(row.requiredAuraID)==0) then
            local price=number(row.cost) or number(row.minCost)
            if price and price>=0 and price<math.huge then return price end
        end
    end
end

ns.SpellCost=cost
local function check(s,key)
    local id=s.known[key]
    if not id or not ns.book.icons[key] then return end
    local range=true
    if ns.enemy[key] then range=get(C_Spell.IsSpellInRange,id,"target") end
    if key=="stun" then s.stunRange=range end
    if key=="strike" and s.melee==nil then s.melee=range end
    s.cool[key]=ready(id,s,key)
    if range~=true or s.cool[key]~=true or not C_Spell.IsSpellUsable then return end
    local ok,usable,low=pcall(C_Spell.IsSpellUsable,id)
    if not ok or not readable(usable) or not readable(low) then return end
    if low then s.low=true return end
    if usable~=true then return end
    local amount=s.cost[key] or cost(id)
    s.cost[key]=amount
    if not amount or not s.mana or amount<=s.mana then s.ready[key]=true end
end

local function enemyCast(s,now)
    local fn=UnitCastingInfo
    for i=1,2 do
        if not fn then return end
        local ok,name,_,_,_,ends,_,a,b,c=pcall(fn,"target")
        if not ok or not readable(name) then return end
        if name then
            local flag,id=b,c
            if i==2 then flag,id=a,b end
            local stop=number(ends)
            if stop and stop<=now*1000 then return end
            local spellID=number(id)
            s.castID=spellID
            if stop then s.castEnd=stop/1000 end
            if not readable(flag) or flag~=false then return end
            s.cast=true
            s.healing=ns.IsHealingCast(name,spellID)
            s.priorityCast=spellID and s.cfg.dangerIDs and s.cfg.dangerIDs[spellID]==true
            return
        end
        fn=UnitChannelInfo
    end
end

-- Offer cheaper ranks only for stable out-of-combat self-healing. Require
-- a learned, individually usable rank covering the readable deficit.
local function economy(s,key)
    if not s.cfg.economy or s.combat or not s.missing or not s.mana or s.health<=.20 then return end
    local top=s.cost[key]
    if not top or not ns.book.heals[key] then return end
    for _,row in ipairs(ns.book.heals[key]) do
        if row.id~=s.known[key] and row.base>=s.missing then
            local amount=cost(row.id)
            if amount and amount>0 and amount<top and amount<=s.mana and ready(row.id)
                and get(C_Spell.IsSpellUsable,row.id)==true then
                s.ranks=s.ranks or {}
                s.ranks[key]=row
                s.ready[key]=true
                return
            end
        end
    end
end
function ns.Resolve(s,key)
    if not key then return end
    local rank=s.ranks and s.ranks[key]
    local label=ns.book.labels[key] or ("#"..s.known[key])
    if rank then return rank.id,rank.icon,label.."  "..ns.L.rankShort:format(rank.rank) end
    return s.known[key],ns.book.icons[key],label
end

local function survival(s)
    if not s.cfg.survival then return end
    if s.cfg.adaptiveMana and s.cfg.reserve>0 or s.danger then
        s.cost.holy=cost(s.known.holy)
        s.cost.flash=cost(s.known.flash)
    end
    if s.combat and s.role=="tank" and s.shieldEquipped and s.projected and s.projected<=.35 then check(s,"bulwark") end
    if s.danger then
        s.flashBase=ns.book.minHeal[s.known.flash]
        check(s,"holy") check(s,"flash")
        economy(s,"holy") economy(s,"flash")
        if s.combat and s.projected<=.18 then
            check(s,"shield") check(s,"protection") check(s,"hands")
        end
    end
    if s.dispel then check(s,"purify") check(s,"cleanse") end
end

-- Only the event loop lends scratch buffers. Tests and independent callers
-- receive their own snapshot. Reports copy plain fields, never these tables.
local function empty(t)
    if not t then return {} end
    for key in pairs(t) do t[key]=nil end
    return t
end
function ns.Snapshot(judged,hold,buffer)
    local now=GetTime()
    local s=buffer or {}
    local readySet,cool,costs=empty(s.ready),empty(s.cool),empty(s.cost)
    empty(s)
    s.ready,s.cool,s.cost=readySet,cool,costs
    s.cfg,s.known,s.judged,s.hold=ns.db,ns.book.known,judged,hold
    s.echoKnown=ns.book.echo==true
    s.now,s.combat,s.valid=now,InCombatLockdown(),false
    if get(UnitIsDeadOrGhost,"player")~=false or get(IsMounted)~=false then
        s.pause="HIDDEN" ns.ResetTracking("hidden") return s
    end
    s.valid=get(UnitExists,"target")==true and get(UnitCanAttack,"player","target")==true
        and get(UnitIsDeadOrGhost,"target")==false and get(UnitIsPlayer,"target")==false
    checkMana(s)
    s.role=ns.CombatRole(s.known,ns.loadout and ns.loadout.shield)
    s.preferredBlessing=s.cfg.blessing
    if s.preferredBlessing=="auto" then
        s.preferredBlessing=s.role=="tank" and s.known.kings and "kings" or s.role=="shock" and s.known.wisdom and "wisdom" or "might"
    end
    readBuffs(s,now)
    s.health,s.missing=healthFraction("player")
    local speed=number(get(GetUnitSpeed,"player"))
    if speed then s.moving=speed>0 end
    if s.valid then
        s.targetHP,s.targetMissing,s.enemyMax=healthFraction("target")
        local class=get(UnitClassification,"target")
        s.worldBoss=class=="worldboss"
        s.elite=class=="elite" or class=="rareelite" or s.worldBoss
        s.speed=number(get(UnitAttackSpeed,"player"))
        if C_SwingTimer and Enum.PlayerSwingType then
            s.melee=get(C_SwingTimer.IsTargetWithinSwingRange,Enum.PlayerSwingType.MainHand)
        end
        if s.melee==nil and s.known.strike then s.melee=get(C_Spell.IsSpellInRange,s.known.strike,"target") end
        readMark(s)
    end
    ns.Track(s,now)
    ns.EchoSnapshot(s)
    ns.PartySnapshot(s)
    if not idle(UnitCastingInfo) or not idle(UnitChannelInfo) then s.pause="BUSY" return s end
    survival(s)
    s.floor=ns.Reserve(s)
    if not s.valid then return s end
    if s.combat and (s.cfg.stun~="off" and s.known.stun or s.cfg.warnings or s.encounter or s.pull) then
        enemyCast(s,now)
        if s.cast and s.cfg.stun~="off" then check(s,"stun") end
    end
    if not s.combat then
        if s.hasAura==false then
            check(s,"devotion") check(s,"retribution") check(s,"sanctity") check(s,"concentration") check(s,"resistance")
        end
        if s.blessed==false then check(s,s.preferredBlessing) end
    end
    check(s,"judge") check(s,"strike")
    if s.cfg.offtank and s.grouped and s.heldByPlayer~=true then s.ready.judge=nil s.cool.judge=false end
    if not s.known.strike then check(s,"crusaderStrike") end
    if s.role~="tank" then check(s,"holyShock") end
    if s.lostAggro and s.cfg.taunt and s.cfg.role=="tank" then check(s,"swift") end
    ns.CheckSeals(s,check)
    if s.targetHP and s.targetHP<=.20 then check(s,"wrath") end
    if s.role=="tank" and s.combat and s.shieldEquipped and s.holyShieldUp==false and not s.pack then check(s,"holyShield") end
    if s.cfg.ground and s.melee and not s.pack and s.combat then check(s,"consecrate") end
    if s.pack and s.melee then
        check(s,"consecrate")
        if s.twoHand~=true then check(s,"cleave") end
        if s.shieldEquipped and s.holyShieldUp==false then check(s,"holyShield") end
    end
    if (s.cfg.exorcism and s.known.exorcism or s.pack and s.known.holyWrath) and C_Secrets and get(C_Secrets.ShouldUnitIdentityBeSecret,"target")==false and UnitCreatureType then
        local ok,_,kind=pcall(UnitCreatureType,"target")
        if ok and number(kind) and (kind==3 or kind==6) then
            s.undeadOrDemon=true
            if s.cfg.exorcism then check(s,"exorcism") end
            if s.pack and s.melee then check(s,"holyWrath") end
        end
    end
    return s
end
