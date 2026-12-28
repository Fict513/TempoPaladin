-- A separate page under Replay. No live HUD or protected controls here.
local _,ns=...
local ui=ns.ui
local text,button,rect,fmt=ui.text,ui.button,ui.rect,string.format
local pages={"Timeline","Echo","Compare","Export"}
local function open(tab,index)
    if InCombatLockdown() then return ns.Say(ns.L.COMBAT) end
    ns.OpenPanel("review")
    local p=ns.panel
    p.reviewIndex,p.reviewTab,p.moment,p.attempt=index or 1,tab,nil,nil
    ns.RefreshPanel()
end
local function capture(enabled)
    ns.db.captureReview=enabled
    if not enabled then ns.PurgeSamples() end
    ns.RefreshPanel()
end
function ns.ReviewCommand(cmd,arg)
    if cmd=="capture" then
        if InCombatLockdown() then ns.Say(ns.L.COMBAT) return true end
        if arg=="on" or arg=="off" then capture(arg=="on") end
        ns.Say(ns.db.captureReview and "Local capture on. /tpal export" or "Local capture off. /tpal capture on")
        return true
    end
    local tab=cmd=="review" and 1 or cmd=="echoes" and 2 or cmd=="study" and 3 or cmd=="export" and 4
    if not tab then return end
    local i=arg=="" and 1 or tonumber(arg)
    if not i or i<1 or i>20 or i~=math.floor(i) or i>1 and not ns.history[i] then
        ns.Say("Select a recorded fight from 1 to 20. Fight 1 is the latest.")
    else open(tab,i) end
    return true
end
local function navigate(p,key,y,count,which,title)
    local function move(step)
        return function()
            p[key]=(which-1+step)%count+1
            if key=="reviewIndex" then p.moment,p.attempt=nil,nil end
            ns.RefreshPanel()
        end
    end
    if count>1 then
        button(p,key.."Prev",185,y,42,"<",move(-1),false,"gold",nil,28)
        button(p,key.."Next",648,y,42,">",move(1),false,"gold",nil,28)
    end
    text(p,230,y,415,title,"gold",14,28,"CENTER")
end
local function clock(n) return n and fmt("+%.1fs",n) or "—" end
local function entry(p,y,name,value,color)
    text(p,190,y,150,name,"muted",14,25)
    text(p,343,y,343,value,color or "white",14,25)
end
local function timeline(p,r)
    if not r or #r.rows==0 then return text(p,185,222,505,"Finish a pull to inspect a change of advice.","muted") end
    local rows=r.rows
    if not rows[p.moment] then
        p.moment=#rows
        for i=#rows,1,-1 do
            local why=rows[i].cause
            if why=="reserve" or why=="emergency" or why=="control" or why=="movement" or why=="target" then p.moment=i break end
        end
    end
    local row=rows[p.moment]
    navigate(p,"moment",199,#rows,p.moment,fmt("Moment %d / %d    ·    %s",p.moment,#rows,clock(row.time)))
    local label=ns.ReviewLabel
    entry(p,232,"Prompt",label(row.key),"gold")
    entry(p,257,"First forecast",label(row.next))
    entry(p,282,"Manual cast",row.atCast and (row.cast and label(row.cast) or "Unavailable").."   "..clock(row.atCast) or "None observed")
    rect(p,185,313,505,1,"line")
    local note=ns.reviewReason[row.cause] or "Unknown"
    if row.cause=="cooldown" and row.wait then note=note..fmt("   ·   %.2fs",row.wait) end
    text(p,190,320,495,note,"gold",16,27)
    if row.prior then
        entry(p,351,row.wasForecast and "Earlier forecast" or "Earlier prompt",label(row.prior))
        text(p,190,380,498,ns.ReviewBudget(row),"white",13,25)
    else
        entry(p,351,"Previous prompt",label(row.before))
        text(p,190,380,498,"No alternative with a known cost at this moment.","muted",13)
    end
    text(p,190,413,500,"Use the arrows to compare this moment with the previous cue.","muted",13,34)
end
local function echoes(p,r)
    if not r or #r.attempts==0 then return text(p,185,222,505,"No Echo prompt or swap in this fight.","muted") end
    local list=r.attempts
    if not list[p.attempt] then p.attempt=#list end
    local a=list[p.attempt]
    navigate(p,"attempt",199,#list,p.attempt,fmt("Attempt %d / %d   ·   %s",p.attempt,#list,a.mode=="mana" and "Mana saving" or "Fast"))
    text(p,190,232,497,ns.ReviewLabel(a.from).."   >   "..ns.ReviewLabel(a.to),"gold",15,26)
    entry(p,263,"Requested",a.request and clock(a.request) or "No prompt observed")
    entry(p,288,"Cast  /  new seal",clock(a.swap).."   /   "..clock(a.confirmed))
    entry(p,313,"Main-hand swing",clock(a.swing)..(a.avoid and "    ·    "..a.avoid.."  "..clock(a.avoided) or ""))
    entry(p,338,"Old stack cleared",clock(a.cleared))
    entry(p,363,"Return cast",clock(a.returned))
    rect(p,185,392,505,1,"line")
    text(p,190,396,494,(ns.reviewOutcome[a.outcome] or "Pending").."    "..clock(a.ended),a.outcome=="release" and "green" or "gold",16,24)
    text(p,190,424,495,"Stack changes cannot confirm damage. A dash means unobserved.","muted",13)
end
local function compare(p)
    local x=ns.TwistStudy()
    text(p,190,165,206,"Matched pulls","gold",15)
    text(p,390,165,145,"Fast","gold",15,24,"CENTER")
    text(p,541,165,145,"Mana saving","gold",15,24,"CENTER")
    for i,line in ipairs({{"Kills","kills","%d"},{"Complete cycles","n","%d"},{"Median fight","life","%.1fs"},
        {"Median recovery","gap","%.1fs"},{"Median health loss","loss","%.1f pp"},{"Median mana spent","mana","%.1f"},{"XP per hour","xph","%.0f"}}) do
        local y=193+(i-1)*28
        if i%2==1 then rect(p,185,y,505,27,"dark") end
        text(p,192,y,190,line[1],"muted",14,26)
        for j,t in ipairs({x.fast,x.mana}) do
            local v=t[line[2]]
            text(p,390+(j-1)*151,y,145,v and fmt(line[3],v) or "—","white",15,26,"CENTER")
        end
    end
    text(p,190,395,495,x.note,x.enough and "green" or "gold",14,25)
    text(p,190,422,495,"This session only. Match the enemy, level, gear, route, reserves and XP.","muted",13)
end
function ns.ClearExport(p)
    if p.exportBox then p.exportBox:ClearFocus() p.exportBox:SetText("") p.exportBox:Hide() end
end
local function export(p)
    local on=ns.db.captureReview
    button(p,"toggleCapture",185,208,204,on and "Capture on" or "Capture off",function() capture(not on) end,on)
    text(p,403,210,285,"Local only   ·   No automatic sharing","gold",14,28)
    text(p,188,249,500,"Keep up to eight decision snapshots per fight for the last five fights. Turning capture off clears every sample.","white",14,46)
    local data,n=ns.ExportReview(p.reviewIndex)
    if not data then
        text(p,188,315,500,on and "No sample for this fight. Finish a new pull with capture on." or "Turn capture on before a pull to create an offline fixture.","muted",14,45)
    else
        local box=p.exportBox
        if not box then
            box=CreateFrame("EditBox",nil,p)
            p.exportBox=box
            box:SetFont(STANDARD_TEXT_FONT,13,"")
            box:SetMaxLetters(16384)
            box:SetAutoFocus(false)
            box:SetSize(478,30)
            box:SetPoint("TOPLEFT",p,"TOPLEFT",196,-308)
            box:SetTextColor(.97,.93,.85)
            box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        end
        rect(p,185,306,505,34,"dark")
        box:SetText(data)
        box:Show()
        button(p,"selectSample",185,352,170,"Select for copy",function()
            box:SetText(ns.ExportReview(p.reviewIndex) or "")
            if box.SetFocus then box:SetFocus() end
            if box.HighlightText then box:HighlightText() end
        end)
        text(p,372,355,316,fmt("%d samples   ·   Copy with Ctrl+C",n),"gold")
    end
    text(p,188,401,496,"Only decision inputs and cues are included. Names, IDs, chat, location and account details stay out of the export.","muted",13,45)
end
function ui.pages.review(p)
    local tab=p.reviewTab or 1
    for i,name in ipairs(pages) do
        button(p,"review"..i,185+(i-1)*128,121,121,name,function() p.reviewTab=i ns.RefreshPanel() end,tab==i)
    end
    if tab==3 then return compare(p) end
    local n=math.min(20,#ns.history)
    p.reviewIndex=math.min(math.max(n,1),p.reviewIndex or 1)
    local i=p.reviewIndex
    local f=ns.history[i]
    navigate(p,"reviewIndex",163,n,i,f and fmt("Fight %d / %d    ·    %.1fs    ·    %d kills",i,n,f.duration,f.kills) or "No completed fights")
    if tab==4 then return export(p) end
    if tab==2 then return echoes(p,f and f.review) end
    timeline(p,f and f.review)
end
