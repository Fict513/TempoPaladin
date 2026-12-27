-- The same native controls, art and Escape handling as the main panel.
local _,ns=...
local ui,L,get,num=ns.ui,ns.L,ns.GetPublic,ns.Number
local button,text,toggle=ui.button,ui.text,ui.toggle
local pages={"guides","plan","gear","bags","party"}
local titles={guides=L.guidance,plan=L.build,gear=L.gear,bags=L.bags,party=L.party}
local builds={ret="15/5/31",shock="23/0/28",tank="0/35/16"}
local function show(p)
    ns.RefreshPanel()
end
function ns.GuideTitle(k) return titles[k] end
local function header(p)
    for i,k in ipairs(pages) do
        button(p,"open"..k,185+(i-1)*102,124,97,L[k],"panel "..k,p.page==k,nil,nil,29)
    end
    if p.page=="guides" then return end
    if p.page=="party" then return end
    for i,k in ipairs(ns.choices.build) do
        button(p,"build"..k,185+(i-1)*172,161,161,L[k],function()
            p.stepPage,p.gearPage=nil,nil
            ns.SetOption("build",k)
        end,ns.db.build==k,nil,L.buildTip,29)
    end
end
local function paged(p,field,index,cap,extra,title,right,action)
    local function go(step)
        return function() p[field]=(index-1+step)%cap+1 show(p) end
    end
    button(p,field.."Prev",185,422,98,L.earlier,go(-1))
    button(p,field.."Next",290,422,85,L.later,go(1))
    text(p,380,426,55,index.." / "..cap,"muted",13,23,"CENTER")
    button(p,field.."Home",440,422,117,title,extra)
    button(p,field.."Other",565,422,125,right,action)
end
function ui.pages.guides(p)
    header(p)
    text(p,185,164,505,L.roleLine:format(L[ns.CombatRole(ns.book.known,ns.loadout.shield)],L[ns.db.build]),"gold",15,29)
    for i,k in ipairs(ns.choices.role) do
        button(p,"role"..k,185+(i-1)*129,198,119,L[k],"role "..k,ns.db.role==k,nil,L[k.."Tip"] or L.roleTip)
    end
    for i,k in ipairs({"keyHints","rankAlerts","levelTips","renew","procs","ground"}) do
        toggle(p,k,185+(i-1)%2*260,239+math.floor((i-1)/2)*37,245,L[k])
    end
    ui.step(p,"echoAt",185,351,245,L.echoAt,1)
    ui.step(p,"groundMana",445,351,245,L.groundMana,5,"%")
    for i,v in ipairs({{"ranks",L.oldRanks},{"trainer",L.prices},{"talents",L.talents},{"weapon",L.weapon}}) do
        button(p,v[1],185+(i-1)*129,407,119,v[2],v[1])
    end
end
function ui.pages.plan(p)
    header(p)
    local goal=ns.db.build
    local level=num(get(UnitLevel,"player"))
    local current=math.min(60,math.max(10,level or 10))
    local final=p.final==true
    local rows=ns.finalBuild[goal]
    local home=math.floor((current-10)/7)+1
    local cap=math.ceil((final and #rows or 51)/7)
    local page=math.min(cap,p.stepPage or (final and 1 or home))
    local note=goal=="shock" and L.shockNote or L.planNote
    text(p,185,193,505,final and L[goal].."   ·   "..builds[goal] or note,"gold",13,30)
    for i=1,7 do
        local index=7*(page-1)+i
        local at=index+9
        local tree,name,rank,maximum,id
        if final then
            local row=rows[index]
            if row then
                tree,name,rank=unpack(row)
                id,maximum=ns.talentIDs[name],ns.talentMax[name]
            end
        else tree,name,rank,maximum,id=ns.BuildStep(at,goal) end
        if name then
            local y=222+27*(i-1)
            local active=not final and at==level
            if active then ui.rect(p,184,y,507,26,"selected") end
            text(p,192,y,100,(final and "" or at.."   ")..tree,active and "green" or "muted",13,26)
            if id then
                local b=button(p,"talent"..i,295,y,306,name,"talents",active,nil,L.planNote,25)
                b.spellID=id
            else text(p,300,y,315,name,active and "green" or "white",14,26) end
            text(p,615,y,64,rank.." / "..maximum,active and "green" or "gold",14,26,"RIGHT")
        end
    end
    paged(p,"stepPage",page,cap,function() p.final,p.stepPage=false,nil show(p) end,L.now,
        final and L.progress or L.endgame,function() p.final,p.stepPage=not final,1 show(p) end)
end
local function equipped(slot,id)
    if not id then return false end
    local other=({[11]=12,[12]=11,[13]=14,[14]=13})[slot]
    return num(get(GetInventoryItemID,"player",slot))==id or other and num(get(GetInventoryItemID,"player",other))==id
end
local function itemRow(p,i,y,id,name,hint,width)
    local b=button(p,"item"..i,278,y,width,ns.ItemLabel(id,name),function()
        ns.Say(name.."   #"..id.."   ·   "..hint)
    end,false,nil,hint,27)
    b.itemID=id
    local art=num(get(C_Item and C_Item.GetItemIconByID,id))
    if art and art>0 then ui.icon(p,251,y+2,23,art) end
end
function ui.pages.gear(p)
    header(p)
    local role=ns.db.build
    local rows=role=="tank" and ns.ShieldGear(get(UnitFactionGroup,"player")=="Horde") or ns.equipment[role]
    local cap=math.ceil(#rows/4)
    local page=math.min(cap,p.gearPage or 1)
    text(p,185,194,505,L.gearNote,"muted",13,25)
    for i=1,4 do
        local row=rows[(page-1)*4+i]
        if row then
            local j=p.alternate and row[5] and 5 or 3
            local name,source=row[j],row[j+1]
            local id=ns.gearIDs[name]
            local y=220+49*(i-1)
            local wearing=equipped(row[1],id)
            text(p,185,y,66,row[2],wearing and "green" or "gold",12,27)
            itemRow(p,i,y,id,name,source,314)
            text(p,596,y,94,wearing and L.equipped or "#"..id,wearing and "green" or "muted",12,27,"RIGHT")
            local brief=source:len()>74 and (source:sub(1,67):match("^(.*)%s") or "").."..." or source
            text(p,185,y+26,505,brief,"muted",12,21)
        end
    end
    paged(p,"gearPage",page,cap,"weapon",L.weapon,p.alternate and L.primary or L.alternate,function() p.alternate=not p.alternate show(p) end)
end
function ui.pages.bags(p)
    header(p)
    text(p,185,193,505,L.bagNote,"muted",13,25)
    for i,row in ipairs(ns.PackingRows(ns.db.build)) do
        local y=218+(i-1)*25
        text(p,185,y,146,row.label,row.active and "green" or "white",13,23)
        local name=ns.ItemLabel(row.id)
        local b=button(p,"bag"..i,334,y,284,name,function() ns.Say(name.."   #"..row.id) end,false,nil,name,23)
        b.itemID=row.id
        text(p,621,y,65,row.count and tostring(row.count) or "?",row.count==0 and "red" or "muted",14,23,"RIGHT")
    end
    toggle(p,"reagents",185,425,245,L.reagents)
    button(p,"symbols",445,425,119,L.symbols,"reagents")
    button(p,"bagRefresh",574,425,116,L.recheckBags,"panel bags")
end
function ui.pages.party(p)
    header(p)
    text(p,185,161,505,ns.PallyPower() and L.ppActive or L.ppIdle,"gold",14,28)
    for i,k in ipairs({"groupCues","followPP","offtank","taunt","furyAlert"}) do
        toggle(p,k,185+(i-1)%2*260,196+math.floor((i-1)/2)*40,245,L[k])
    end
    button(p,"threat",445,276,245,L.threat.."   "..L[ns.db.threat],ui.cycle("threat",ns.choices.threat),false,nil,L.threatTip)
    text(p,185,322,505,L.groupHint,"white",14,26)
    text(p,185,350,505,L.dispelHint,"muted",14,26)
    text(p,185,375,505,L.tauntTip,"muted",13,39)
    button(p,"raidtest",185,422,245,L.raidPreview,"raidtest")
    button(p,"partyBuffs",445,422,245,L.checkBuffs,"buffs")
end
function ns.GuideCommand(cmd,arg)
    if cmd=="mode" and (arg=="auto" or arg=="ret" or arg=="tank" or arg=="shock") then
        ns.SetOption("role",arg) return true
    end
    if cmd=="role" and arg=="" then
        ns.Say(L.roleLine:format(L[ns.CombatRole(ns.book.known,ns.loadout.shield)],L[ns.db.build])) return true
    end
    if cmd=="threat" and arg=="" then ns.Say(ns.threatList or L.noGroup) return true end
    if cmd=="reagents" and arg~="" then return false end
    local page=cmd=="raidcheck" and "bags" or titles[cmd] and cmd
    local report=({ranks=ns.RankReport,trainer=ns.TrainerReport,reagents=ns.ReagentCheck,raidtest=ns.PartyPreview,buffs=ns.BlessingReport})[cmd]
    if not page and not report then return false end
    if InCombatLockdown() then ns.Say(L.COMBAT) return true end
    if report then
        if cmd=="raidtest" and ns.panel then ns.panel:Hide() end
        report()
    else
        if arg~="" then
            if not ns.ValidOption("build",arg) then ns.Say(L.guideCommand) return true end
            ns.SetOption("build",arg)
        end
        if ns.panel then ns.panel.stepPage,ns.panel.gearPage,ns.panel.final=nil,nil,nil end
        ns.OpenPanel(page)
    end
    return true
end
