-- Each avatar keeps its own evidence, objectives and conversation results.
local P=Party
local A,C=P.AI,P.cfg.ai
local M=P.store
M.atlas=M.atlas or {npcs={},mobs={},cells={}}
M.words=M.words or {}
M.quests=M.quests or {}
local Q=M.quests
local map=M.atlas
local function clean(s)
  return (tostring(s or ""):lower():gsub("[{}%[%]]",""):gsub("%s+"," "):gsub("^%s+",""):gsub("%s+$",""))
end
local function stem(s)
  return (clean(s):gsub("ies$","y"):gsub("sses$","ss"):gsub("s$",""))
end
function A.matches(a,b)
  return a and b and (clean(a)==clean(b) or stem(a)==stem(b))
end
local function findKey(text,dict)
  local k=nil
  text=" "..clean(text):gsub("[^%w ]"," ").." "
  for key in pairs(dict) do
    if #key>=3 and (text:find(" "..key.." ",1,true) or text:find(" "..key.."s ",1,true)) and
       (not k or #key>#k) then k=key end
  end
  return k
end
-- Selected facts from https://eldervale.online/wiki (bosses, dungeons, monsters,
-- fishing, crafting, items). These are hints, never client item IDs or positions.
local wiki={
  bosses={eyesmasher=100,zulgar=300,bloodfang=600,voltaris=800,["jungle warden"]=900,grukmar=1000,frostmaw=1200},
  dungeons={["forgotten depths"]=300,["magma temple"]=500,["swamp lair"]=750,["polar sanctum"]=1000,
    ["ashen bastion"]=1250,["blood library"]=1500,["tomb of the fallen"]=2000,["chaos sanctuary"]=2500},
  items={["rose ammo slot"]=46796,["slot potion"]=40398,["amulet of loss"]=2173},
  monsters={["crypt shambler"]=330,["crystal spider"]=70510,["crystal wolf"]=70510,["cold giant"]=20000,
    ["cloak of terror"]=750000,["creep muffer"]=22000,["crimson wraith"]=1200000,["crawler"]=535000,
    ["crazed winter rearguard"]=415000,["cyclops"]=260,["cobra"]=65,["eyesmasher"]=7200}
}
A.wiki=wiki
function A.wikiInfo(text)
  if C.wikiHints==false then return end
  local s=clean(text)
  local k=findKey(s,wiki.dungeons)
  if k then return k,wiki.dungeons[k],"dungeon" end
  k=findKey(s,wiki.bosses)
  if k then return k,wiki.bosses[k],"boss" end
  k=findKey(s,wiki.items)
  if k then return k,nil,"esya" end
  if s:find("fishing mission") or s:find("fishing rod") then return "Fishing Missions / rod + worms",nil,"ipucu" end
  if s:find("crafting table") or s:find("crafting system") then return "Crafting Table / Temple +1",nil,"ipucu" end
end
function A.wikiNote(text)
  local k,level,kind=A.wikiInfo(text)
  if not k then return end
  local v=kind.." "..k..(level and (" Lv "..level) or "")
  if P.state.wiki~=v then A.note("wiki",v) end
  P.state.wiki=v
end
-- Optional level on a sign and wiki level both apply to the weakest team member.
function A.gateLevel(text)
  local s=clean(text)
  local _,level=A.wikiInfo(s)
  local n=tonumber(s:match("level%s*[:%-]?%s*(%d+)") or s:match("lvl?%.?%s*[:%-]?%s*(%d+)") or s:match("(%d+)%s*%+"))
  local min=math.max(level or 0,n or 0)
  if min==0 then return true end
  for _,m in ipairs(P.members) do
    local state=A.data(m.key)
    if not state or (state.lvl or 0)<min then return false,min end
  end
  return true,min
end
local function setGoal(g)
  if Q.goal and g and Q.goal.kind==g.kind and Q.goal.name==g.name and Q.goal.total==g.total and Q.goal.count==g.count and Q.goal.giver==g.giver and Q.goal.report==g.report and Q.goal.area==g.area and Q.goal.index==g.index then return end
  Q.goal=g
  if not g then Q.origin=nil end
  P.state.goal=g
  if g then A.note("hedef",g.kind.." "..(g.name or "-").." "..(g.count or 0).."/"..(g.total or 0)) end
end
local function done(npc)
  if npc then M.words[npc]=M.words[npc] or {};M.words[npc].untilAt=os.time()+1800 end
  Q.lastDone=os.time()
  setGoal(nil)
  A.act("Gorev onaylandi")
  A.note("tamam",npc or "log")
end
local function nameAfter(s)
  local x=s:match("kill%s+%d+%s+([%a' %-]+)") or s:match("slay%s+%d+%s+([%a' %-]+)")
    or s:match("defeat%s+%d+%s+([%a' %-]+)") or s:match("hunt%s+%d+%s+([%a' %-]+)")
  if x then return clean(x:gsub(" and .*",""):gsub(" in .*",""):gsub(" then .*",""):gsub(" to .*",""):sub(1,42)) end
end
-- Only trusted NPC or journal instructions can request a map interaction.
-- A named, fixed object must match in this area. Learned words never authorize a use.
map.areas=map.areas or {}
map.objects=map.objects or {}
map.signs=map.signs or {}
local verbs={touch=true,press=true,push=true,pull=true,activate=true,click=true,use=true}
local noun={button=true,switch=true,lever=true,stone=true,statue=true,crystal=true,altar=true,
  obelisk=true,shrine=true,pillar=true,orb=true,tablet=true,monument=true,torch=true,rune=true,seal=true,pedestal=true}
local function plain(s)
  return clean(clean(s):gsub("[^a-z0-9' %-]"," "):gsub("^the ",""):gsub("^an? ",""))
end
local function objectKey(g) return (g.area or "").."|"..g.name end
local function fixed(it)
  return it and it.isItem and it:isItem() and it.isNotMoveable and it:isNotMoveable() and
    not (it.isGround and it:isGround()) and not (it.isPickupable and it:isPickupable()) and
    not (it.isContainer and it:isContainer()) and not (it.isLyingCorpse and it:isLyingCorpse())
end
A.fixedObject=fixed
local function safeDescription(s)
  for _,word in ipairs({"pay ","cost","gold","purchase","sell ","buy ","coin","money","price","crystal coin",
    "transfer","sacrifice","trade","reset","destroy","donate","remove","lose ","cancel","forfeit","abandon","instead"," or "}) do
    if s:find(word,1,true) then return false end
  end
  return true
end
local function actionGoal(giver,steps,index)
  local q=steps[index]
  return {kind="interact",name=q.name,area=q.area,verb=q.verb,steps=steps,index=index,giver=giver}
end
-- A future hand-in in the same sentence is not evidence of completion.
local function cedrikMission(s,npc,source)
  if source~="npc" or npc~="cedrik" then return end
  local num,object,place,count=s:match("for your (%d+)%a%a mission: activate the ([%a %-]+ shrine) inside the ([%a' %-]+) spawn and defeat the boss, then return to cedrik%. progress: ([01])/1%.")
  if not num or not safeDescription(s) or s:find("?",1,true) or #object>42 or #place>46 then return end
  local g={giver=npc,mission=num,name=object,area=place,kind="interact",verb="activate",index=1,
    steps={{name=object,area=place,verb="activate"}},count=tonumber(count),total=1}
  if count=="1" then
    g.kind,g.name,g.report="talk",npc,true
  end
  setGoal(g)
  return true
end
local function missionProgress(s)
  local g=Q.goal
  if not g or not g.mission or g.giver~="cedrik" or g.report then return end
  if s:find("failed") or s:find("not ") or s:find("cannot") then return end
  local context=s:find("cedrik") or s:find("mission "..g.mission.."%f[%D]") or
    s:find(g.mission.."%a%a mission") or s:find(g.name,1,true) or s:find(g.area,1,true)
  if context and (s:find("1%s*/%s*1%f[%D]") or s:find("mission completed") or
    s:find("completed .-mission") or s:find("you can now report") or s:find("return to cedrik")) then
    setGoal({kind="talk",name=g.giver,giver=g.giver,report=true,mission=g.mission,count=1,total=1})
    return true
  end
end
local function parseActions(s,npc,source)
  if cedrikMission(s,npc,source) then return true end
  if (source~="npc" and source~="log") or not safeDescription(s) or s:find("?",1,true) or s:find(" not ") or s:find("don't") or s:find("avoid ") or s:find("never ") or s:find("for %d+") then return end
  local seq,zone={},nil
  local text=s:gsub("then ", ". "):gsub(" and ", ". "):gsub(", ", ". "):gsub(";%s*", ". ")
  for chunk in text:gmatch("[^%.!]+") do
    local part=clean(chunk)
    local location=part:match("go to (.+)$") or part:match("travel to (.+)$") or part:match("head to (.+)$") or part:match("^enter (.+)$")
    if location then zone=plain(location) end
    for w,tail in part:gmatch("(%a+)%s+()") do
      if verbs[w] then
        local obj=part:sub(tail):gsub("^on ","")
        local what,where=obj:match("^(.+) in (.+)$")
        if not what then what,where=obj:match("^(.+) at (.+)$") end
        if not what then what,where=obj:match("^(.+) inside (.+)$") end
        if where then zone=plain(where) end
        local name=plain(what or obj)
        if not noun[name:match("(%a+)$")] or #name>42 or (zone and (#zone<3 or #zone>46)) then return end
        if not zone and not name:find(" ") then return end
        seq[#seq+1]={name=name,area=zone,verb=w}
        break
      end
    end
  end
  if #seq==0 or #seq>5 then return end
  local old=Q.goal
  if old and old.kind=="interact" and old.steps and objectKey(old.steps[1])==objectKey(seq[1]) then return true end
  setGoal(actionGoal(npc,seq,1))
  return true
end
local function areaName(s)
  local a=s:match("you have entered ([^%.!%[%]:]+)") or s:match("^you entered ([^%.!%[%]:]+)") or s:match("^welcome to ([^%.!%[%]:]+)")
  if a then
    a=plain(a)
    if #a>=3 and #a<=46 then return a end
  end
end
local function rememberPlace(zone,p)
  if not zone or not p then return end
  A.zoneName=zone
  map.areas[zone]=P.copyPos(p)
  A.note("bolge",zone)
end
P.on("selfMove",function(p,prev)
  if not p or not prev or A.distance(p,prev)<5 then return end
  local last=P.state.tr and P.state.tr[1]
  local k=last and last.enter and P.posKey(last.enter)
  A.zoneName,A.spawnArea=nil,nil
  if k and map.signs[k] then rememberPlace(map.signs[k],p) end
  if A.areaMsg and now-A.areaMsg.at<=750 then rememberPlace(A.areaMsg.name,p) end
end)
function A.sameArea(g,my)
  if not g.area then return true end
  if A.zoneName and (A.zoneName==g.area or A.zoneName==g.area.." spawn") then return true end
  if g.mission and A.spawnArea==g.area then return true end
  if A.zoneName then return false end
  return A.distance(my,map.areas[g.area])<=30
end
function A.objectName(value)
  return plain(clean(value):gsub("^you see ",""):match("^[^%.\n]+") or "")
end
local clicked
P.on("text",function(_,text)
  if not A.active or A.mode~="auto" then return end
  local s=clean(text)
  local zone=areaName(s)
  if zone then A.areaMsg={name=zone,at=now};rememberPlace(zone,P.me():getPosition()) end
  local g=Q.goal
  if g and g.mission and not g.report then
    if s:find("shrine") or s:find("cedrik") or s:find("boss") or s:find("mission") or s:find("you have entered") or s:find("you cannot use") then
      P.state.missionLine={at=os.time(),text=s:sub(1,240)}
      A.note("gorev",s:sub(1,130))
    end
    if missionProgress(s) then
      if clicked and clicked.id==objectKey(g) then P.state.usedObject={code=clicked.code,ok=true};clicked=nil end
      return
    end
  end
  if not clicked or not g or g.kind~="interact" or clicked.id~=objectKey(g) or now-clicked.at>5500 then return end
  if s:find("not ") or s:find("failed") or s:find("can't") or s:find("^you see") or s:find("cannot") then return end
  local success=(s:find("you have activated") or s:find("you touched") or s:find("you have touched") or
    s:find("you pressed") or s:find("you have pressed") or s:find("you pulled") or s:find("you have pulled")
    or s:find("you pushed") or s:find("you activated") or s:find("has been activated") or s:find("successfully used"))
  if not success or not s:find(g.name,1,true) then return end
  local record={pos=clicked.pos,id=clicked.item,at=os.time(),verified=true}
  map.objects[clicked.id]=record
  P.state.usedObject={code=clicked.code,ok=true}
  A.teach("interact",g.verb.." "..g.name.." in "..(g.area or ""))
  A.note("nesne","Onay "..g.name)
  clicked=nil
  if g.mission then
    setGoal({kind="boss",name=g.name,giver=g.giver,area=g.area,mission=g.mission,count=0,total=1})
  elseif g.steps[g.index+1] then setGoal(actionGoal(g.giver,g.steps,g.index+1))
  elseif g.giver then setGoal({kind="talk",name=g.giver,giver=g.giver,report=true})
  else setGoal({kind="check",name=g.name});A.scanSoon=now+1500 end
end)
P.on("aiReset",function()
  clicked,A.switching,P.state.useJob,P.state.usedObject=nil,nil,nil,nil
end)
P.every("ai.interaction",200,function(t)
  A.switching=false
  if not A.active or A.mode~="auto" or A.fighting or A.manual or not A.groupOK or A.busy or A.scan or A.updating then return end
  local lead=A.data(P.leaderKey)
  local job=lead and lead.useJob
  local g=Q.goal
  if not job or job.run~=A.run or job.who~=P.myKey or not g or g.kind~="interact" or job.key~=objectKey(g) then return end
  if P.state.usedObject and P.state.usedObject.code==job.code then return end
  A.switching=true
  if clicked and clicked.code==job.code then
    if t-clicked.at>5700 then P.state.usedObject={code=job.code,ok=false} end
    return
  end
  local my=P.me():getPosition()
  if g.area and A.zoneName and not A.sameArea(g,my) and not (g.mission and job.areaVerified and not isInPz()) then return end
  if not A.sameArea(g,my) and not job.areaVerified then return end
  if A.distance(my,job.pos)>1 then
    if A.distance(my,job.pos)<=8 then P.Follow.goTo(t,job.pos,{precision=1,longWalk=false,steps=2}) end
    return
  end
  local tile=g_map.getTile(job.pos)
  local it=tile and tile:getTopUseThing()
  if fixed(it) and it:getId()==job.item and job.key==objectKey(g) then
    clicked={code=job.code,pos=job.pos,item=job.item,id=job.key,at=t}
    A.act(g.verb.." "..g.name)
    g_game.use(it)
  end
end)
A.objectKey=objectKey

local function inspect(text,npc,source)
  local s=clean(text)
  local g=Q.goal
  if source=="system" and g and g.mission then return missionProgress(s) or false end
  if source=="system" and P.state.board and s:find("task") then
    for _,r in ipairs(P.state.board.rows or {}) do
      if s:find(r.name,1,true) then return false end
    end
  end
  if source=="system" and not g and not (s:find("task") or s:find("mission") or s:find("quest")) then return false end
  local a,b=s:match("(%d+)%s*/%s*(%d+)")
  if not a then a,b=s:match("(%d+)%s+of%s+(%d+)") end
  a,b=tonumber(a),tonumber(b)
  local explicit=s:find("task") or s:find("quest") or s:find("mission")
  local turn=s:find("return to") or s:find("report back") or s:find("claim your reward")
  if s:find("do not") or s:find("must not") or s:find("avoid ") or s:find("don't") or s:find("not complete") or s:find("not finished") or s:find("haven't") or s:find("failed") then return false end
  local finished=s:find("task completed") or s:find("quest completed") or s:find("mission completed")
    or s:find("completed the task") or s:find("completed the mission") or s:find("completed the quest")
    or s:find("received your reward") or s:find("here is your reward") or s:find("already completed")
  if source=="npc" and npc=="cedrik" and s:find("mission") and (s:find("activate ") or s:find("progress: 0/")) then
    return cedrikMission(s,npc,source) or false
  end
  if finished and not turn and (source=="npc" or source=="system") then
    if source=="system" and g and not g.report and g.giver and not s:find("reward") then
      setGoal({kind="talk",name=g.giver,giver=g.giver,report=true})
    else done(npc or (g and g.giver)) end
    return true
  end
  if parseActions(s,npc,source) then return true end
  local hunt=s:find("kill") or s:find("defeat") or s:find("slay") or s:find("hunt")
  local name=nameAfter(s)
  local known=findKey(s,map.mobs)
  if not known and hunt and C.wikiHints~=false then known=findKey(s,wiki.bosses) or findKey(s,wiki.monsters) end
  if not known and g and g.kind=="hunt" and s:find(stem(g.name),1,true) then known=g.name end
  if a and b and b>0 and a<=b and (known or (g and g.kind=="hunt" and explicit and g.total==b)) then
    local prev=(g and g.kind=="hunt" and (not known or A.matches(g.name,known))) and g or {}
    local giver=prev.giver or npc
    local mob=known or prev.name
    if a>=b then
      local dest=findKey(s,map.npcs) or giver
      if dest then setGoal({kind="talk",name=dest,giver=dest,report=true})
      else setGoal({kind="check",name=mob});A.scanSoon=now+1600 end
    elseif mob then setGoal({kind="hunt",name=mob,count=a,total=b,giver=giver}) end
    return true
  end
  if (not name or not hunt) and (turn or s:find("talk to") or s:find("speak to") or s:find("visit ")) then
    local dest=findKey(s,map.npcs) or (turn and (npc or (g and g.giver)))
    if dest then setGoal({kind="talk",name=dest,report=turn and true or false,giver=dest});return true end
  end
  if hunt and (name or known) then
    local number=tonumber(s:match("%d+"))
    local mob=name or known
    local old=(g and g.kind=="hunt" and A.matches(g.name,mob)) and g or {}
    setGoal({kind="hunt",name=mob,count=old.count or 0,total=number or old.total,giver=npc or old.giver})
    return true
  end
  return false
end
local function observe(text,npc,source)
  A.wikiNote(text)
  local ok=inspect(text,npc,source)
  if ok and Q.goal and (Q.goal.kind=="hunt" or Q.goal.kind=="talk") then
    A.teach(Q.goal.kind,text)
  end
  return ok
end
A.inspectQuest=observe
local function sortedNames(t)
  local r={}
  for k in pairs(t) do r[#r+1]=k end
  table.sort(r)
  while #r>100 do table.remove(r) end
  return r
end
local requestPath=configDir.."/ai/ask_"..P.myKey..".json"
local answerPath=configDir.."/ai/reply_"..P.myKey..".json"
local pending=nil
A.cancelLookup=function() pending=nil end
local function unknown(text,title,npc)
  local norm=clean(text)
  if norm:find("do not") or norm:find("avoid") or norm:find("don't") or norm:find("must not") then return end
  if #text<5 or (Q.goal and Q.goal.kind~="check") then return end
  local k=A.infer(text)
  if k=="interact" then A.note("ipucu","Nesne adi veya bolge belirsiz");return end
  local word=k and findKey(text,k=="hunt" and map.mobs or map.npcs)
  if word and not clean(text):find("not ") and not clean(text):find("avoid") then
    setGoal({kind=k,name=word,giver=npc})
    A.note("yerel model",k.." "..word)
    return
  end
  if not C.lookup then return end
  if pending and now-pending.at<45000 then return end
  local token=A.run.."/"..P.myKey.."/"..tostring(now)
  local q={token=token,at=os.time(),title=title or "",line=text:sub(1,480),npc=npc,
           npcs=sortedNames(map.npcs),mobs=sortedNames(map.mobs)}
  pending={at=now,token=token,giver=npc,line=text}
  g_resources.writeFileContents(requestPath,json.encode(q))
  A.note("bilinmeyen",text:sub(1,120))
end
local function readAdvice(t)
  if not pending or t-pending.at>90000 or not g_resources.fileExists(answerPath) then return end
  local ok,res=pcall(function() return json.decode(g_resources.readFileContents(answerPath)) end)
  if not ok or type(res)~="table" or res.token~=pending.token then return end
  local req=pending
  pending=nil
  if Q.goal and Q.goal.kind~="check" then return end
  local name=clean(res.name)
  if res.kind=="hunt" and map.mobs[name] then
    setGoal({kind="hunt",name=name,giver=req.giver})
  elseif res.kind=="talk" and map.npcs[name] then
    setGoal({kind="talk",name=name,giver=req.giver})
  else return end
  A.note("rehber",res.kind.." "..name)
end
local function logWindow()
  return modules and modules.game_questlog and modules.game_questlog.window
end
local function closeScan()
  local w=logWindow()
  if A.scan and w and w:isVisible() then w:hide() end
  A.scan=nil
end
function A.scanLog()
  local w=logWindow()
  if not w or not w.questlog or not w.missionlog or not g_game.requestQuestLog then
    A.note("gunluk","Standart Quest Log yok");return
  end
  if A.scan or w:isVisible() or not A.active then return end
  A.scan={phase="list",at=now,queue={}}
  g_game.requestQuestLog()
end
local function scanTick(t)
  local sc,w=A.scan,logWindow()
  if not sc or not w then return end
  if t-sc.at>4200 or A.fighting or A.busy then closeScan();return end
  if t-sc.at<450 or not w:isVisible() then return end
  if sc.phase=="list" then
    if not w.questlog:isVisible() then return end
    for _,row in ipairs(w.questlog.questList:getChildren()) do
      if row.questId and not clean(row:getText()):find("%(completed%)") then
        table.insert(sc.queue,{id=row.questId,title=row.questName or row:getText()})
      end
    end
    if #sc.queue==0 then closeScan();return end
    local index=((Q.cursor or 0)%#sc.queue)+1
    Q.cursor=index
    sc.row=sc.queue[index]
    sc.phase,sc.at="line",t
    w.missionlog.currentQuest=sc.row.id
    if w.missionlog.questName then w.missionlog.questName:setText(sc.row.title) end
    g_game.requestQuestLine(sc.row.id)
  elseif w.missionlog:isVisible() then
    local rows=w.missionlog.missionList:getChildren()
    for i=#rows,1,-1 do
      local row=rows[i]
      if row.questId==sc.row.id and row.description and #row.description>0 and not clean(row:getText()):find("completed") then
        local text=row.description
        local key=sc.row.title.." / "..row:getText()
        Q.last=key:sub(1,100)
        if not Q.goal or Q.goal.kind=="check" or Q.origin==key then
          if not observe(text,nil,"log") then unknown(text,sc.row.title) else Q.origin=key end
        end
        break
      end
    end
    closeScan()
  end
end
-- The custom mission window may use a modal. Read it without pressing any buttons.
if onModalDialog then
  onModalDialog(function(_,title,msg)
    if not A.active or A.mode~="auto" then return end
    local label=clean(title)
    if not (label:find("task") or label:find("quest") or label:find("mission")) then return end
    local line=clean(msg)
    P.state.taskWindow={title=label:sub(1,72),text=line:sub(1,350),at=os.time()}
    if line=="" or line:find("?",1,true) then return end
    if not Q.goal or Q.goal.kind=="check" or line:find("%d+%s*/%s*%d+") then
      if not observe(line,nil,"log") then unknown(line,label) end
    end
  end)
end

-- A reward chest is used by each party member in order. A click alone is never a receipt.
local attempt
local function chestJob()
  if not A.active or A.mode~="auto" then return end
  local lead=A.data(P.leaderKey)
  local job=lead and lead.treasure
  if job and lead.run==A.run and job.run==A.run and job.who==P.myKey then return job end
end
function A.fixedChest(it)
  return it and it.isItem and it:isItem() and it.isNotMoveable and it:isNotMoveable() and
    it.isContainer and it:isContainer() and not (it.isLyingCorpse and it:isLyingCorpse()) and
    not (it.isPickupable and it:isPickupable())
end
P.on("aiReset",function()
  attempt,A.claiming,P.state.claim,P.state.treasure=nil,nil,nil,nil
end)
P.on("text",function(_,text)
  local job=chestJob()
  if not job or not attempt or attempt.code~=job.code or not attempt.used or now-attempt.used>4500 then return end
  local s=clean(text)
  local title=s:match("^you have completed the ([%a%d '%-]+ quest) and earned %d+ permanent talent points?[%.!]?$")
  if (not title and s:find("talent point")) or s:find("not enough") or s:find("cannot carry") or s:find("no room") or s:find("empty handed") then return end
  if title or s:find("^you have found ") or s:find("^you have received your reward") or
    s:find("^you have received .+ammo slot") or s:find("^you have obtained .+ammo slot") or
    s:find("^you have already completed this quest") or s:find("^you have already taken .+reward") or
    s:find("^you have already received") or s:find("^you already completed this quest") then
    A.wikiNote(s)
    P.state.claim={code=job.code,ok=true,receipt=s:sub(1,125),title=title}
    M.chestReceipts=M.chestReceipts or {}
    M.chestReceipts[P.posKey(job.pos)]={at=os.time(),item=job.item,receipt=s:sub(1,85)}
    A.note("sandik",s:sub(1,60))
  end
end)
P.every("ai.chest",200,function(t)
  local job=chestJob()
  A.claiming=false
  if not job or A.manual or A.fighting or A.updating or not A.groupOK or A.busy or A.scan then return end
  if P.state.claim and P.state.claim.code==job.code then return end
  if not attempt or attempt.code~=job.code then attempt={code=job.code,at=t} end
  A.claiming=true
  if t-attempt.at>13000 or (attempt.used and t-attempt.used>4800) then
    P.state.claim={code=job.code,ok=false}
    return
  end
  if attempt.used then return end
  local p=job.pos
  local d=A.distance(P.me():getPosition(),p)
  if d>1 then
    if d<=8 then P.Follow.goTo(t,p,{precision=1,steps=2,longWalk=false}) end
    return
  end
  local tile=g_map.getTile(p)
  local it=tile and tile:getTopUseThing()
  if A.fixedChest(it) and it:getId()==job.item then
    attempt.used=t
    A.act("Sandik kontrol")
    g_game.use(it)
  end
end)


-- The built-in Monsters tab is independent of NPC missions. Use the server
-- list order and confirmed portal levels. No search, cancel or investment.
local levels={rotworm=1,dragon=78,["hellfire fighter"]=172,eyebasher=81,["lost soul"]=109,
  ["hideous fungus"]=201,["frost dragon"]=54,hero=49,behemoth=115,spideraz=210,
  nightmare=165,["serpent spawn"]=190}
A.hallLevels=levels
local function readText(w,id)
  local child=w and w:getChildById(id)
  if child then return clean(child:getText()) end
  return ""
end
function A.hallEligible(name)
  local lead=A.data(P.leaderKey)
  local level=(lead and lead.boardRequest and lead.boardRequest.levels and lead.boardRequest.levels[name]) or
    (map.huntLevels and map.huntLevels[name]) or levels[name]
  if not level then return false end
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    if not s or (s.lvl or 0)<level then return false end
  end
  return true
end
local function boardRows(w)
  local list=w:getChildById("taskList")
  local info=w:getChildById("infoPanel")
  if not list or not info or readText(w,"searchEdit")~="" or readText(info,"infoTitle")~="task information" then return end
  local cur,max=readText(info,"activeTitle"):match("active tasks %((%d+)/(%d+)%)")
  cur,max=tonumber(cur),tonumber(max)
  if not cur or max~=3 or cur>max then return end
  local rows,found={},false
  for _,item in ipairs(list:getChildren()) do
    local id=tonumber(item:getId():match("^task_(%d+)$"))
    local name=readText(item,"name")
    if id and id==1 and name=="rotworm" then found=true end
    if id and #name>0 and #name<45 then
      local text=readText(item,"status")
      local n,total=text:match("(%d+)%s*/%s*(%d+)")
      local done=text:find("completed") or text=="done" or text=="claimed"
      local ready=text:find("claim") or text:find("ready") or (n and tonumber(n)>=tonumber(total) and tonumber(total)>0)
      local state=done and "done" or (ready and "reward" or (text:find("active") and "active" or (text=="" and "free" or "locked")))
      rows[#rows+1]={item=item,name=name,id=id,state=state,n=tonumber(n),total=tonumber(total),text=text}
    end
  end
  if not found then return end
  return rows,info,cur
end
local T={next=0}
local function finishPanel(t,why)
  if T.own and T.win and T.win:isVisible() and modules.game_tasks.hide then modules.game_tasks.hide() end
  local b=P.state.board or {}
  P.state.board=b
  b.reason,b.busy,b.run,b.at,b.key=why,false,A.run,os.time(),T.request
  if not b.rows and T.previous and T.previous.rows then
    b.rows,b.active,b.total=T.previous.rows,T.previous.active,T.previous.total
  end
  T={request=T.request,next=t+((why=="mola" and 3600) or (why and 30000) or (T.fill and 60000 or 12500))}
  if why then A.note("task",why) end
end
P.on("aiReset",function()
  if T.own and modules and modules.game_tasks and modules.game_tasks.hide then pcall(modules.game_tasks.hide) end
  T={next=0}
  P.state.board=nil
end)
P.on("text",function(_,line)
  if not A.active or A.mode~="auto" then return end
  local s=clean(line)
  if not (s:find("task") or s:find("kills")) then return end
  local b=P.state.board
  if not b then return end
  for _,r in ipairs(b.rows or {}) do
    if r.state=="active" and s:find(r.name,1,true) then
      b.last=s:sub(1,105)
      local count,total=s:match("(%d+)%s*/%s*(%d+)")
      if total and tonumber(total)==r.total then r.n=math.max(r.n or 0,tonumber(count)) end
      if s:find("for completing the ",1,true) and s:find(r.name.." task",1,true) and s:find("you have gained",1,true) then
        r.state,r.text,r.n="done","completed",r.total
      end
      if r.n==r.total or s:find("complet") or s:find("claim") then T.next=0 end
    end
  end
end)
local function monitorBoard(t)
  if not A.active or A.mode~="auto" or not A.readyFight or not g_ui or not modules or not modules.game_tasks then return end
  local lead=A.data(P.leaderKey)
  if not lead or not lead.boardRequest or lead.boardRequest.run~=A.run then return end
  if A.manual or A.fighting or A.updating or A.busy or A.scan or A.switching or A.claiming or (P.Talent and P.Talent.priority()) then
    if T.win then finishPanel(t,"mola") end
    return
  end
  local req=lead.boardRequest
  if not req.fill and not A.groupOK then return end
  if not T.win and t<T.next and T.request==req.key then return end
  if T.win and req.key~=T.request then finishPanel(t,"bolge gecisi");return end
  if not T.win then
    if not A.healthy or not A.readyFight or (not A.groupOK and not isInPz()) then return end
    local w=g_ui.getRootWidget():recursiveGetChildById("tasksWindow")
    if not w or w:getText()~="Tasks" then return end
    T={win=w,own=not w:isVisible(),at=t,next=t+(req.fill and 1100 or 650),request=req.key,fill=req.fill,previous=P.state.board}
    P.state.board={busy=true,run=A.run}
    if T.own then modules.game_tasks.show()
    elseif modules.game_tasks.refresh then modules.game_tasks.refresh() end
    return
  end
  if t<T.next then return end
  local w=T.win
  if not w:isVisible() or t-T.at>16500 then return finishPanel(t,"pencere kapali") end
  local rows,info,cur=boardRows(w)
  if not rows then
    if t-T.at>3500 then finishPanel(t,"Monsters listesi yok") end
    return
  end
  local b={busy=true,rows={},active=cur,run=A.run,message=readText(w,"message"):sub(1,90),total=#rows}
  P.state.board=b
  local pick,match
  for _,r in ipairs(rows) do
    if A.hallEligible(r.name) then
      b.rows[#b.rows+1]={name=r.name,id=r.id,state=r.state,n=r.n,total=r.total,text=r.text}
      if T.pick==r.name then match=r end
      if not pick and (r.state=="reward" or (r.state=="free" and cur<3 and req.fill and isInPz())) then pick=r end
    end
  end
  if T.sent then
    if match and match.state~=T.before then
      A.note("task",match.name.." "..match.state)
      T.pick,T.sent,T.before=nil,nil,nil
      T.next=t+300
    elseif t-T.sent>4200 then return finishPanel(t,"Onay yok "..T.pick)
    elseif not T.refreshed and t-T.sent>1850 then
      modules.game_tasks.refresh()
      T.refreshed=true
      T.next=t+850
    end
    return
  end
  if T.pick then
    local action=info:getChildById("actionButton")
    local value=readText(info,"actionButton")
    local kills=readText(info,"infoKills"):match("^kills:%s*(%d+)$")
    local valid=match and match.state==T.before and readText(info,"infoName")==match.name and kills
      and action and action:isVisible() and action:isEnabled() and action.onClick
    local grant=valid and match.state=="reward" and (value=="claim" or value=="claim reward")
    local start=valid and match.state=="free" and value=="start" and cur<3 and req.fill and isInPz()
    if not start and not grant then return finishPanel(t,"Secim teyitsiz "..T.pick) end
    T.sent,T.refreshed,T.next=t,false,t+990
    action:onClick()
    return
  end
  if not pick then return finishPanel(t) end
  if not pick.item.onClick or not pick.item:isEnabled() then return finishPanel(t,"Secilemiyor "..pick.name) end
  T.pick,T.before,T.next=pick.name,pick.state,t+440
  pick.item:onClick()
end
P.every("ai.tasks",200,function(t)
  local ok,err=pcall(monitorBoard,t)
  if not ok then
    local why=tostring(err):sub(1,115)
    T={next=t+60000,request=T.request}
    P.state.board={reason=why,busy=false,run=A.run,at=os.time(),key=T.request}
    A.note("task",why)
  end
end)

local function validNPC(key)
  local c=A.screen and A.screen.npcs[key]
  return c and not c:isRemoved() and A.distance(P.me():getPosition(),c:getPosition())<=C.npcRange and c
end
local blocked={"cancel","quit","restart","abandon","give up","replace","forfeit","change","skip","lose","surrender","forget","rob","drop your","hand me","give your","renounce","stop this","reject","gold","money","coin","platinum","crystal","cost","pay ","trade","delete","transfer","donate",
 "sell","buy","deposit","withdraw","premium","teleport","travel","reset","sacrifice","exchange","spend","price","offer me","give me","lose ","remove ","for %d+","%d+ gp","%d+k%f[%A]"}
local function risk(s)
  for _,word in ipairs(blocked) do if s:find(word) then return true end end
end
local function finish(d,result)
  if d.sent and validNPC(d.name) and not A.fighting and result~="riskli teklif" then NPC.say("bye") end
  P.state.answer={id=d.id,status=result}
  A.note("npc",d.name.." "..result)
  local hist=M.words[d.name] or {}
  M.words[d.name]=hist
  hist.last=result
  hist.nextTry=os.time()+(result=="ok" and 30 or 120)
  if result=="ok" then hist.keyword=d.key;hist.success=(hist.success or 0)+1 end
  hist.untilAt=math.max(hist.untilAt or 0,os.time()+(result=="ok" and 240 or 90))
  A.dialog,A.holdFollow=nil,false
end
P.on("talk",function(name,_,mode,text)
  local d=A.dialog
  if not A.active or not d or not d.sent or P.key(name)~=d.name or not validNPC(d.name) then return end
  if mode~=10 and mode~=51 and mode~=1 then return end
  d.reply=((d.reply or "").." "..tostring(text)):sub(1,900)
  d.replied=now
  P.state.npcLine={name=d.name,at=os.time(),text=d.reply:sub(1,420),word=d.word}
  if d.word=="hi" then P.state.npcIntro=P.state.npcLine end
  if d.name=="daily tasker" and d.word~="hi" then P.state.dailyReply=P.state.npcLine end
end)
P.on("text",function(_,text)
  if not A.active or A.mode~="auto" then return end
  local s=clean(text)
  if s:find("quest") or s:find("task") or s:find("mission") or s:find("killed") or (Q.goal and Q.goal.report and s:find("received your reward")) or s:find("%d+%s*/%s*%d+") then
    if not (s:find("talent") or s:find("experience") or s:find("damage")) then observe(s,nil,"system") end
  end
end)
local function send(d,word)
  if not validNPC(d.name) then return end
  d.sent,d.word,d.reply,d.tries=now,word,nil,d.tries+1
  if word~="hi" and word~="yes" then d.key=word end
  if word=="hi" then say("hi") else NPC.say(word) end
  A.act(d.name.." > "..word)
end
local function talk(t,job)
  if job.who~=P.myKey or (P.state.answer and P.state.answer.id==job.id) then return end
  if not A.dialog or A.dialog.id~=job.id then
    A.dialog={id=job.id,name=job.name,start=t,tries=0}
  end
  local d=A.dialog
  A.holdFollow=true
  if t-d.start>20000 then return finish(d,"zaman asimi") end
  if not validNPC(d.name) then
    if d.sent then return finish(d,"uzakta") end
    local p=map.npcs[d.name] or job.pos
    if p then P.Follow.goTo(t,p,{precision=2,longWalk=false}) end
    return
  end
  if not d.sent then
    for key in pairs(A.screen.npcs) do
      if key~=d.name and validNPC(key) and A.distance(P.me():getPosition(),A.screen.npcs[key]:getPosition())
          <=A.distance(P.me():getPosition(),A.screen.npcs[d.name]:getPosition()) then return finish(d,"birden cok NPC") end
    end
    return send(d,"hi")
  end
  if not d.reply then
    if t-d.sent>4200 then return finish(d,"cevap yok") end
    return
  end
  if t-d.sent<950 or t-d.replied<400 then return end
  local s=clean(d.reply)
  if not s:find("?",1,true) and not (s:find("do not") or s:find("avoid ") or s:find("don't")) and parseActions(s,d.name,"npc") then return finish(d,"ok") end
  if d.word=="hi" then
    -- Explicit task branches offered by the Hunting Room NPCs. No trade action.
    if d.name=="daily tasker" and s:match("do you want to start an? daily task or trade%?$") and not risk(s:gsub(" or trade%?$","")) then
      return send(d,"daily task")
    end
    if d.name=="cedrik" and s:find("do you want to start an? mission%?$") and not risk(s) then
      local q=Q.goal
      if q and q.report and q.giver=="cedrik" and q.mission and q.count==q.total and q.total==1 then return send(d,"report") end
      return send(d,"mission")
    end
  end
  if d.name=="daily tasker" and d.word=="daily task" then
    local level=tonumber(s:match("at least level (%d+) to start a daily task"))
    if level then
      M.words[d.name]=M.words[d.name] or {}
      M.words[d.name].level=level
      return finish(d,"seviye "..level)
    end
  end
  if d.word=="report" and d.name=="cedrik" and Q.goal and Q.goal.report and Q.goal.mission and
    (s:find("you have completed") or s:find("you completed") or s:find("you earned") or s:find("you have earned")) and
    (s:find("mission") or s:find("talent point")) and not risk(s) and not s:find("not ") then
    done(d.name)
    return finish(d,"ok")
  end
  if risk(s) then return finish(d,"riskli teklif") end
  local context=s:find("quest") or s:find("mission") or s:find("task")
  local question=s:find("?",1,true) or s:find("say yes")
  local accept=s:find("accept") or s:find("start") or s:find("take on") or s:find("ready") or s:find("want to")
      or s:find("would you like") or s:find("report") or s:find("claim") or s:find("complete")
  if question and context and accept and d.word~="yes" and d.tries<5 and not s:find("item") and not s:find("bring") and not s:find("deliver") and not s:find("hand over") then
    d.offer=s
    return send(d,"yes")
  end
  if d.word=="yes" and d.offer and not question and (s:find("accepted") or s:find("started") or s:find("good luck")) then
    if observe(s,d.name,"npc") or observe(d.offer,d.name,"npc") then return finish(d,"ok") end
  end
  if not question and observe(s,d.name,"npc") then return finish(d,"ok") end
  if d.tries>=5 then return finish(d,"adim siniri") end
  if d.word=="hi" then
    local hist=M.words[d.name] or {}
    local q=Q.goal
    local kw=(q and q.report and s:find("report") and "report") or (s:find("task") and "task")
        or (s:find("mission") and "mission") or (s:find("quest") and "quest") or hist.keyword or "mission"
    if kw=="mission" or kw=="quest" or kw=="task" or kw=="report" then return send(d,kw) end
  end
  for _,kw in ipairs(C.extraKeywords) do
    if kw:match("^[a-z ]+$") and #kw<=30 and not risk(kw) and kw~="yes" and kw~=d.word
      and d.reply:lower():find("{"..kw.."}",1,true) then return send(d,kw) end
  end
  if not question and (context or d.word=="yes") then unknown(s,nil,d.name) end
  finish(d,"belirsiz")
end
function A.cancelConversation(reason)
  if P.isLeader then
    if P.state.job then
      local k=P.state.job.name
      M.words[k]=M.words[k] or {}
      M.words[k].untilAt=math.max(M.words[k].untilAt or 0,os.time()+100)
    end
    P.state.job=nil
  end
  A.dialog,A.busy,A.holdFollow=nil,false,false
  A.act(reason or "Bekle")
end
function A.openConversation(name,pos)
  if not P.isLeader or P.state.job or not A.groupOK or A.scan then return end
  A.queue={i=1,name=name,pos=pos,at=now}
  P.state.job={who=P.members[1].key,id=A.run.."_"..now,name=name,pos=pos}
  A.busy=true
  P.Follow.stop()
end
local function conversations(t)
  local lead=A.data(P.leaderKey)
  ---@type table|nil
  local job
  if lead and lead.run==A.run then job=lead.job end
  if not job then A.dialog,A.busy,A.holdFollow=nil,false,false;return end
  if not A.readyFight or not A.healthy or A.fighting or A.manual then return A.cancelConversation("NPC mola") end
  if A.scan then closeScan() end
  A.busy=true
  if A.dialog and A.dialog.id~=job.id then A.dialog,A.holdFollow=nil,false end
  if P.isLeader then
    local s=A.data(job.who)
    if (s and s.answer and s.answer.id==job.id) or t-A.queue.at>22500 then
      local q=A.queue
      if s and s.answer and s.answer.id==job.id and (s.answer.status=="riskli teklif" or
          (q.i==1 and s.answer.status~="ok" and not Q.goal)) then return A.cancelConversation(s.answer.status) end
      q.i,q.at=q.i+1,t
      if q.i>#P.members then return A.cancelConversation("NPC bitti") end
      job={id=A.run.."_"..t,who=P.members[q.i].key,name=q.name,pos=q.pos}
      P.state.job=job
    end
  end
  talk(t,job)
end
P.on("aiStart",function()
  P.state.goal=Q.goal
  A.scanSoon=now+1800
end)
P.on("aiReset",function() pending=nil;A.scanSoon=nil;A.queue=nil;closeScan() end)
P.every("ai.quests",250,function(t)
  if not A.active or A.mode~="auto" or not A.screen then return end
  if A.updating and not A.busy and not A.scan then return end
  if not A.readyFight then if A.busy then A.cancelConversation("Eksik takim") end;if A.scan then closeScan() end;return end
  if A.claiming or A.switching or P.state.useJob or P.state.treasure then return end
  readAdvice(t)
  if C.autoTalk then conversations(t) end
  if A.scan then
    local ok,msg=pcall(scanTick,t)
    if not ok then A.scan=nil;A.note("gunluk",tostring(msg):sub(1,95)) end
  elseif C.scanQuestLog and t>=(A.scanSoon or 1e16) and not A.busy and not A.fighting and not A.manual then
    A.scanSoon=t+120000
    if not Q.goal or Q.goal.kind=="check" then A.scanLog() end
  end
end)
