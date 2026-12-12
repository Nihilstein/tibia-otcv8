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
local function setGoal(g)
  if Q.goal and g and Q.goal.kind==g.kind and Q.goal.name==g.name and Q.goal.total==g.total and Q.goal.count==g.count and Q.goal.giver==g.giver and Q.goal.report==g.report then return end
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
local function inspect(text,npc,source)
  local s=clean(text)
  local g=Q.goal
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
  if finished and not turn and (source=="npc" or source=="system") then
    if source=="system" and g and not g.report and g.giver and not s:find("reward") then
      setGoal({kind="talk",name=g.giver,giver=g.giver,report=true})
    else done(npc or (g and g.giver)) end
    return true
  end
  local hunt=s:find("kill") or s:find("defeat") or s:find("slay") or s:find("hunt")
  local name=nameAfter(s)
  local known=findKey(s,map.mobs)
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
  if s:find("^you have found ") or s:find("^you have received your reward") or
    s:find("^you have already received") or s:find("^you already completed this quest") then
    P.state.claim={code=job.code,ok=true}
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
  if A.claiming or P.state.treasure then return end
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
