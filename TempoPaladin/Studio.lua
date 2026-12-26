-- Reuse the gilded panel's font and button pools. Tools have no update
-- script. The combat HUD is the only surface that runs during a pull.
local _,ns=...
local ui,L=ns.ui,ns.L
local button,text=ui.button,ui.text
local order={"cadence","pace","clocks","watch","audit","rotations","optimize","monte","cockpit"}
local titles={cadence="Cadence",pace="Pace",clocks="Clocks",watch="Watch",audit="Audit",
    rotations="Rotations",optimize="Optimize",monte="Trials",cockpit="Cockpit"}
local reports={cadence=ns.CadenceLines,pace=ns.PaceLines,clocks=ns.ClockLines,
    watch=ns.WatchLines,audit=ns.AuditLines}
local function navigation(p,page)
    for i,k in ipairs(order) do
        local row=i<=5
        local x=185+(row and (i-1)*102 or (i-6)*128)
        button(p,"go"..k,x,row and 124 or 158,row and 97 or 121,titles[k],"panel "..k,page==k,nil,nil,29)
    end
    ui.rect(p,185,194,505,1,"line")
end
local function row(p,id,labels,commands,y,current)
    local pitch=math.floor(510/#labels)
    for i,label in ipairs(labels) do
        button(p,id..i,185+pitch*(i-1),y,pitch-5,label,commands[i],current==i)
    end
end
local function printLines(p,lines,offset)
    for i,line in ipairs(lines) do
        if i==10 then break end
        text(p,185,offset+(i-1)*24,505,line,i==1 and "gold" or i==2 and "muted" or "white",
            #line>70 and 11 or 13,24)
    end
end
local function cockpit(p)
    local layout=ns.db.cockpit
    row(p,"layout",{"Classic","Minimal","Advanced"},{"cockpit classic","cockpit minimal","cockpit advanced"},
        211,layout=="classic" and 1 or layout=="minimal" and 2 or 3)
    text(p,185,250,505,L[layout.."Tip"],"muted",14,38)
    ui.toggle(p,"warnings",185,298,245,L.warnings)
    ui.toggle(p,"swingTimer",445,298,245,L.swingTimer)
    ui.toggle(p,"cooldowns",185,341,245,L.cooldowns)
    ui.toggle(p,"resources",445,341,245,L.resources)
    ui.step(p,"response",185,384,245,L.response,50,"ms")
    button(p,"appearance",445,384,245,L.appearance,"panel appearance")
    text(p,185,430,505,"Previews are conditional. Recheck the main cue after each action.","muted",13)
end
local function page(p)
    local key=p.page
    navigation(p,key)
    if key=="cockpit" then return cockpit(p) end
    if key=="cadence" then
        local m=ns.db.cadence
        row(p,"mode",{"Off","Shadow","Live advice"},{"cadence off","cadence shadow","cadence live"},
            204,m=="off" and 1 or m=="shadow" and 2 or 3)
        button(p,"goal",185,244,248,"Goal  ·  "..L[ns.db.goal],ui.cycle("goal",ns.choices.goal),false,"gold",L[ns.db.goal.."Tip"])
        button(p,"record",443,244,247,"Record pulls  ·  "..(ns.db.playbook and L.ON or L.OFF),
            ns.db.playbook and "playbook off" or "playbook on",ns.db.playbook)
        printLines(p,ns.CadenceLines(),285)
        text(p,185,432,505,"Shadow compares manual choices and keeps the usual icon.","muted",13)
        return
    end
    local report=reports[key]
    printLines(p,report and report() or ns.WorkshopLines(key),202)
    if key=="pace" then
        row(p,"route",{"Quest","Grind","Refresh"},{"field quest","field grind","panel pace"},426)
    elseif key=="rotations" or key=="optimize" then
        row(p,"scenario",{"Leveling","Dungeon","Boss"},{key.." level",key.." dungeon",key.." boss"},426)
    elseif key=="monte" then
        row(p,"trial",{"Run 64","Run 1,000","Refresh","Stop"},{"monte 64","monte 1000","panel monte","monte stop"},426)
    elseif key=="audit" then
        row(p,"audit",{"Replay","Cue scores","Session"},{"panel replay","scores","session"},426)
    elseif key=="watch" then
        row(p,"watch",{"Priority spells","Survival","Timing"},{"danger","panel survival","timing"},426)
    else
        row(p,"clock",{"Timing","Reset model","Refresh"},{"timing","clocks reset","panel clocks"},426)
    end
end
for _,k in ipairs(order) do ui.pages[k]=page end
function ns.StudioTitle(key) return titles[key] end
function ns.StudioCommand(cmd,arg)
    if cmd=="studio" then return ns.OpenPanel(titles[arg] and arg or "cadence") end
    if reports[cmd] and (arg=="list" or arg=="" and InCombatLockdown()) then
        for _,v in ipairs(reports[cmd]()) do ns.Say(v) end
        return
    end
    if InCombatLockdown() then return ns.Say(L.COMBAT) end
    if cmd=="pathfinder" or cmd=="field" then return ns.RouteCommand(cmd,arg) end
    if cmd=="clocks" and arg~="" then return ns.ClockCommand(arg) end
    ns.OpenPanel(cmd)
end
