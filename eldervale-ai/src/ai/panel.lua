local P=Party
local A=P.AI
local summary,notes,errors={},{},{}
local report=configDir.."/ai/rapor_"..P.myKey..".txt"
-- Bounded, deduplicated log. No normal chat or authentication data.
function A.note(tag,msg)
  msg=tostring(msg):gsub("[\r\n]+"," "):sub(1,120)
  local key=tag.." | "..msg
  if not notes[key] then
    notes[key]={hits=0}
    table.insert(summary,key)
    if #summary>14 then notes[table.remove(summary,1)]=nil end
  end
  local r=notes[key]
  r.hits,r.at=r.hits+1,os.date("%H:%M:%S")
  A.changed=true
end
local oldWarn=P.warn
P.warn=function(msg,key,every)
  A.note("HATA",msg)
  local t=now
  if key and key:find("^tick:ai%.") then
    local r=errors[key] or {n=0,at=t}
    r.n=t-r.at<5000 and r.n+1 or 1
    r.at=t
    errors[key]=r
    if r.n==3 and A.active then A.halt(true);warn("Tekrarlanan hata. F8 korumasi.") end
  end
  oldWarn(msg,key,every)
end
local function shorten(s,n)
  s=tostring(s or "-")
  return #s>n and (s:sub(1,n-2).."..") or s
end
local function line(g)
  if not g then return "-" end
  local text=g.name or "-"
  if g.total then text=text.." "..(g.count or 0).."/"..g.total end
  return g.kind.." "..text
end
function A.report()
  local lines={"EldervaleAI 1.9.3 | "..P.myName.." | "..A.status.." | "..os.date("%d.%m %H:%M:%S"),
    "Mod "..A.mode.." | "..A.msg.." | "..(A.travel or P.Follow.status or "-"),
    "Yuruyus "..(A.quick() and "seri" or "normal").." | Haste "..(P.state.hasteConfirmed or 0).."/"..(P.state.hasteCasts or 0),
    "Wiki "..(P.state.wiki or "-"),
    "Gorev "..line(P.state.goal).." | Log "..(P.store.quests.last or "-"),
    "Talent "..(P.Talent and P.Talent.area or "-").." | "..(A.zoneName or "-"),
    "Gecis "..#P.Follow.routes.." | "..P.Book.summary(),
    "Hedef "..tostring(P.state.locked or "-").." | Saldiri "..(P.state.damageCasts or 0).." | Taunt "..(P.state.taunts or 0).." | Alan "..(P.state.crossed or 0).."/"..(P.state.fieldSteps or 0)}
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    lines[#lines+1]=m.name.." | "..(s and (tostring(s.hp).."/"..tostring(s.mp).." | "..(s.action or "-").." | "..line(s.goal)) or "offline")
  end
  for _,k in ipairs(summary) do
    local r=notes[k]
    lines[#lines+1]=r.at.." x"..r.hits.." "..k
  end
  g_resources.writeFileContents(report,table.concat(lines,"\n").."\n")
  A.changed=false
end
local function label(id,text,color)
  local w=addLabel(id,text)
  if w.setColor then w:setColor(color) end
  return w
end
label("evTitle","ELDERVALE  /  "..P.myName,"#9ce6df")
local release=label("evVersion","1.1","#95c9ff")
local state=label("evState","Baglaniyor","#f7d98d")
local rows={}
for _,m in ipairs(P.members) do rows[m.key]=label("ev_"..m.key,m.name,"#cccccc") end
addSeparator("ev1")
local live=label("evLive","-","#a5eab1")
local route=label("evRoute","-","#95c9ff")
local objective=label("evGoal","-","#ebd3a7")
if P.isLeader then
  addButton("evAuto","F6   Otonom",function() A.begin("auto") end)
  local speedButton
  local function speedTitle() return P.state.fast and "Yuruyus  /  Seri" or "Yuruyus  /  Normal" end
  speedButton=addButton("evSpeed",speedTitle(),function()
    P.state.fast=not P.state.fast
    P.store.fastTravel=P.state.fast
    if speedButton and speedButton.setText then speedButton:setText(speedTitle()) end
    A.note("yuruyus",speedTitle())
  end)
  addButton("evFarm","F7   Farm",function() A.begin("farm") end)
  addButton("evAssist","F9   Lider bende",function() A.begin("assist") end)
  singlehotkey("F6",function() A.begin("auto") end)
  singlehotkey("F7",function() A.begin("farm") end)
  singlehotkey("F9",function() A.begin("assist") end)
end
local function stop() A.halt(true);A.note("kontrol","F8");A.report() end
P.on("beforeWrite",function(s)
  s.status=A.status
  s.zone=A.zoneName
  s.pace=A.quick() and "seri" or "normal"
  s.activity=A.active and A.mode or (A.guard and "guard" or "stop")
  s.travel=A.travel or (not P.isLeader and A.active and P.Follow.status or nil)
  s.targetName=A.focus and not A.focus:isRemoved() and A.focus:getName() or nil
  s.lastEvent=summary[#summary]
  s.taskLabel=line(s.goal)
  s.lvl=P.me():getLevel()
end)
-- The optional desktop panel may select a mode only for this boot, using a fresh local file.
-- A manual one-shot purchase request is bound to one client session. No background buying.
local neckSlot=InventorySlotNeck or SlotNeck or 2
local function neck()
  local ok,it=pcall(function() return P.me():getInventoryItem(neckSlot) end)
  if not ok then return -1 end
  return it and it:getId() or 0,it
end
local function bags()
  local ids={}
  for _,bag in pairs(g_game.getContainers() or {}) do
    if bag.getItems then
      for _,it in ipairs(bag:getItems() or {}) do
        local k=tostring(it:getId())
        ids[k]=(ids[k] or 0)+1
      end
    end
  end
  return ids
end
local orderAt,seenBefore,lookedAt,looking,confirmed
P.on("beforeWrite",function(s)
  s.neck=neck()
  s.aolVerified=P.store.aolId and s.neck==P.store.aolId or false
end)
local function requestAol(cmd)
  if P.store.aolRequest==cmd.id or orderAt or not P.online() or P.me():isDead() or not isInPz()
      or A.manual or A.busy or A.updating or A.fighting or (P.state.stopSerial or 0)~=cmd.stopSerial then return end
  if neck()~=0 or P.state.neck~=0 then P.state.aol="Kolye dolu";return end
  P.store.aolRequest=cmd.id
  orderAt,seenBefore=now,bags()
  P.state.aol="Istek gonderildi"
  if P.store.aolId then
    local item=findItem(P.store.aolId)
    if item then
      g_game.move(item,{x=65535,y=neckSlot,z=0},1)
      P.state.aol="Cantadan takiliyor"
      return
    end
  end
  say("!aol")
  A.note("aol","Tek istek")
end
P.on("text",function(_,text)
  if not orderAt or now-orderAt>14000 then return end
  local s=tostring(text or ""):lower()
  if s:find("amulet of loss") or s:find("aol") or s:find("not enough") or s:find("you bought") or s:find("money") then
    P.state.aolReply=s:sub(1,145)
    A.note("aol",s:sub(1,90))
  end
  if looking and now-(lookedAt or 0)<1900 and (s:find("^you see an amulet of loss") or s:find("^you see a amulet of loss")) then
    confirmed=looking
    P.store.aolId=confirmed
    local item=findItem(confirmed)
    if neck()==0 and item and isInPz() and not P.me():isDead() then g_game.move(item,{x=65535,y=neckSlot,z=0},1) end
    looking=nil
  end
end)
P.every("ai.amulet",350,function(t)
  if not orderAt then return end
  if t-orderAt>14500 or not isInPz() or P.me():isDead() then
    orderAt,looking,A.checkingNeck=nil,nil,nil
    return
  end
  local id,it=neck()
  if id>0 then
    P.state.aol=(id==confirmed or id==P.store.aolId) and "AOL takili" or ("Kolye #"..id)
  elseif id==0 and t-orderAt>850 then
    local added={}
    for k,n in pairs(bags()) do if n>(seenBefore[k] or 0) then added[#added+1]=k end end
    if #added>0 then P.state.aolNew=table.concat(added,",") end
    if #added==1 then id=math.floor(tonumber(added[1]) or 0);it=findItem(id) end
  end
  if it and not lookedAt and g_game.look and not (P.Identify and P.Identify.pending) and not A.looking and t-orderAt>800 then
    looking,lookedAt,A.checkingNeck=id,t,true
    pcall(g_game.look,it)
  elseif lookedAt and t-lookedAt>2100 then A.checkingNeck=nil end
end)


local command=configDir.."/ai/control.json"
local ack=nil
P.every("ai.control",200,function()
  if not A.ready or not g_resources.fileExists(command) then return end
  local ok,cmd=pcall(function() return json.decode(g_resources.readFileContents(command)) end)
  if not ok or type(cmd)~="table" or type(cmd.id)~="string" or cmd.id==ack then return end
  ack=cmd.id
  if type(cmd.at)~="number" or math.abs(os.time()-cmd.at)>3 or type(cmd.boots)~="table"
    or cmd.boots[P.myKey]~=A.boot then return end
  if cmd.mode=="aol" then requestAol(cmd)
  elseif cmd.mode=="stop" then stop()
  elseif P.isLeader and (cmd.mode=="auto" or cmd.mode=="farm" or cmd.mode=="assist") then
    for _,m in ipairs(P.members) do
      local s=A.data(m.key)
      if not s or cmd.boots[m.key]~=s.boot then return end
    end
    A.begin(cmd.mode)
  end
end)
local btn=addButton("evStop","F8   TUMUNU DURDUR",stop)
if btn.setColor then btn:setColor("#ff9999") end
singlehotkey("F8",stop)
addButton("evLog","Gorevleri tara",function()
  if A.active and A.mode=="auto" and not A.fighting then A.scanLog() else warn("Otonom modda, savas disinda tara.") end
end)
addButton("evClear","Hedefi unut",function()
  if A.dropRoute then A.dropRoute() end
  A.cancelLookup()
  P.store.quests.goal,P.state.goal,P.store.quests.origin=nil,nil,nil
  A.note("kontrol","Gorev hedefi temizlendi")
end)
if P.isLeader and A.journey and A.journey.data then addButton("evReplay","Temple rotasini yenile",A.replay) end
addButton("evReport","Kisa rapor kaydet",function() A.report();info("ai/rapor_"..P.myKey..".txt") end)
P.on("aiStart",function() A.note("kontrol",A.mode) end)
P.every("ai.panel",450,function(t)
  release:setText(shorten("1.9.3  "..(P.state.update or "-"),25))
  state:setText(A.status.."  "..(A.count or 1).."/4")
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    local h=s and tonumber(s.hp)
    local w=rows[m.key]
    w:setText(m.name..(h and ("  "..h.." HP  "..(s.mp or 0).." MP") or "  -"))
    w:setColor(not h and "#999999" or (h<55 and "#ff8989" or (h<80 and "#f4cf76" or "#9be0ac")))
  end
  live:setText(shorten((A.active or A.guard) and A.msg or "Hazir",23))
  route:setText(shorten(A.busy and "NPC" or A.travel or (not P.isLeader and A.active and P.Follow.status) or "-",23))
  local e=P.state.explore
  local caption=e and (e.pause or (e.step<=e.total and ("Gecit "..e.step.."/"..e.total) or ("Kesif "..e.depth.." | Portal "..e.found)))
  local ht=P.Talent and (P.Talent.area or (P.Talent.provisional and ("? "..P.Talent.provisional)))
  if P.state.goal and P.state.goal.kind=="interact" then caption=P.state.goal.verb.." "..P.state.goal.name end
  local job=e and (e.task or (e.trip and e.trip.name))
  if job then caption=job end
  for _,r in ipairs(P.state.board and P.state.board.rows or {}) do
    if r.state=="active" and (not job or r.name==job) then
      caption=r.name.." "..(r.n or 0).."/"..(r.total or "?")
      break
    end
  end
  if ht then caption="Talent "..ht.." "..(caption or "") end
  objective:setText(shorten(caption or line(P.state.goal),23))
  if A.changed and t-(A.reportAt or -1e9)>15000 then A.reportAt=t;A.report() end
end)
