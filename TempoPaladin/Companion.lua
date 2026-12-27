local _,ns=...
local readable,number,get=ns.Readable,ns.Number,ns.GetPublic
local fmt=string.format
local function inspect(t)
    if readable(t) and type(t)=="table" and canaccesstable and canaccesstable(t) then return t end
end
local function text(v)
    if readable(v) and type(v)=="string" and v~="" then return v end
end
local function positive(v)
    if number(v) and v>0 and v<math.huge then return v end
end
local function learned(id)
    return get(C_SpellBook and C_SpellBook.IsSpellKnown,id)
end

-- English fallback. Spell and item labels come from the client when available.
local L={
    training="Level %d   ·   Trainer checklist",
    rankHint="Level %d   ·   Check your trainer for %s.   /tpal training",
    learn="Learn",upgrade="Upgrade",upcoming="Next at %d",rank="%s R%d",ranks="%s R%d–%d",
    checked="No missing ranks confirmed for this level.",
    partial="Some ranks could not be checked. Verify them in your spellbook.",
    quest="Check the Redemption class quest before training its later ranks.",
    note="Command, Holy Shield and Holy Shock upgrades need the corresponding talent. See /tpal talents.",
    levelUnknown="Level unavailable. Try again after entering the world.",
    starter="Use a seal before pulling. Heal between fights.",
    strike="Keep swinging between Holy Strikes and Judgements.",
    prep="At 10, consider Benediction for cheaper instant spells.",
    first="For solo damage, work toward Seal of Command at 20.",
    mid="Try Sacred Arbiter at 25 to refresh Judgements.",
    later="At 40, consider Unsealed Wrath for seal swaps.",
    finish="Use Hammer of Wrath at 20% health or less.",
    melee="Try a slow two-hander with Seal of Command.",
    shieldPlan="For shield play, consider Holy Shield at 30.",
    shieldNext="At 40, consider Shieldsworn for Holy Strike.",
    shieldMissing="Check your off-hand shield before using Holy Shield.",
    shieldReady="Keep Holy Shield active against groups of attackers.",
    shieldStrike="Use Holy Strike with a shield for spell blocks.",
    holyPlan="Holy Shock can heal an ally or damage an enemy.",
    echoPlan="At three echoes, swap seals before the next hit.",
    echoMissing="Echo swaps need both Command and Righteousness.",
    talents="Level %s   ·   Talent and spellbook checks",
    picked="Confirmed",tree="Active talent ranks",none="No tracked talents confirmed.",
    arbiter="Sacred Arbiter lets Holy Strike refresh Judgement effects.",
    instant="Hammer of Wrath has a zero cast time. You can finish while moving.",
    cast="Hammer of Wrath has a cast time. Stop moving for the finish.",
    gear="Equipped",option="Candidate",one="1H",two="2H",shield="Shield confirmed",
    speed="%.2fs",dps="%.1f DPS",hit="~%.1f per swing",unknown="?",
    compare="Weapon DPS  %+.1f (%+.1f%%)",hitDelta="Average swing  %+.1f",
    gain="Higher weapon DPS",loss="Lower weapon DPS",tie="Similar weapon DPS",
    trade="DPS and hit size favor different weapons.",
    offhand="A two-hander replaces your shield and disables shield abilities.",
    frees="A one-hander leaves room for a shield.",
    command="For Command, compare damage per swing as well as DPS.",
    rating="Base weapon comparison only. Check stats, effects and weapon training before equipping.",
    invalid="Use /tpal weapon with a weapon link or item ID.",
    unsupported="Choose a Paladin axe, sword, mace or polearm for your main hand.",
    need="Requires level %d. Save it for later.",
    waiting="Item data unavailable. Try /tpal weapon again after the item loads.",
    loading="Waiting for item data. The comparison will appear when ready.",
    stats={"Strength","Attack power","Stamina","Intellect"},
    noWeapon="No readable Paladin weapon in the main hand.",
    noDPS="Both weapons need readable DPS for a comparison.",
    usage="Compare an upgrade with /tpal weapon followed by an item ID or link.",
}
ns.L.companion=L

-- One level per rank. The two rank-one Righteousness IDs share a level.
-- Additional trainer-only families stay out of the combat spellbook.
local shock={1311606,20473,20929,20930}
local syllabus={
    {"righteous",{1,1,10,18,26,34,42,50,58}},{"holy",{1,6,14,22,30,38,46,54,60}},
    {"devotion",{1,10,20,30,40,50,60}},{"judge",{4}},{"might",{4,12,22,32,42,52,60}},
    {"strike",{6,12,20,28,36,44,52,60}},{"crusader",{6,12,22,32,42,52}},
    {"protection",{6,18}},{"stun",{8,24,40,54}},{"purify",{8}},
    {"hands",{10,30,50}},{"furySeal",{10,18,26,34,42,50,58}},
    {"wisdom",{14,24,34,44,54,60}},{"retribution",{16,26,36,46,56}},
    {"flash",{20,26,34,42,50,58}},{"exorcism",{20,28,36,44,52,60}},
    {"consecrate",{20,30,40,50,60}},{"justiceSeal",{22}},{"lightSeal",{30,40,50,60}},
    {"shield",{34,50}},{"wisdomSeal",{38,48,58}},{"cleave",{40}},{"cleanse",{42}},
    {"wrath",{44,52,60}},
    {"command",{20,30,40,50,60},nil,"talent"},{"holyShield",{30,40,50,60},nil,"talent"},
    {"holyShock",{30,40,48,56},shock,"talent"},
    {"redemption",{12,24,36,48,60},{7328,10322,10324,20772,20773},"quest"},
    {"blessingProtection",{10,24,38},{1022,5599,10278}},{"righteousFury",{10},{25780}},
    {"freedom",{18},{1044}},{"kings",{20},{20217}},{"voice",{20},{1310897}},
    {"concentration",{22},{19746}},{"turn",{24,38,52},{2878,5627,10326}},
    {"shadowAura",{28,40,52},{19876,19895,19896}},{"intervention",{30},{19752}},
    {"frostAura",{32,44,56},{19888,19897,19898}},{"fireAura",{36,48,60},{19891,19899,19900}},
    {"sacrifice",{46,54},{6940,20729}},{"holyWrath",{50,60},{2812,10318}},
    {"greaterMight",{52,60},{25782,25916}},{"greaterWisdom",{54,60},{25894,25918}},
    {"greaterKings",{60},{25898}},
}

-- Require a readable negative result before treating a missing rank as a training gap.
local function rankOf(key,ids)
    local base=ns.book.order[key]
    for i=#ids,1,-1 do
        local id=ids[i]
        local rank=key=="righteous" and math.max(1,i-1) or i
        if base==id then return rank end
        local has=learned(id)
        if has==true then return rank end
        if has~=false then return end
        if C_Spell and C_Spell.GetOverrideSpell then
            local ok,alt=pcall(C_Spell.GetOverrideSpell,id,0,true)
            if not ok or not readable(alt) then return end
            if positive(alt) and alt~=id then
                local override=learned(alt)
                if override==true then return rank end
                if override~=false then return end
            end
        end
    end
    return 0
end
-- The level event can arrive during combat and before the spellbook
-- refresh. Show one short line after both have settled.
local pendingLevel,notified
function ns.QueueTraining(level)
    if ns.db.automatic and ns.db.enabled and number(level) and level>1 and level<=60 and
        level==math.floor(level) and level~=notified then pendingLevel=level end
end
function ns.TrainingHint()
    if not pendingLevel then return end
    if not ns.db.automatic or not ns.db.enabled then pendingLevel=nil return end
    if InCombatLockdown() then return end
    local level,rows=pendingLevel,{}
    notified,pendingLevel=level,nil
    for _,row in ipairs(syllabus) do
        local key,levels,extra,gate=row[1],row[2],row[3],row[4]
        for i,at in ipairs(levels) do
            if at==level then
                local ids=ns.ranks[key] or extra
                local rank=key=="righteous" and i-1 or i
                local known=rankOf(key,ids)
                if known and known<rank and (not gate or known>0) then
                    local name=text(get(C_Spell and C_Spell.GetSpellName,ids[i]))
                    local price=ns.TrainerPrice(ids[i])
                    if name then rows[#rows+1]=fmt(L.rank,name,rank)..(price and " ("..price..")" or "") end
                end
                break
            end
        end
        if #rows==3 then break end
    end
    local hints={}
    if #rows>0 then hints[1]=fmt(L.rankHint,level,table.concat(rows,", ")) end
    local point=ns.PointHint(level)
    local quest=ns.QuestHint(level)
    if point then hints[#hints+1]=point end
    if quest then hints[#hints+1]=quest end
    if #hints>0 then ns.Say(table.concat(hints,"   ·   ")) end
end
local function printRows(title,rows)
    for i=1,#rows,3 do
        ns.Say(title.."   ·   "..table.concat(rows,", ",i,math.min(#rows,i+2)))
    end
end
local function training(level)
    if not level then return ns.Say(L.levelUnknown) end
    local missing,upgrades,nextRows={},{},{}
    local nextLevel,partial,quest
    ns.Say(fmt(L.training,level))
    for _,row in ipairs(syllabus) do
        local key,levels,extra,gate=row[1],row[2],row[3],row[4]
        local ids=ns.ranks[key] or extra
        local known=rankOf(key,ids)
        if known==nil then partial=true
        elseif gate and known==0 then
            if gate=="quest" and level>=levels[1] then quest=true end
        else
            local due=0
            for i,n in ipairs(levels) do
                local rank=key=="righteous" and math.max(1,i-1) or i
                if n<=level then due=rank
                elseif rank>known then
                    if not nextLevel or n<nextLevel then nextLevel,nextRows=n,{} end
                    if n==nextLevel then
                        local name=text(get(C_Spell and C_Spell.GetSpellName,ids[i])) or "#"..ids[i]
                        nextRows[#nextRows+1]=fmt(L.rank,name,rank)
                    end
                    break
                end
            end
            if due>known then
                local id=ids[due+(key=="righteous" and 1 or 0)]
                local name=text(get(C_Spell and C_Spell.GetSpellName,id)) or "#"..id
                local list=known==0 and missing or upgrades
                list[#list+1]=known+1==due and fmt(L.rank,name,due) or fmt(L.ranks,name,known+1,due)
            end
        end
    end
    printRows(L.learn,missing)
    printRows(L.upgrade,upgrades)
    if #missing+#upgrades==0 and not partial then ns.Say(L.checked) end
    if nextLevel then printRows(fmt(L.upcoming,nextLevel),nextRows) end
    if quest then ns.Say(L.quest) end
    if partial then ns.Say(L.partial) end
    ns.Say(L.note)
end

-- Use the player's active config only. Ignore pending purchases and choices.
-- The extra tree walk is on demand, never part of a rotation update.
local function activeTalents()
    local id=positive(get(C_ClassTalents and C_ClassTalents.GetActiveConfigID))
    local config=id and C_Traits and inspect(get(C_Traits.GetConfigInfo,id))
    if not config or not inspect(config.treeIDs) then return end
    local rows={}
    for _,tree in ipairs(config.treeIDs) do
        local nodes=positive(tree) and inspect(get(C_Traits.GetTreeNodes,tree))
        for _,nodeID in ipairs(nodes or {}) do
            local node=positive(nodeID) and inspect(get(C_Traits.GetNodeInfo,id,nodeID))
            local rank=node and positive(node.activeRank)
            local active=rank and inspect(node.activeEntry)
            local entryID=active and positive(active.entryID)
            local committed=entryID and inspect(node.entryIDsWithCommittedRanks)
            if committed and number(committed[1])==entryID then
                local entry=inspect(get(C_Traits.GetEntryInfo,id,entryID))
                local def=entry and positive(entry.definitionID) and inspect(get(C_Traits.GetDefinitionInfo,entry.definitionID))
                local spell=def and positive(def.spellID)
                local name=def and text(def.overrideName) or spell and text(get(C_Spell and C_Spell.GetSpellName,spell))
                if name then rows[#rows+1]=fmt(L.rank,name,rank) end
            end
        end
    end
    printRows(L.tree,rows)
end

ns.loadout={}
function ns.CompanionHint()
    local t=ns.loadout or {}
    local n=t.level
    if not n then return L.levelUnknown end
    if n<6 then return L.starter end
    if n<8 then return L.strike end
    if n<10 then return L.prep end
    if t.holyShield or t.shieldsworn then
        if not t.shield then return L.shieldMissing end
        if t.shieldsworn then return L.shieldStrike end
        return n<40 and L.shieldNext or L.shieldReady
    end
    if t.holyShock then return L.holyPlan end
    if t.echo and ns.db.echo then
        return t.command and ns.book.known.righteous and L.echoPlan or L.echoMissing
    end
    if n>=44 and ns.book.known.wrath then return L.finish end
    if t.shield and not t.command and n<30 then return L.shieldPlan end
    if n<20 then return L.first end
    if t.command and n<25 then return L.mid end
    if t.command and n<40 then return L.later end
    if t.command then return L.melee end
    return L.strike
end
local function talents(t)
    ns.Say(fmt(L.talents,t.level or L.unknown))
    local found={}
    for _,pair in ipairs({{"command",20375},{"holyShield",20925},{"holyShock",1311606},
        {"echo",1310735},{"shieldsworn",1328544},{"sacredArbiter",1311087}}) do
        if t[pair[1]] then
            found[#found+1]=text(get(C_Spell and C_Spell.GetSpellName,pair[2])) or "#"..pair[2]
        end
    end
    if #found==0 then ns.Say(L.none) else printRows(L.picked,found) end
    activeTalents()
    ns.Say(ns.CompanionHint())
    if t.sacredArbiter then ns.Say(L.arbiter) end
    if t.instantWrath~=nil then ns.Say(t.instantWrath and L.instant or L.cast) end
end

-- Base speed comes from the item. UnitAttackSpeed includes active haste.
-- Only parse the paired weapon damage/speed row or a full English DPS line.
local function tooltip(item,link)
    local tip=C_TooltipInfo and inspect(get(C_TooltipInfo.GetHyperlink,link))
    if not tip or not inspect(tip.lines) then return end
    for _,line in ipairs(tip.lines) do
        if inspect(line) then
            local left,right=text(line.leftText),text(line.rightText)
            if left and right and left:match("%d+%s*%-%s*%d+") then
                local raw=right:match("^%D*(%d+[.,]%d+)%s*$")
                local seconds=raw and tonumber((raw:gsub(",",".")))
                if seconds and seconds>=0.5 and seconds<=8 then item.speed=seconds end
            end
            if left and not item.dps then
                local raw=left:match("^%s*%((%d+[.,]?%d*) damage per second%)%s*$")
                if raw then item.dps=positive(tonumber((raw:gsub(",",".")))) end
            end
        end
    end
end

-- Enum.ItemWeaponSubclass in 71542. Exclude staves, fishing poles, ranged
-- weapons and off-hand-only items even if a tooltip happens to include DPS.
local melee={[0]=true,[1]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true}
local pending={}
local deferred,compare
function ns.CompanionItemPending(id)
    return positive(id) and (pending[id]==true or (deferred and deferred.id==id))
end
local function request(id)
    if not C_Item.RequestLoadItemDataByID or pending[id] then return end
    pending[id]=true
    pcall(C_Item.RequestLoadItemDataByID,id)
end
local statNames={"ITEM_MOD_STRENGTH_SHORT","ITEM_MOD_ATTACK_POWER_SHORT",
    "ITEM_MOD_STAMINA_SHORT","ITEM_MOD_INTELLECT_SHORT"}
local function weapon(id,ref,equipped)
    if not C_Item or not C_Item.GetItemInfoInstant or not C_Item.GetItemInfo then return nil,L.waiting end
    local ok,actual,_,_,slot,_,class,sub=pcall(C_Item.GetItemInfoInstant,ref)
    if not ok or not readable(actual) then return nil,L.waiting end
    if actual==nil then
        if get(C_Item.DoesItemExistByID,id)==false then return nil,L.invalid end
        if equipped then request(id) end
        return nil,L.waiting
    end
    if actual~=id or not text(slot) or not number(sub) or not number(class) then return nil,L.waiting end
    local two=slot=="INVTYPE_2HWEAPON"
    if class~=2 or not melee[sub] or not (two or slot=="INVTYPE_WEAPON" or slot=="INVTYPE_WEAPONMAINHAND") then
        return nil,L.unsupported
    end
    local item={id=id,twoHand=two,name="#"..id,polearm=sub==6}
    local loaded,name,link,_,_,minLevel=pcall(C_Item.GetItemInfo,ref)
    if not loaded or not readable(link) then return item,L.waiting end
    if not text(link) then
        if equipped then request(id) end
        return item,L.waiting
    end
    item.name=text(name) or item.name
    item.minimum=number(minLevel)
    local stats=inspect(get(C_Item.GetItemStats,link))
    if stats then
        item.dps=positive(stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT)
        local values={}
        for index,key in ipairs(statNames) do
            local amount=positive(stats[key])
            if amount then values[#values+1]=fmt("+%d %s",amount,L.stats[index]) end
        end
        if #values>0 then item.stats=table.concat(values,", ") end
    end
    tooltip(item,link)
    if item.dps and item.speed then item.hit=item.dps*item.speed end
    return item
end

-- The Forever ObjectAPI supplies ItemLocation. Older inventory getters
-- are accepted when present, without probing a second path on access denial.
local function equipped(slot)
    if not C_Item then return end
    if ItemLocation and ItemLocation.CreateFromEquipmentSlot and C_Item.GetItemID then
        local location=inspect(get(ItemLocation.CreateFromEquipmentSlot,ItemLocation,slot))
        if not location or get(C_Item.DoesItemExist,location)~=true then return end
        local id=positive(get(C_Item.GetItemID,location))
        if id then return id,text(get(C_Item.GetItemLink,location)) or id end
    else
        local id=positive(get(GetInventoryItemID,"player",slot))
        local link=text(get(GetInventoryItemLink,"player",slot))
        if not id and link then id=tonumber(link:match("item:(%d+)")) end
        if id then return id,link or id end
    end
end
local function offhand(id,ref)
    if not id or not C_Item.GetItemInfoInstant then return end
    local ok,actual,_,_,slot=pcall(C_Item.GetItemInfoInstant,ref)
    if not ok or not readable(actual) then return end
    if actual==nil then request(id) end
    if actual==id and text(slot) then return slot=="INVTYPE_SHIELD" end
end

function ns.CompanionRefresh()
    if InCombatLockdown() or not ns.book then return end
    local known=ns.book.known
    local t={level=positive(get(UnitLevel,"player")),echo=ns.book.echo,
        command=known.command~=nil,holyShield=known.holyShield~=nil,
        shieldsworn=learned(1328544),sacredArbiter=learned(1311087)}
    for _,id in ipairs(shock) do
        if learned(id)==true then t.holyShock=true break end
    end
    if known.wrath then
        local spell=inspect(get(C_Spell and C_Spell.GetSpellInfo,known.wrath))
        local cast=spell and number(spell.castTime)
        if cast and cast>=0 and cast<math.huge then t.instantWrath=cast==0 end
    end
    local id,ref=equipped(16)
    local off,offRef=equipped(17)
    for key in pairs(pending) do
        if key~=id and key~=off then pending[key]=nil end
    end
    if id then
        t.main,t.error=weapon(id,ref,true)
        if t.main then t.twoHand,t.speed=t.main.twoHand,t.main.speed end
        if not t.error then pending[id]=nil end
    end
    t.shield=offhand(off,offRef)
    if off and t.shield~=nil then pending[off]=nil end
    if t.twoHand then t.shield=false end
    ns.loadout=t
    -- Only the latest valid request can complete. Ignore a late response
    -- after a weapon change or a long delay. Compare once, out of combat.
    if deferred then
        if deferred.main~=id or GetTime()>deferred.untilTime then
            deferred=nil
        elseif get(C_Item and C_Item.IsItemDataCachedByID,deferred.id)==true then
            local q=deferred
            deferred=nil
            compare(t,q.id,q.ref,true)
        end
    end
end

local function showWeapon(title,item)
    local parts={title,item.name,item.twoHand and L.two or L.one,
        item.dps and fmt(L.dps,item.dps) or L.unknown,
        item.speed and fmt(L.speed,item.speed) or L.unknown}
    if item.hit then parts[#parts+1]=fmt(L.hit,item.hit) end
    if item.stats then parts[#parts+1]=item.stats end
    ns.Say(table.concat(parts,"   ·   "))
end
local function candidate(arg)
    if not text(arg) or #arg>1024 then return end
    local raw=arg:match("^(%d+)$")
    -- Never pass arbitrary chat markup through to the tooltip or chat.
    local item=arg:match("|H(item:[%w:%-]+)|h") or arg:match("^(item:[%w:%-]+)$")
    local id=tonumber(raw or item and (item:match("^item:(%d+)$") or item:match("^item:(%d+):")))
    if id and id>0 and id<=2147483647 then return id,item or id end
end
compare=function(t,id,ref,retry)
    local main=t.main
    local other,problem=weapon(id,ref,false)
    if problem==L.waiting and not retry and C_Item and C_Item.RequestLoadItemDataByID then
        if get(C_Item.IsItemDataCachedByID,id)==false then
            deferred={id=id,ref=ref,main=main and main.id,untilTime=GetTime()+30}
        end
        local ok=pcall(C_Item.RequestLoadItemDataByID,id)
        if ok and deferred then return ns.Say(L.loading) end
        deferred=nil
    end
    if problem then return ns.Say(problem) end
    showWeapon(L.option,other)
    if not t.level or not other.minimum then return ns.Say(L.waiting) end
    local need=math.max(other.minimum,other.polearm and 20 or 0)
    if need>t.level then return ns.Say(fmt(L.need,need)) end
    if ns.WorkshopWeapon then ns.WorkshopWeapon(other) end
    if other.twoHand and t.shield then ns.Say(L.offhand)
    elseif not other.twoHand and t.twoHand then ns.Say(L.frees) end
    if not main or not main.dps or not other.dps then return ns.Say(L.noDPS) end
    local delta=other.dps-main.dps
    local verdict=math.abs(delta)<.05 and L.tie or delta>0 and L.gain or L.loss
    ns.Say(verdict.."   ·   "..fmt(L.compare,delta,100*delta/main.dps))
    if main.hit and other.hit then
        local change=other.hit-main.hit
        ns.Say(fmt(L.hitDelta,change))
        if change*delta<0 then ns.Say(L.trade) end
    end
    if t.command then ns.Say(L.command) end
    ns.Say(L.rating)
end
function ns.CompanionReport(cmd,arg)
    if InCombatLockdown() then return ns.Say(ns.L.COMBAT) end
    if not ns.book then return ns.Say(ns.L.UNKNOWN) end
    if cmd=="weapon" then deferred=nil end
    ns.CompanionRefresh()
    if cmd=="training" then return training(ns.loadout.level) end
    if cmd=="talents" then return talents(ns.loadout) end
    if cmd=="weapon" then
        local t=ns.loadout
        if t.main then showWeapon(L.gear,t.main) end
        if t.shield then ns.Say(L.shield) end
        if t.error or not t.main then ns.Say(t.error or L.noWeapon) end
        if not readable(arg) then return ns.Say(L.invalid) end
        if arg==nil or arg=="" then
            if t.command then ns.Say(L.command) end
            return ns.Say(L.usage)
        end
        local id,ref=candidate(arg)
        if not id then return ns.Say(L.invalid) end
        return compare(t,id,ref)
    end
end
