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

-- get() already rejects inaccessible return values. Table fields and
-- raw event arguments still go through the independent number() guard.
local function publicNumber(v)
    if type(v)=="number" and v>-math.huge and v<math.huge then return v end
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
        local id = publicNumber(get(C_Spell.GetOverrideSpell, base, 0, true))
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
            local fileID = publicNumber(get(C_Spell.GetSpellTexture, id))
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
                local icon=publicNumber(get(C_Spell.GetSpellTexture,id))
                if icon and icon>0 and get(C_Spell.GetOverrideSpell,id,0,true)==id then
                    list[#list+1]={id=id,rank=rank,base=amounts[rank],icon=icon}
                end
            end
        end
    end
    book.echo=get(C_SpellBook.IsSpellKnown,1310735)
    if book.known.exorcism then
        local spell=get(C_Spell.GetSpellInfo,book.known.exorcism)
        if inspectable(spell) and number(spell.castTime) then book.instantExorcism=spell.castTime==0 end
    end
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
    local current=publicNumber(get(UnitHealth,unit,false))
    if not current or not (current>0 and current<math.huge) then return end
    local maximum=publicNumber(get(UnitHealthMax,unit))
    if maximum and maximum>=current and maximum<math.huge then return current/maximum,maximum-current,maximum end
end

-- An independently readable, unscaled percentage can qualify an execute.
-- Forever may return a secret even for an otherwise public target.
local function targetPercent()
    if not C_Secrets or get(C_Secrets.ShouldUnitHealthMaxBeSecret,"target")~=false then return end
    local fraction=publicNumber(get(UnitHealthPercent,"target",false))
    if fraction and fraction>0 and fraction<=1 then return fraction end
end
local function exorcismTarget()
    if not C_Secrets or get(C_Secrets.ShouldUnitIdentityBeSecret,"target")~=false or not UnitCreatureType then return end
    local ok,name,id=pcall(UnitCreatureType,"target")
    if not ok or not readable(id) then return end
    if id~=nil then return id==3 or id==6 end
    if not readable(name) or type(name)~="string" or name=="" or not C_CreatureInfo then return end
    for _,kind in ipairs({3,6}) do
        local info=get(C_CreatureInfo.GetCreatureTypeInfo,kind)
        if inspectable(info) and number(info.id)==kind and readable(info.name) and info.name==name then return true end
    end
end

-- History is for planning only. It cannot turn an unavailable spell into
-- a live recommendation or establish the presence of a hidden aura.
local castAt={}
function ns.NoteCast(key) castAt[key]=GetTime() end
function ns.ClearCasts() castAt={} end
local function remember(store,key,duration)
    if type(ns.db[store])~="table" then ns.db[store]={} end
    ns.db[store][key]=duration
end
local function estimatedEnd(store,key,now)
    local duration=type(ns.db[store])=="table" and number(ns.db[store][key])
    local at=castAt[key]
    if at and duration and duration>1.6 and duration<=3600 and at+duration>now then return at+duration,duration end
end

-- The two flags are public. Only read optional animation times if the
-- cooldown permission and each field are explicitly readable.
local function ready(id,s,key)
    local cd=get(C_Spell.GetSpellCooldown,id)
    if not inspectable(cd) or not readable(cd.isActive) or not readable(cd.isEnabled) then return end
    if s and cd.isActive==true and cd.isEnabled==true and C_Secrets
        and get(C_Secrets.ShouldSpellCooldownBeSecret,id)==false and readable(cd.isOnGCD)
        and readable(cd.modRate) and readable(cd.duration) and readable(cd.startTime) then
        local start,duration=number(cd.startTime),number(cd.duration)
        local rate=number(cd.modRate)
        local at
        if (cd.modRate==nil or rate==1) and start and duration and start>0 and duration>0 and duration<=3600 then
            at=start+duration
            if at>s.now and start<=s.now and duration>1.6 and not cd.isOnGCD then
                remember("learnedCD",key,duration)
            end
        elseif cd.duration==nil and cd.startTime==nil and not cd.isOnGCD and (not rate or rate==1) then
            at,duration=estimatedEnd("learnedCD",key,s.now)
        end
        if at and at>s.now then
            s.availableAt[key]=at
            if cd.isOnGCD then s.gcdEnd=at end
            if key=="stun" then s.stunEnd=at end
            if not s.cdEnd or at<s.cdEnd then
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
                local source=readable(a.sourceUnit) and type(a.sourceUnit)=="string" and a.sourceUnit or nil
                return true,expiry,number(a.applications),number(a.duration),source,
                    readable(a.expirationTime) and a.expirationTime==nil
            end
        end
    end
    if not uncertain then return false end
end

local function any(a,b,c)
    if a or b or c then return true end
    if a==false and b==false and c==false then return false end
end
local stackIDs={}
local function stacks(id)
    local ids=stackIDs[id]
    if not ids then ids={id} stackIDs[id]=ids end
    local found,expiry,count=aura(ids)
    if found==false then return 0 end
    if count and count>=0 and count<=3 then return count,expiry end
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
local auraKeys={"devotion","retribution","sanctity","concentration","resistance","other"}
local otherAuras={19876,19895,19896,19888,19897,19898}
local function readAuras(s,b,ids)
    local occupied={}
    b.occupiedAuras,b.hasAura=occupied,false
    for _,key in ipairs(auraKeys) do
        local found,_,_,_,source=aura(ids[key] or ranks[key] or otherAuras)
        if found==nil then b.hasAura=nil return end
        if found then
            occupied[key]=true
            -- Only a confirmed aura from someone else leaves our slot free.
            -- An absent source token is not evidence of a free slot.
            local other=source and (source:match("^party%d+$") or source:match("^raid%d+$"))
            if not (s.grouped and other) then
                b.hasAura=true
                if source=="player" then b.ownAura=key end
            end
        end
    end
    local assigned=s.ppAura or s.raidAura
    if s.cfg.aura=="auto" and b.ownAura and assigned and assigned~="off" and not occupied[assigned] then
        b.hasAura=false
    end
end
local temporaryIDs={1022,5599,10278,1044,6940,20729}
local otherBlessings={20911,20912,20913,20914,25899,25895,1038,19977,19978,19979,25890}
local greaterMightIDs,greaterWisdomIDs,greaterKingsIDs={25782,25916},{25894,25918},{25898}
local function readBlessings(s,b)
    b.temporaryBlessing=aura(temporaryIDs)
    -- Only recheck the long blessing families in combat if a temporary
    -- blessing was actually seen and its absence is now readable.
    if s.combat and (b.temporaryBlessing~=false or not ns.RestorePending()) then return end
    local other=any(b.temporaryBlessing,aura(otherBlessings),false)
    local ids=ns.book.auraIDs
    local might,mEnd=aura(ids.might or ranks.might)
    local wisdom,wEnd=aura(ids.wisdom or ranks.wisdom)
    local kings,kEnd=aura(ids.kings or ranks.kings)
    local greaterMight=aura(greaterMightIDs)
    local greaterWisdom=aura(greaterWisdomIDs)
    local greaterKings=aura(greaterKingsIDs)
    local greater=any(greaterMight,greaterWisdom,greaterKings)
    if s.cfg.blessing=="auto" and s.ppBlessing then
        local assigned=s.ppBlessing
        local normal=({might=might,wisdom=wisdom,kings=kings})[assigned]
        greater=({might=greaterMight,wisdom=greaterWisdom,kings=greaterKings})[assigned]
        b.blessed=any(normal,greater,b.temporaryBlessing)
        other=b.temporaryBlessing
    else
        b.blessed=any(might,wisdom,any(kings,other,greater))
    end
    if other==false and greater==false and s.cfg.renew then
        b.blessingEnd=({might=mEnd,wisdom=wEnd,kings=kEnd})[s.preferredBlessing]
    end
end
local function readBuffs(s,now)
    -- A health or cooldown event may win the race with the expiry timer.
    if buffs and (buffs.expires and buffs.expires<=now or buffs.forbearanceEnd and buffs.forbearanceEnd<=now
        or buffs.procEnd and buffs.procEnd<=now or buffs.blessingEnd and buffs.blessingEnd<=now
        or buffs.holyShieldEnd and buffs.holyShieldEnd<=now or buffs.echoEnd and buffs.echoEnd<=now) then buffs=nil end
    if not buffs then
        local ids=ns.book.auraIDs
        local b={active=false}
        for _,k in ipairs(ns.seals) do
            local found,expiry,_,duration,_,missingExpiry=aura(ids[k])
            if found then
                b.active,b.expires=k,expiry
                if duration and duration>0 and duration<=3600 then
                    b.span=duration
                    remember("learnedSeal",k,duration)
                end
                if missingExpiry then b.estimatedSealEnd,b.span=estimatedEnd("learnedSeal",k,now) end
                break
            end
            if found==nil then b.active=nil end
        end
        if s.cfg.blessing~="off" and (not s.combat or s.cfg.rebless) then readBlessings(s,b) end
        if not s.combat then
            if s.cfg.aura~="off" then readAuras(s,b,ids) end
            if ids.rf and s.cfg.furyAlert then b.rfUp=aura(ids.rf) end
        end
        if s.combat and s.cfg.procs and s.cfg.cockpit~="minimal" and not ns.nativeProcsOn then
            ns.ReadProcHUD(b,now,aura)
        end
        b.bubble=any(aura(ids.shield),aura(ids.protection),false)
        if ids.shield or ids.protection or ids.bulwark then
            local unit=C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID and "player" or nil
            b.forbearance,b.forbearanceEnd=aura({25771},unit)
        end
        if ids.holyShield then b.holyShieldUp,b.holyShieldEnd=aura(ids.holyShield) end
        if s.cfg.dispel and (ids.purify or ids.cleanse) then b.dispel=dispellable() end
        if s.echoKnown and (s.cfg.echo or s.cfg.echoMeter) then
            b.echoStacks,b.echoExpires={},{}
            for key,id in pairs(ns.echoIDs) do
                if ids[key] then
                    local n,at=stacks(id)
                    if not at or at>now then
                        b.echoStacks[key],b.echoExpires[key]=n,at
                        if at and (not b.echoEnd or at<b.echoEnd) then b.echoEnd=at end
                    end
                end
            end
            b.commandStacks,b.righteousStacks=b.echoStacks.command,b.echoStacks.righteous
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
    local value=publicNumber(get(UnitPower,"player",mana))
    local max=publicNumber(get(UnitPowerMax,"player",mana))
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
    local future=s.cfg.cockpit=="advanced" and s.availableAt[key]
    if range~=true or (s.cool[key]~=true and not future) or not C_Spell.IsSpellUsable then return end
    local ok,usable,low=pcall(C_Spell.IsSpellUsable,id)
    if not ok or not readable(usable) or not readable(low) then return end
    if low then s.low=true return end
    if usable~=true then return end
    local amount=s.cost[key] or cost(id)
    s.cost[key]=amount
    if not amount or not s.mana or amount<=s.mana then
        if s.cool[key] then s.ready[key]=true
        elseif future then s.future[key]=future end
    end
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
    local availableAt,future=empty(s.availableAt),empty(s.future)
    empty(s)
    s.availableAt,s.future=availableAt,future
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
    ns.PartySnapshot(s)
    s.preferredBlessing=s.cfg.blessing
    if s.preferredBlessing=="auto" then
        s.preferredBlessing=s.ppBlessing or (s.role=="tank" and s.known.kings and "kings" or s.role=="shock" and s.known.wisdom and "wisdom" or "might")
    end
    readBuffs(s,now)
    s.health,s.missing=healthFraction("player")
    local speed=publicNumber(get(GetUnitSpeed,"player"))
    if speed then s.moving=speed>0 end
    if s.valid then
        s.targetHP,s.targetMissing,s.enemyMax=healthFraction("target")
        if not s.targetHP and s.known.wrath then s.targetHP=targetPercent() end
        local class=get(UnitClassification,"target")
        s.worldBoss=class=="worldboss"
        s.elite=class=="elite" or class=="rareelite" or s.worldBoss
        s.speed=publicNumber(get(UnitAttackSpeed,"player"))
        if C_SwingTimer and Enum.PlayerSwingType then
            s.melee=get(C_SwingTimer.IsTargetWithinSwingRange,Enum.PlayerSwingType.MainHand)
        end
        if s.melee==nil and s.known.strike then s.melee=get(C_Spell.IsSpellInRange,s.known.strike,"target") end
        readMark(s)
    end
    ns.Track(s,now)
    s.instantExorcism=ns.book.instantExorcism
    ns.EchoSnapshot(s)
    if not idle(UnitCastingInfo) or not idle(UnitChannelInfo) then s.pause="BUSY" return s end
    survival(s)
    if ns.ReadDefensiveHUD then ns.ReadDefensiveHUD(s,check) end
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
    if s.twistGuard or s.cfg.offtank and s.grouped and s.heldByPlayer~=true then
        s.ready.judge,s.cool.judge,s.future.judge=nil,false,nil
    end
    if not s.known.strike then check(s,"crusaderStrike") end
    if s.role=="shock" or s.role=="ret" and s.cfg.retShock~=false then check(s,"holyShock") end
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
    if (s.cfg.exorcism and s.known.exorcism or s.pack and s.known.holyWrath) and exorcismTarget() then
        s.undeadOrDemon=true
        if s.cfg.exorcism then check(s,"exorcism") end
        if s.pack and s.melee then check(s,"holyWrath") end
    end
    return s
end
