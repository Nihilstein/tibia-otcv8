-- Local movement. Score reachable floor cells by observed activity and recent visits.
local P=Party
local A,C,F=P.AI,P.cfg.ai,P.Follow
local map=P.store.atlas
local floor=math.floor
local function key(p) return floor(p.x/5)..","..floor(p.y/5)..","..p.z end
local function memory(p)
  local k=key(p)
  local r=map.cells[k] or {n=0,reward=0,at=0}
  map.cells[k]=r
  return r
end
local function validPos(p)
  return type(p)=="table" and type(p.x)=="number" and type(p.y)=="number" and type(p.z)=="number"
end
for name,p in pairs(C.npcPositions) do if validPos(p) then map.npcs[P.key(name)]=p end end
for name,p in pairs(C.monsterPositions) do if validPos(p) then map.mobs[P.key(name)]=p end end
local previous,lastXp,lastCell
local function observe(t)
  if not A.active or not A.screen then return end
  local my=P.me():getPosition()
  for name,n in pairs(A.screen.npcs) do
    if not n:isRemoved() and n:getPosition() then map.npcs[name]=P.copyPos(n:getPosition()) end
  end
  for _,c in ipairs(A.screen.monsters) do
    if not c:isRemoved() and c:getPosition() then map.mobs[P.key(c:getName())]=P.copyPos(c:getPosition()) end
  end
  if not P.isLeader then return end
  if previous and (my.z~=previous.z or P.dist(previous,my)>12) then
    A.anchor=P.copyPos(my);A.dest=nil;A.nav=nil
  end
  previous=P.copyPos(my)
  local r=memory(my)
  local visit=lastCell~=key(my)
  if visit then r.n=r.n+1;lastCell=key(my) end
  r.at=os.time()
  local xp=P.me().getExperience and P.me():getExperience() or 0
  local value=math.min(4,#A.screen.monsters)+(lastXp and xp>lastXp and 5 or 0)-(A.healthy and 0 or 6)
  r.reward=r.reward*0.85+value*0.15
  lastXp=xp
  if visit then
    local count,old,which=0,1e15,nil
    for k,v in pairs(map.cells) do count=count+1;if v.at<old then old,which=v.at,k end end
    if count>550 then map.cells[which]=nil end
  end
end
P.every("ai.map",600,observe)
if not P.isLeader then return end
-- Private goal file holds only a home and IDs of transitions the party really observed.
-- The leader learns matching portal item IDs at confirmed crossings. No tile colour assumptions.
---@type table
local J={gates={},seen={},skip={},labels={},ids={},checked={},edges={},probes=0}
A.journey=J
local chart=configDir.."/ai/expedition.json"
local function loadPlan()
  if not g_resources.fileExists(chart) then return end
  local ok,q=pcall(function() return json.decode(g_resources.readFileContents(chart)) end)
  if not ok or type(q)~="table" or not validPos(q.home) or type(q.route)~="table" or #q.route<1 or #q.route>8 then return end
  local edges={}
  for i,id in ipairs(q.route) do
    for _,r in ipairs(F.routes) do
      if r.k==id and validPos(r.enter) and validPos(r.to) and r.kind=="portal" and
        A.distance(r.from,r.enter)==1 and A.distance(r.enter,i==1 and q.home or edges[i-1].to)<=40 then
        edges[i]=r;break
      end
    end
    if not edges[i] then return end
  end
  if type(q.id)~="string" or not q.id:match("^[%w_-]+$") then return end
  local data=map.journey
  if not data or data.id~=q.id then
    data={id=q.id,index=1,depth=0,ids={},gates={},visited={},outcomes={}}
    map.journey=data
  end
  data.history=data.history or {}
  -- Migrate a successful crossing learned before history was recorded separately.
  if data.depth==1 and not data.history[1] and data.origin then
    for _,r in ipairs(F.routes) do
      if r.kind=="portal" and r.enter and P.samePos(r.to,data.origin) and
        P.samePos(data.outcomes[P.posKey(r.enter)],r.to) then
        data.history[1]={enter=P.copyPos(r.enter),to=P.copyPos(r.to),origin=P.copyPos(edges[#edges].to)}
        break
      end
    end
  end
  if data.schema~=2 then data.ids,data.gates,data.schema={},{},2 end
  J.home,J.edges,J.data,J.ids,J.gates=q.home,edges,data,data.ids,data.gates
  -- Local confirmations are bound to this particular expedition and roster.
  local record=q.verified
  if type(record)=="table" and type(record.title)=="string" and validPos(record.pos)
     and validPos(record.origin) and type(record.members)=="table" and not data.off then
    local entry=P.posKey(edges[#edges].enter)
    data.completed=data.completed or {}
    local all=true
    local proofs={}
    for _,m in ipairs(P.members) do
      if record.members[m.key]~=true then all=false else proofs[m.key]="manual" end
    end
    if all and not data.completed[entry] and not data.nextQuest and not data.entry then
      data.proofs,data.title=proofs,record.title
      data.box={pos=P.copyPos(record.pos),origin=P.copyPos(record.origin),item=record.item}
      data.reward,data.finishedAt,data.pause=true,os.time()-10,"Odul 4/4"
    end
  end
  J.npcOrder=type(q.npcs)=="table" and q.npcs or {}
  J.directions={}
  if type(q.directions)=="table" then
    for area,dir in pairs(q.directions) do
      if type(area)=="string" and type(dir)=="string" and dir:match("^[NS]?[EW]?$") then J.directions[area:lower()]=dir end
    end
  end

end
loadPlan()
local function expedition()
  return A.active and A.mode=="auto" and J.data and not J.dormant and not J.data.off
end
local function stage()
  return J.data and J.data.index>#J.edges
end
function A.pathPriority()
  if P.Talent and (P.Talent.priority() or (A.mode=="auto" and P.Talent.remaining())) then return true end
  return expedition() and ((stage() and not A.want) or (J.data.trip and J.data.trip.leaving)) and not J.data.pause
end
local function waiting(reason)
  J.data.pause=reason
  J.intent=nil
  F.stop()
  A.note("kesif",reason)
end
function A.dropRoute()
  if not J.data then return end
  J.data.off=true
  P.state.treasure,J.chest=nil,nil
  J.intent=nil
  P.state.explore=nil
  F.stop()
  A.note("kesif","Rota kapali")
end
P.on("aiReset",function() J.intent,J.peek,A.looking,J.unconfirmed=nil,nil,nil,nil end)
-- Rebuild the current leg from observed crossings after a manual replay or a reload.
-- Never choose another dungeon by distance or clear a reward/stop at the temple.
local function resumeObserved(d,my)
  if d.pause~="Temple donusu" or d.reward or d.off or A.distance(my,J.home)<24 then return false end
  local last
  for _,r in ipairs(F.routes) do if r.k==P.store.ent then last=r;break end end
  if not last or last.kind~="portal" or not validPos(last.enter) or A.distance(last.to,my)>80 then return false end
  local function matches(a,b)
    return a and b and a.enter and b.enter and P.samePos(a.enter,b.enter) and P.samePos(a.to,b.to)
  end
  local count=#J.edges
  local ix,depth=nil,nil
  for i,r in ipairs(J.edges) do if matches(r,last) then ix,depth=i,0 end end
  if not ix then
    for i,r in ipairs(d.history) do if matches(r,last) then ix,depth=count,i end end
  end
  if not ix then
    -- A newly observed successor needs a recorded link to a confirmed expedition checkpoint.
    local origin
    for _,r in ipairs(F.routes) do
      if r.next and r.next[last.k] and A.distance(r.to,last.enter)<=95 then
        if matches(J.edges[count],r) then origin,depth=r.to,1 end
        for i,h in ipairs(d.history) do if matches(h,r) then origin,depth=r.to,i+1 end end
      end
    end
    if not origin or depth>12 or A.distance(last.to,origin)<5 then return false end
    for _,h in ipairs(J.edges) do if P.samePos(h.to,last.to) then return false end end
    for _,h in ipairs(d.history) do if P.samePos(h.to,last.to) then return false end end
    for i=#d.history,depth,-1 do d.history[i]=nil end
    d.history[depth]={origin=P.copyPos(origin),enter=P.copyPos(last.enter),to=P.copyPos(last.to)}
    ix=count
  end
  local visited,outcomes={},{}
  local function record(r)
    visited[P.posKey(r.to)]=true
    outcomes[P.posKey(r.enter)]=P.copyPos(r.to)
  end
  for i=1,ix do record(J.edges[i]) end
  for i=1,depth do record(d.history[i]) end
  d.index,d.depth,d.pause,d.origin=ix+1,depth,nil,P.copyPos(last.to)
  d.visited,d.outcomes=visited,outcomes
  J.intent,J.chest,J.skip,J.arrived=nil,nil,{},now
  A.dest,A.nav,A.anchor,P.state.treasure=nil,nil,P.copyPos(my),nil
  A.note("kesif","Gecisten devam "..(ix+depth))
  return true
end
P.on("aiStart",function()
  J.dormant=false
  if not expedition() then return end
  local d=J.data
  local my=P.me():getPosition()
  if A.distance(my,J.home)<=23 and isInPz() then
    if d.nextQuest and d.trip then d.index,d.origin,d.trip,d.pause=1,nil,nil,nil
    elseif d.index>1 and not d.reward then waiting("Temple donusu") end
  elseif d.nextQuest and d.index==#J.edges then J.arrived=now;return
  elseif resumeObserved(d,my) then return
  elseif A.distance(my,J.edges[#J.edges].to)<=70 and not stage() then
    d.index,d.origin=#J.edges+1,P.copyPos(J.edges[#J.edges].to)
  elseif not stage() and A.distance(my,J.edges[d.index].enter)>40 then J.dormant=true
  elseif stage() and A.distance(my,d.origin)>100 then J.dormant=true end
  J.arrived=now
end)
local function nextAction()
  if not A.active or A.mode~="auto" then return end
  local first,who=nil,nil
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    local g=s and s.goal
    if g and g.kind=="interact" and (not first or g.index<first.index) then first,who=g,m.key end
  end
  return first,who
end
local function pendingTalent()
  return A.mode=="auto" and A.active and not A.inTown and P.Talent and P.Talent.need()
end
local function rememberSwitch(g,p,id)
  if not A.sameArea(g,P.me():getPosition()) then return end
  local k=A.objectKey(g)
  if not J.targets then J.targets={} end
  local old=J.targets[k]
  if old and not P.samePos(old.pos,p) then old.ambiguous=true;return end
  J.targets[k]={pos=P.copyPos(p),item=tonumber(id),at=now}
  A.note("nesne","Eslesme "..g.name.." "..P.posKey(p))
end
local function inspectTile(tile,p,g)
  if not tile then return end
  local caption=tile.getText and tile:getText()
  if type(caption)=="string" and caption~="" and #caption<90 then
    if P.Talent then P.Talent.observe(p,caption) end
    local name=A.objectName(caption)
    if not tile:isPathable() and tile:isWalkable(true) and #name>=3 then
      J.labels[P.posKey(p)]=name
      if not name:find("do you see me") and not name:find("%d") then map.signs[P.posKey(p)]=name end
    end
  end
  if not g or not tile.getTopUseThing or not A.sameArea(g,P.me():getPosition()) then return end
  local it=tile:getTopUseThing()
  if not A.fixedObject(it) then return end
  local id=it:getId()
  if caption and A.objectName(caption)==g.name then rememberSwitch(g,p,id);return end
  local known=map.objects[A.objectKey(g)]
  if known and known.id==id and P.samePos(known.pos,p) then rememberSwitch(g,p,id);return end
  if not J.sample or A.distance(p,P.me():getPosition())<J.sample.d then
    local code=A.objectKey(g).."@"..tostring(id)
    if not J.checked[code] then J.sample={it=it,p=p,d=A.distance(p,P.me():getPosition()),code=code} end
  end
end

local function addGate(p,id)
  local k=P.posKey(p)
  if not J.gates[k] then
    local n=0
    for _ in pairs(J.gates) do n=n+1 end
    if n>=160 then return end
    J.gates[k]={pos=P.copyPos(p),id=id}
  end
  F.markUnsafe(p)
end
local function label(thing,text)
  if not expedition() or type(text)~="string" or #text>90 then return end
  local s=text:lower()
  if s:find("says:",1,true) or s:match("^[%+%-]?%d+$") or s:find("do you see me") then return end
  local topic=A.wikiInfo(s)
  if topic then A.wikiNote(s) end
  if not (topic or s:find("level") or s:find("lvl") or s:find("mission") or s:find("quest") or s:find("teleport") or s:find("portal") or s:find("temple") or s:find("return")
    or s:find("ammo") or s:find("reward") or s:find("chest") or s:find("next stage") or s:find("exit")) then return end
  local ok,p=pcall(function() return thing:getPosition() end)
  if not ok or not validPos(p) or A.distance(P.me():getPosition(),p)>9 then return end
  local k=P.posKey(p)
  J.labels[k]=s:sub(1,90)
  A.note("isaret",k.." "..J.labels[k])
end
if onAnimatedText then onAnimatedText(label) end
if onStaticText then onStaticText(label) end
local function idOf(item)
  if item and item.getId then return tostring(item:getId()) end
end
local function remember(id,p)
  if not J.ids[id] then
    J.ids[id]=true
    A.note("portal","Tanimlandi #"..id)
  end
  addGate(p,id)
end
P.on("text",function(_,text)
  local b=J.peek
  if not b or not A.active or A.mode~="auto" or now-b.at>1800 or type(text)~="string" or not text:find("^You see ") then return end
  J.peek,A.looking=nil,nil
  local s=text:lower()
  if not b.chest and not b.object then J.objects[P.posKey(b.p)]={id=b.id,kind="look",desc=s:sub(1,75)} end
  if b.object then
    local name=A.objectName(s)
    local g=nextAction()
    if g and g.name==name and b.object==A.objectKey(g) then
      rememberSwitch(g,b.p,b.id)
    end
    return
  end
  if b.chest then
    local k=P.posKey(b.p)
    local hint=J.labels[k] or ""
    local isChest=s:find("chest") or s:find("reward box")
    local blue=s:find("blue") and (s:find("big") or s:find("large") or s:find("giant"))
    local confirmed=b.id=="4073" and (s:find("^you see treasure chest") or s:find("^you see a treasure chest"))
    local specific=confirmed or blue or s:find("quest") or s:find("reward") or hint:find("quest reward") or hint:find("final chest")
    J.objects[k]={id=b.id,kind="chest",desc=s:sub(1,75)}
    if isChest and not (s:find("cost") or s:find("price") or s:find("donat") or s:find("shop")) then
      A.note("sandik",k.." "..s:sub(1,40))
      if specific and not J.chest and expedition() and stage() and not J.data.reward and not J.data.pause then
        J.chest={pos=b.p,item=tonumber(b.id),i=1}
        J.data.box={pos=P.copyPos(b.p),origin=P.copyPos(J.data.origin),item=tonumber(b.id),at=os.time()}
        J.boxNav,J.sent,J.intent=nil,nil,nil
        F.stop()
      end
    end
    return
  end
  if s:find("teleport") or s:find("portal") or s:find("magic forcefield") or s:find("magic force field") then
    remember(b.id,b.p)
  end
  if b.known then A.note("gecit",b.id.." "..s:sub(1,45)) end
end)
local function portalOn(tile,id)
  if not tile then return end
  for _,it in ipairs(tile:getItems() or {}) do
    if idOf(it)==id and not (it.isPickupable and it:isPickupable()) then return it end
  end
end
local function probe(t,p,item,known,chest,object)
  local id=idOf(item)
  if not id then return end
  local test=object and (A.objectKey(object).."@"..id) or (chest and P.posKey(p) or id)
  if J.ids[id] or J.checked[test] or A.looking or not g_game.look or A.manual or A.busy or A.focus or
      (P.Identify and P.Identify.pending) or t<(J.lookAt or 0) or (not object and not chest and not known and J.probes>=36) then return end
  J.lookAt=t+1750
  J.checked[test]=true
  if not known and not chest and not object then J.probes=J.probes+1 end
  J.peek={id=id,p=P.copyPos(p),at=t,known=known,chest=chest,object=object and A.objectKey(object),test=test}
  A.looking=true
  pcall(g_game.look,item)
end
-- Walkable tiles observed by this client. Search from the current tile to the nearest
-- unexplored boundary. Dead ends remain in the graph so we can retrace a branch.
local function clearFloor()
  J.floor,J.cover,J.rejected,J.frontier,J.sent={},0,{},nil,nil
  J.targets,J.mapping,J.empty,J.sample={},nil,nil,nil
  J.steps,J.cold,J.objects,J.lastCell,J.mapAt,J.available,J.loops={},{},{},nil,0,0,0
  J.probes,J.checked,J.saveAt,J.peek,A.looking=0,{},0,nil,nil
end
clearFloor()
-- An expedition is archived only after every member has a receipt. Keep the
-- initial observed route as the common way to the quest hall, not a daily loop.
local function archive(d)
  local entry=d.entry or P.posKey(J.edges[#J.edges].enter)
  d.completed=d.completed or {}
  if not d.completed[entry] then
    d.completed[entry]={at=os.time(),box=d.box,proofs=d.proofs,history=d.history,title=d.title}
    A.note("gorev","Odul kaydedildi 4/4")
  end
  d.finishedAt=d.finishedAt or os.time()
end
local function hall()
  return J.data and not J.data.trip and J.data.nextQuest and J.data.index==#J.edges
end
local function chooseNext(d,my)
  if not d.reward or d.off or C.chainQuests==false or not isInPz() or A.distance(my,J.home)>18 then return false end
  archive(d)
  d.index,d.depth,d.pause,d.reward,d.nextQuest=1,0,nil,nil,true
  d.box,d.proofs,d.origin,d.entry,d.finishedAt,d.title=nil,nil,nil,nil,nil,nil
  d.visited,d.outcomes,d.history={},{},{}
  J.skip,J.chest,J.intent,J.chosen={},nil,nil,nil
  J.ready,J.arrived,J.missed,J.boxNav=nil,now,nil,nil
  A.dest,A.nav,A.anchor,P.state.treasure=nil,nil,P.copyPos(my),nil
  clearFloor()
  A.note("kesif","Yeni gorev aranacak")
  return true
end
local function gateAllowed(s)
  if not s or s=="" then return true end
  for _,v in ipairs({"buy","sell","cost","price","gold","pay ","coin","donat","premium","trade","shop",
    "reset","vip","pvp","arena","raid","boss","forfeit","sacrifice","requires key","not available","locked"}) do
    if s:find(v,1,true) then return false end
  end
  if not A.gateLevel(s) then A.wikiNote(s);return false end
  return true
end
local function findGate(my,exit)
  local d=J.data
  local best,rank,choice=nil,1e6,nil
  for k,g in pairs(J.gates) do
    local p=g.pos
    local dist=A.distance(my,p)
    if dist<=35 and not J.skip[k] then
      local title=J.labels[k] or map.signs[k] or ""
      local returns=(title:find("temple",1,true) or title:find("return to town",1,true))~=nil
      local other=false
      for _,r in ipairs(F.routes) do
        if r.enter and P.samePos(r.enter,p) then
          if A.distance(r.to,J.home)<=12 then returns=true else other=true end
        end
      end
      local named=title:find("quest",1,true) or title:find("mission",1,true)
      local valid=exit and returns and not other or (not exit and not returns and named and
        not title:find("exit") and not title:find("return") and not title:find("back") and not title:find("completed") and
        not (d.completed and d.completed[k]) and not d.outcomes[k])
      if valid and dist<rank and gateAllowed(title) and (dist<=1 or F.path(my,p,75,{precision=1,ignoreCreatures=true})) then
        best,rank,choice=p,dist,title
      end
    end
  end
  return best,choice
end
function A.replay()
  if not J.data or not A.active or A.mode~="auto" or not A.groupOK or not isInPz() or A.distance(P.me():getPosition(),J.home)>18 then
    warn("Temple'da F6 ile dort karakteri topla.");return
  end
  local d=J.data
  d.index,d.depth,d.pause,d.off,d.origin,d.reward=1,0,nil,nil,nil,nil
  if d.entry then d.history={} end
  d.nextQuest,d.title,d.entry,d.finishedAt,d.box,d.proofs=nil,nil,nil,nil,nil,nil
  J.chosen,J.boxNav,J.missed=nil,nil,nil
  d.visited,d.outcomes={},{}
  J.intent,J.chest,J.dormant,J.skip,J.arrived=nil,nil,false,{},now
  P.state.treasure=nil
  clearFloor()
end
local function recordTile(p,tile)
  local k=P.posKey(p)
  if not J.floor[k] then
    if J.cover>=6500 then return end
    J.cover=J.cover+1
    J.floor[k]={pos=p}
  end
  local q=J.floor[k]
  if J.center and P.dist(p,J.center)<=2 then q.nearAt=now end
  q.open=tile and tile:isWalkable(true) and not F.isUnsafe(p) and not J.gates[k] or false
end
-- Scan reachable tiles using the client's live minimap, including the area
-- outside the current viewport. 255 also covers colourless terrain, so it
-- is never evidence of a walkable tile on its own.
-- Per-area directional hints only break ties between reachable paths.
-- Unseen coordinates and unconfirmed interactions remain ineligible.
function J.hintScore(p)
  local trip=J.data and J.data.trip
  local name=trip and trip.name or J.data and J.data.title
  if not name or not J.directions or not P.Talent or not P.Talent.remaining() then return 0 end
  local dir=J.directions[name:lower()]
  local origin=trip and trip.origin or J.mapping
  if not origin or origin.z~=p.z or not dir then return 0 end
  local dx,dy=p.x-origin.x,p.y-origin.y
  local x=dir:find("W",1,true) and -dx or dir:find("E",1,true) and dx or 0
  local y=dir:find("N",1,true) and -dy or dir:find("S",1,true) and dy or 0
  return math.max(-6,math.min(6,(x+y)*0.24))
end
local function miniTarget(t,my)
  if t<(J.mapAt or 0) then return end
  J.mapAt=t+1300
  local paths=findAllPaths(my,math.min(95,C.questRadius),F.options({
    allowOnlyVisibleTiles=false,allowUnseen=false,ignoreCreatures=true
  })) or {}
  local best,rank,seen=nil,-1e8,0
  for k,node in pairs(paths) do
    if node[3] and node[3]>=0 and not J.floor[k] and not J.gates[k] then
      local x,y,z=k:match("^(%d+),(%d+),(%d+)$")
      if x and tonumber(z)==my.z then
        local p={x=tonumber(x),y=tonumber(y),z=my.z}
        local dist=P.dist(my,p)
        local col=g_map.getMinimapColor(p)
        local cell=key(p)
        if dist>5 and col and col~=255 and (J.cold[cell] or 0)<=t and (J.rejected[k] or 0)<=t and
            not F.isUnsafe(p) and A.distance(p,J.mapping or my)<=C.questRadius then
          seen=seen+1
          local edge=0
          for i=0,3 do
            local adj=P.offset(p,i)
            if not J.floor[P.posKey(adj)] and g_map.getMinimapColor(adj)==255 then edge=edge+1 end
          end
          local stat=map.cells[cell]
          local score=J.hintScore(p)+edge*4+math.min(60,A.distance(p,J.mapping or my))*0.38-dist*0.28
            -math.min(12,stat and stat.n or 0)*2
          if score>rank or (score==rank and best and k<P.posKey(best)) then best,rank=p,score end
        end
      end
    end
  end
  J.available=seen
  if not best then return end
  local path=F.path(my,best,C.questRadius,{allowUnseen=false,ignoreCreatures=true})
  if not path or #path<2 then J.cold[key(best)]=t+30000;return end
  local cur=my
  for i=1,math.min(#path,6) do
    local p=P.offset(cur,path[i])
    if F.isUnsafe(p) or J.gates[P.posKey(p)] then J.cold[key(best)]=t+30000;return end
    cur=p
  end
  J.frontier=P.posKey(best)
  return cur
end
local function visit(t,my)
  local cell=key(my)
  if J.lastCell==cell then return end
  J.lastCell=cell
  local step=J.steps[cell] or {n=0,cover=0}
  if J.cover>step.cover+18 then step.n=0 end
  step.n=step.n+1
  step.cover=J.cover
  J.steps[cell]=step
  if step.n>=3 then
    J.cold[cell]=t+75000
    J.loops=(J.loops or 0)+1
  end
end
local function frontier(t,my)
  local origin=J.mapping or my
  local start=P.posKey(my)
  ---@type table[]
  local queue={{pos=my,d=0}}
  local reached={[start]=true}
  ---@type table|nil
  local best=nil
  local value=-1e6
  local head=1
  local sweeping=J.data and J.data.trip and P.Talent and P.Talent.remaining()
  local edgeNode,edgeScore=nil,-1e6
  while head<=#queue and head<=6500 do
    local n=queue[head]
    head=head+1
    local border,wall=0,0
    for i=0,7 do
      local p=P.offset(n.pos,i)
      local k=P.posKey(p)
      local q=J.floor[k]
      if not q then
        if i<4 then border=border+1 end
      elseif q.open and not reached[k] and (J.rejected[k] or 0)<=t and n.d<125 then
        reached[k]=true
        queue[#queue+1]={pos=q.pos,d=n.d+1,parent=n}
      end
      if q and not q.open and i<4 then wall=wall+1 end
    end
    -- First search unknown paths. On a mapped floor approach unswept edges
    -- instead of endlessly farming the high-density centre.
    if sweeping and wall>0 and n.d>=3 and (J.cold[key(n.pos)] or 0)<=t and (not J.floor[P.posKey(n.pos)] or
        t-(J.floor[P.posKey(n.pos)].nearAt or -1e9)>180000) then
      local score=J.hintScore(n.pos)+math.min(wall,2)*2-n.d*0.65
      if score>edgeScore then edgeScore,edgeNode=score,n end
    end
    if border>0 and n.d>=2 and P.dist(n.pos,origin)<=C.questRadius and (J.cold[key(n.pos)] or 0)<=t then
      local c=map.cells[key(n.pos)]
      local score=J.hintScore(n.pos)+border*1.5-n.d-(c and math.min(12,c.n) or 0)+math.min(70,P.dist(n.pos,origin))*0.15
      if score>value then best,value=n,score end
    end
  end
  best=best or edgeNode
  if best then
    J.frontier=P.posKey(best.pos)
    while best.d>6 do best=best.parent end
    return P.copyPos(best.pos)
  end
  J.frontier=nil
end
local function explore(t,my)
  if not J.mapping or not A.active or A.mode~="auto" or not (pendingTalent() or nextAction() or ((stage() or hall() or (J.data and J.data.trip)) and expedition())) then return false end
  visit(t,my)
  local dest=J.sent
  if dest and (A.distance(my,dest.pos)<=1 or dest.pos.z~=my.z or A.distance(my,dest.pos)>8 or t-dest.at>4600) then
    if t-dest.at>4600 and A.distance(my,dest.pos)>1 then
      J.rejected[P.posKey(dest.pos)]=t+65000
      J.cold[key(dest.pos)]=t+50000
    end
    dest=nil
    J.sent=nil
  end
  if not dest and t>=(J.searchAt or 0) then
    J.searchAt=t+(A.cruise() and 240 or 550)
    local p=miniTarget(t,my)
    local mini=p~=nil
    if not p then p=frontier(t,my) end
    if p then dest={pos=p,at=t,mini=mini};J.sent,J.empty=dest,nil
    else J.empty=t;J.searchAt=t+1200;return false end
  end
  if not dest then return not J.empty end
  A.dest=nil
  A.travel=(dest.mini and "Mini harita " or "Harita ")..dest.pos.x..","..dest.pos.y
  F.goTo(t,dest.pos,{precision=0,steps=A.travelSteps(3),longWalk=false})
  return true
end

-- Persist a compact local survey for the leader. No web calls or chat content.
local function exportSurvey(t,my)
  if t<(J.saveAt or 0) or not J.mapping or J.cover==0 then return end
  J.saveAt=t+6000
  local rows={}
  for k,q in pairs(J.floor) do
    if q.pos.z==my.z and q.open then
      local y=tostring(q.pos.y)
      rows[y]=rows[y] or {}
      rows[y][#rows[y]+1]=q.pos.x
    end
  end
  local data={at=os.time(),pos=my,open=rows,origin=J.mapping,goal=J.frontier,
    gates=J.gates,hints=J.objects,labels=J.labels}
  pcall(function() g_resources.writeFileContents(configDir.."/ai/survey.json",json.encode(data)) end)
end
local function survey(t)
  if J.peek and t-J.peek.at>1900 then J.checked[J.peek.test]=nil;J.peek,A.looking=nil,nil end
  if not A.active or A.mode~="auto" or not A.readyFight or A.updating then return end
  local active=expedition() and (not J.data.pause or (J.data.reward and C.chainQuests~=false))
  local obj=nextAction()
  local scout=pendingTalent() or obj or (active and (stage() or hall() or (J.data and J.data.trip)))
  if not scout and not active and (A.inTown or t<(J.lastCaption or 0)+1500) then return end
  J.lastCaption=t
  local my=P.me():getPosition()
  if scout then J.center=P.copyPos(my) end
  if scout and not J.mapping then J.mapping=P.copyPos(my) end
  J.sample=nil
  local candidates={}
  local known={}
  local landmarks={}
  for _,r in ipairs(F.routes) do
    if r.enter and r.kind=="portal" and A.distance(my,r.enter)<=8 and A.distance(r.to,r.enter)>10 then
      known[P.posKey(r.enter)]=true
    end
  end
  for y=-5,5 do
    for x=-7,7 do
      local p={x=my.x+x,y=my.y+y,z=my.z}
      local tile=g_map.getTile(p)
      inspectTile(tile,p,obj)
      if tile and scout and #landmarks<10 then
        local color=g_map.getMinimapColor(p)
        if color and color>=210 and color<=213 then
          local ids={}
          for _,it in ipairs(tile:getItems() or {}) do ids[#ids+1]=idOf(it) end
          landmarks[#landmarks+1]=P.posKey(p).."="..table.concat(ids,"/")
        end
      end
      if (active or obj) and tile and tile:isWalkable(true) then
        local k=P.posKey(p)
        local orb=portalOn(tile,"1949")
        if orb then remember("1949",p) end
        local it=orb or (tile.getTopLookThing and tile:getTopLookThing())
        if not it then
          local items=tile:getItems() or {}
          if #items==1 then it=items[1] end
        end
        local id=idOf(it)
        local animated=it and it.getAnimationPhases and it:getAnimationPhases()>1 and not (it.isPickupable and it:isPickupable())
        if id and (known[k] or not tile:isPathable() or J.ids[id] or animated) and
            (not it.isItem or it:isItem()) and (not it.isGround or not it:isGround()) then
          if known[k] then
            addGate(p,id)
            if not tile.getTopLookThing then remember(id,p) else probe(t,p,it,true) end
          elseif J.ids[id] and (not it.isPickupable or not it:isPickupable()) then addGate(p,id)
          elseif (active and (stage() or hall() or (J.data and J.data.trip))) or obj then candidates[#candidates+1]={p=p,item=it} end
        end
      end
      if scout then
        recordTile(p,tile)
        if active and stage() and not J.data.reward and tile and tile.getTopUseThing and not J.chest and not tile:isWalkable(true) then
          local it=tile:getTopUseThing()
          if A.fixedChest(it) then
            if it:getId()==4073 and J.data.origin and not J.data.pause then
              J.data.box={pos=P.copyPos(p),origin=P.copyPos(J.data.origin),item=4073,at=os.time()}
            end
            probe(t,p,it,false,true)
          end
        end
      end
    end
  end
  if hall() and isInPz() and A.screen then
    for _,c in ipairs(A.screen.monsters) do
      if A.mobs(c) and c:getPosition() then
        local m=c:getPosition()
        local name=P.key(c:getName()):gsub("^%s+",""):gsub("%s+$","")
        local choice
        for dy=-1,1,2 do
          local p={x=m.x,y=m.y+dy,z=m.z}
          local k=P.posKey(p)
          if J.gates[k] and J.gates[k].id=="1949" then
            if choice then choice=nil;break end
            choice=J.gates[k]
          end
        end
        if choice then
          choice.hunt=name
          local title=c.getTitle and c:getTitle()
          if type(title)=="string" then
            local level=tonumber(title:lower():match("l%.%s*(%d+)"))
            if level then
              map.huntLevels=map.huntLevels or {}
              map.huntLevels[name]=level
              choice.level=level
            end
          end
        end
      end
    end
  end
  J.marks=table.concat(landmarks," ")
  if scout then exportSurvey(t,my) end
  if obj and J.sample then probe(t,J.sample.p,J.sample.it,false,false,obj) end
  for _,c in ipairs(candidates) do probe(t,c.p,c.item,false) end
end
P.every("ai.survey",300,survey)
P.on("selfMove",function(new,old)
  if not new or not old or A.distance(new,old)<5 then return end
  if not expedition() then clearFloor();return end
  local d=J.data
  if d.reward then
    J.intent,J.ready=nil,nil
    clearFloor()
    return
  end
  if resumeObserved(d,new) then clearFloor();return end
  if d.pause or (new.z==old.z and P.dist(new,old)<5) then return end
  local x=P.state.tr and P.state.tr[1]
  if not x or not x.enter or not P.samePos(x.to,new) or not x.at or now-x.at>800 then return end
  local k=P.posKey(x.enter)
  if d.trip or (hall() and J.assignment and (J.assignment.key==k or P.samePos(J.assignment.pos,old))) then
    local trip=d.trip
    if A.distance(new,J.home)<=12 then
      d.trip,d.index,d.origin,d.pause=nil,1,nil,nil
      A.spawnArea=nil
      P.state.boardRequest=nil
    elseif trip and #J.edges>1 and A.distance(new,J.edges[1].to)<=15 then
      d.trip,d.index,d.origin,d.pause=nil,#J.edges,P.copyPos(new),nil
      A.spawnArea=nil
      P.state.boardRequest=nil
    else
      if not trip then
        trip={name=J.assignment.name,mission=J.assignment.mission,entry=k}
      else trip.second=true end
      trip.origin=P.copyPos(new)
      d.trip=trip
      map.mobs[trip.name]=P.copyPos(new)
      if trip.mission then A.spawnArea=trip.name end
    end
    J.intent,J.assignment,J.ready,J.arrived=nil,nil,nil,now
    clearFloor()
    A.anchor,A.nav,A.dest=P.copyPos(new),nil,nil
    A.note("av",k.." -> "..P.posKey(new))
    return
  end
  d.outcomes[k]=P.copyPos(new)
  J.intent,A.dest,A.nav=nil,nil,nil
  J.arrived=now
  local r=J.edges[d.index]
  if A.distance(new,J.home)<12 then waiting("Temple donusu");return end
  if hall() then
    if not J.chosen or J.chosen.key~=k then waiting("Farkli cikis");return end
    d.entry,d.title,d.nextQuest=k,J.chosen.title,nil
    J.chosen=nil
    d.index=#J.edges+1
    A.note("gorev",d.title)
  elseif r then
    if A.distance(r.to,new)>4 then waiting("Farkli cikis");return end
    d.index=d.index+1
  else
    if d.visited[P.posKey(new)] then waiting("Tekrar gecis");return end
    d.depth=d.depth+1
    if d.depth>12 then waiting("Rota siniri");return end
    d.history[d.depth]={enter=P.copyPos(x.enter),to=P.copyPos(new),origin=d.origin}
  end
  J.chest,P.state.treasure=nil,nil
  clearFloor()
  d.origin=P.copyPos(new)
  d.visited[P.posKey(new)]=true
  A.anchor=P.copyPos(new)
  A.note("gecis",k.." -> "..P.posKey(new))
end)
local function candidate(my)
  local d=J.data
  local prior=d.history[d.depth+1]
  if prior and gateAllowed(J.labels[P.posKey(prior.enter)]) and A.distance(prior.origin,d.origin)<=4 and A.distance(my,prior.enter)<=C.questRadius and not J.skip[P.posKey(prior.enter)] and F.path(my,prior.enter,C.questRadius,{precision=1,ignoreCreatures=true}) then return prior.enter end
  local best,rank,ambiguous=nil,-1,false
  for k,g in pairs(J.gates) do
    local p=g.pos
    local dist=A.distance(my,p)
    local title=J.labels[k] or ""
    local back=(title:find("temple") or title:find("exit") or title:find("return") or title:find("back") or title:find("arena"))~=nil
    for _,r in ipairs(F.routes) do
      if r.enter and P.samePos(r.enter,p) and (A.distance(r.to,J.home)<24 or d.visited[P.posKey(r.to)]) then back=true end
    end
    local forward=title:find("next stage") or title:find("ammo") or title:find("reward")
    if not back and gateAllowed(title) and not d.outcomes[k] and not J.skip[k] and A.distance(p,d.origin)>4 and dist<=C.questRadius and
       (dist<=1 or F.path(my,p,C.questRadius,{precision=1,ignoreCreatures=true})) then
      local score=(forward and 400 or 200)-dist
      if score>rank then best,rank,ambiguous=p,score,false elseif score==rank then ambiguous=true end
    end
  end
  if not ambiguous then return best end
  return nil,true
end
local function claim(t,my)
  local box=J.chest
  if not box then return false end
  local d=J.data
  ---@type table|nil
  local job=P.state.treasure
  if job then
    local s=A.data(job.who)
    local answer=s and s.claim
    if answer and answer.code==job.code then
      P.state.treasure=nil
      if not answer.ok then waiting("Odul teyidi yok");return true end
      d.proofs=d.proofs or {}
      d.proofs[job.who]=answer.receipt or "confirmed"
      if answer.title then d.title=answer.title end
      A.note("odul",job.who.." "..(answer.receipt or "confirmed"))
      box.i=box.i+1
      if box.i>#P.members then
        d.reward=true
        archive(d)
        J.intent,J.ready,J.sent=nil,nil,nil
        waiting("Odul 4/4")
      end
    elseif t-job.at>25000 then
      P.state.treasure=nil
      waiting("Sandik beklemede")
    end
    A.travel="Sandik "..math.min(box.i,4).."/4"
    return true
  end
  while box.i<=#P.members and d.proofs and d.proofs[P.members[box.i].key] do box.i=box.i+1 end
  if box.i>#P.members then d.reward=true;archive(d);waiting("Odul 4/4");return true end
  if A.distance(my,box.pos)>1 then
    local distance=A.distance(my,box.pos)
    if distance<(box.best or 1e6) then box.best,box.at=distance,t end
    box.at=box.at or t
    if t-box.at>14000 then waiting("Sandik yolu kapali");return true end
    A.travel="Odul sandigi"
    F.goTo(t,box.pos,{precision=1,steps=2,longWalk=false})
  else
    box.at=nil
    P.state.treasure={run=A.run,code=A.run.."-"..t,who=P.members[box.i].key,pos=box.pos,item=box.item,at=t}
  end
  return true
end
-- A remembered position is a search destination only. Never use an object without a
-- live inspection of the non-portable container in the current stage.
local function seekBox(t,my)
  local d=J.data
  local h=d.box
  if not h or d.reward or not validPos(h.pos) or not validPos(h.origin) or not d.origin or
    not P.samePos(h.origin,d.origin) or J.missed==P.posKey(h.pos) then return false end
  local dist=A.distance(my,h.pos)
  if dist>C.questRadius then return false end
  local nav=J.boxNav or {best=1e6,at=t}
  J.boxNav=nav
  if dist<nav.best then nav.best,nav.at=dist,t end
  if t-nav.at>18000 or (dist<=2 and t-nav.at>5500) then
    J.missed=P.posKey(h.pos)
    J.boxNav=nil
    A.note("sandik","Yeniden aranacak")
    return false
  end
  A.travel="Sandik ara "..dist
  local tile=g_map.getTile(h.pos)
  local item=tile and tile.getTopUseThing and tile:getTopUseThing()
  if A.fixedChest(item) and dist<=7 and not J.chest then probe(t,h.pos,item,false,true) end
  if dist>1 and not J.chest then
    F.goTo(t,h.pos,{precision=1,steps=A.travelSteps(3),maxPath=C.questRadius,longWalk=false})
  end
  return true
end
local function advance(t,my)
  if not expedition() then return false end
  local d=J.data
  local returnTrip=d.reward and d.pause=="Odul 4/4"
  if returnTrip then
    archive(d)
    if C.chainQuests==false or os.time()-d.finishedAt<7 then A.travel=d.pause;return true end
    if chooseNext(d,my) then return true end
  elseif d.pause then A.travel=d.pause=="Temple donusu" and "Temple: rota bekliyor" or d.pause;return true end
  if not returnTrip and J.chest and claim(t,my) then return true end
  if not returnTrip and stage() and d.box and seekBox(t,my) then return true end
  if t-(J.arrived or 0)<1400 then A.travel="Takimi bekle";return true end
  local r=J.edges[d.index]
  local p=r and r.enter
  if J.assignment and (hall() or d.trip) then
    p,r=J.assignment.pos,nil
  elseif returnTrip or hall() then
    r=nil
    local title
    p,title=findGate(my,returnTrip)
    if not p then
      J.intent,J.chosen=nil,nil
      if explore(t,my) then A.travel=returnTrip and "Cikis ara" or "Gorev ara"
      else A.travel=returnTrip and "Odul 4/4 - cikis yok" or "Gorev izi yok" end
      return true
    end
    if not returnTrip then J.chosen={key=P.posKey(p),title=title} end
  elseif not r then
    local ambiguous
    if J.intent then p=J.intent.pos else p,ambiguous=candidate(my) end
    if ambiguous then if not explore(t,my) then A.travel="Gecit belirsiz" end;return true end
    if not p then return false end
  end
  local dist=A.distance(my,p)
  if dist>C.questRadius then waiting("Gecit uzakta");return true end
  local k=P.posKey(p)
  if not gateAllowed(J.labels[k]) then
    J.intent=nil
    A.travel="Giris kosulu"
    return true
  end
  local nav=J.intent
  if not nav or nav.id~=k then
    nav={id=k,pos=P.copyPos(p),best=999,at=t}
    J.ready=nil
    J.intent=nav
  end
  if dist<nav.best then nav.best,nav.at=dist,t end
  if t-nav.at>13000 then
    if r then waiting("Gecit kapali") else J.skip[k]=true;J.intent=nil;A.note("engel",k) end
    return true
  end
  A.travel=(returnTrip and "Temple" or hall() and "Gorev" or r and "Rota "..d.index.."/"..#J.edges or "Yeni portal").." "..p.x..","..p.y
  if dist>1 then
    F.goTo(t,p,{precision=1,steps=A.travelSteps(3),maxPath=C.questRadius,longWalk=false})
    J.ready=nil
  elseif dist==1 then
    J.ready=J.ready or t
    if not A.near or A.maxGap>4 or t-J.ready<750 then return true end
    if t-(J.lastWalk or 0)>1200 and not P.me():isWalking() and not P.me():isAutoWalking() then
      local tile=g_map.getTile(p)
      local gate=J.gates[k]
      local verified=gate and portalOn(tile,gate.id)
      if tile and tile:isWalkable(true) and ((not gate and not tile:isPathable()) or verified) then
        J.lastWalk=t
        walk(P.dirTo(my,p))
      end
    end
  end
  return true
end
P.on("beforeWrite",function(s)
  if not expedition() then s.explore=nil;return end
  local d=J.data
  local n,ids,localGates=0,{},{}
  for id in pairs(J.ids) do ids[#ids+1]=id end
  for k,g in pairs(J.gates) do
    n=n+1
    if A.distance(P.me():getPosition(),g.pos)<=15 and #localGates<12 then localGates[#localGates+1]=k end
  end
  s.explore={title=d.title,searching=hall(),step=d.index,total=#J.edges,depth=d.depth,where=d.origin,found=n,ids=table.concat(ids,","),
    reward=d.reward,claims=J.chest and J.chest.i-1 or (d.reward and 4 or 0),box=J.chest and J.chest.pos,
    trip=d.trip,task=J.assignment and J.assignment.name,mini=J.available,loops=J.loops,probes=J.probes,marks=J.marks,cover=J.cover,frontier=J.frontier,nearby=table.concat(localGates," "),pause=d.pause,gate=J.intent and J.intent.id}
end)

local avoid,drift={},nil
local function patrol(t,my)
  for k,v in pairs(avoid) do if v<t then avoid[k]=nil end end
  if isInPz() and not (expedition() and stage()) then
    -- At a hunting portal the destination may be protected. Walk out towards visible prey.
    local nearest,best=nil,999
    for _,c in ipairs(A.screen.monsters) do
      if A.mobs(c) then
        local p=c:getPosition()
        local d=A.distance(my,p)
        if d<best and d<=8 then best,nearest=d,p end
      end
    end
    if nearest then
      A.travel="PZ cikisi"
      if best>1 then F.goTo(t,nearest,{precision=1,steps=2,longWalk=false});return end
      local exit
      for d=0,7 do
        local p=P.offset(my,d)
        local tile=g_map.getTile(p)
        if tile and tile:isWalkable(false) and not F.isUnsafe(p) and P.dist(p,nearest)<=1 then exit=p;break end
      end
      if exit then F.goTo(t,exit,{steps=1,longWalk=false}) end
    else A.travel="PZ / guvenli bolge" end
    return
  end
  if not A.anchor or A.anchor.z~=my.z then A.anchor=P.copyPos(my) end
  if A.dest then
    local d=P.dist(my,A.dest)
    if d<=1 or A.dest.z~=my.z then A.dest=nil
    elseif d<A.best then A.best,A.progress=d,t
    elseif t-A.progress>5500 then
      avoid[key(A.dest)]=t+60000
      A.note("engel",P.posKey(A.dest))
      A.dest=nil
    end
  end
  if not A.dest then
    local paths=findAllPaths(my,10,F.options({allowOnlyVisibleTiles=true}))
    local score,best=-1e9,nil
    for k,node in pairs(paths or {}) do
      local x,y,z=k:match("^(%d+),(%d+),(%d+)$")
      if x and node[3]>=0 then
        local p={x=tonumber(x),y=tonumber(y),z=tonumber(z)}
        local d=P.dist(my,p)
        local id=key(p)
        if d>=2 and p.z==my.z and d<=7 and P.dist(A.anchor,p)<=C.farmRadius and (avoid[id] or 0)<=t then
          local tile=g_map.getTile(p)
          if tile and tile:isWalkable(false) and not F.isUnsafe(p) then
            local cell=map.cells[id] or {at=0,n=0,reward=0}
            local age=math.min(100,math.max(0,os.time()-cell.at))
            local heading=drift and ((p.x-my.x)*drift.x+(p.y-my.y)*drift.y)/d or 0
            local value=d+cell.reward*3+6/math.sqrt(1+cell.n)+age*0.13+heading*2
            if expedition() and stage() then
              local origin=J.data.origin
              value=d+age*0.23+heading*2+18/math.sqrt(1+cell.n)+0.45*(P.dist(origin,p)-P.dist(origin,my))
            end
            if value>score then score,best=value,p end
          end
        end
      end
    end
    if not best then
      A.travel="Gecis bulunamadi"
      if P.dist(A.anchor,my)>C.farmRadius then F.goTo(t,A.anchor,{precision=2,longWalk=false}) end
      return
    end
    A.dest,A.best,A.progress=best,P.dist(my,best),t
    drift={x=(best.x-my.x)/A.best,y=(best.y-my.y)/A.best}
  end
  A.travel="Kesif "..A.dest.x..","..A.dest.y
  F.goTo(t,A.dest,{precision=1,steps=A.travelSteps(P.cfg.follow.maxWalkSteps or 5),longWalk=false})
end
local function moveTo(t,my,p,precision,label)
  if not validPos(p) or (avoid[P.posKey(p)] or 0)>t then return false end
  local distance=A.distance(my,p)
  if distance<=precision then return false end
  local id=P.posKey(p)
  local nav=A.nav
  if not nav or nav.id~=id then nav={id=id,d=1e9,at=t};A.nav=nav end
  if distance<nav.d then nav.d,nav.at=distance,t end
  if t-nav.at>14000 then
    avoid[id]=t+100000
    A.note("yol yok",label.." "..id)
    A.nav=nil
    return false
  end
  if distance<=C.questRadius then
    F.goTo(t,p,{precision=precision,maxPath=C.questRadius,longWalk=false})
  else
    if not nav.route then nav.route=F.planRoute(t,my,p,nil) end
    local r=nav.route
    if not r or r.from.z~=my.z or not (r.enter or r.use or r.useWith) then
      avoid[id]=t+30000;A.note("gecis yok",label);return false
    end
    if not nav.from or P.dist(my,r.from)<nav.from then nav.from,nav.at=P.dist(my,r.from),t end
    F.runTransition(t,my,r)
  end
  A.travel=label
  return true
end
local function interaction(t,my,g,who)
  local job=P.state.useJob
  if job then
    local member=A.data(job.who)
    local result=member and member.usedObject
    if result and result.code==job.code and result.ok then
      map.objects[job.key]={pos=job.pos,id=job.item,at=os.time(),verified=true}
      P.state.useJob=nil
    elseif (result and result.code==job.code) or t-job.at>17500 then
      J.unconfirmed=job.key
      P.state.useJob=nil
      A.note("nesne","Teyit yok "..job.key)
    end
    A.travel="Nesne "..job.who
    return true
  end
  if not g then return false end
  local k=A.objectKey(g)
  if J.unconfirmed==k then A.travel="Nesne teyidi yok";return true end
  if not A.sameArea(g,my) then
    local place=map.areas[g.area]
    if place and moveTo(t,my,place,2,"Bolge "..g.area) then return true end
    for key,sign in pairs(map.signs) do
      if sign==g.area then
        local gate=J.gates[key]
        if gate and A.distance(my,gate.pos)<=18 then
          local p=gate.pos
          if A.distance(my,p)>1 then F.goTo(t,p,{precision=1,steps=2,longWalk=false})
          elseif t-(J.lastWalk or 0)>1600 and A.maxGap<=4 and not P.samePos(my,p) then
            J.lastWalk=t
            walk(P.dirTo(my,p))
          end
          A.travel="Bolge "..g.area
          return true
        end
      end
    end
    A.travel="Bolge ara "..g.area
    return false
  end
  local obj=J.targets and J.targets[k]
  if obj and obj.ambiguous then A.travel="Iki aday "..g.name;return true end
  if not obj then
    local last=map.objects[k]
    if last and moveTo(t,my,last.pos,2,"Nesne "..g.name) then return true end
    return false
  end
  if A.distance(my,obj.pos)>1 then return moveTo(t,my,obj.pos,1,"Nesne "..g.name) end
  if t-obj.at>2500 then J.targets[k]=nil;J.checked[k.."@"..obj.item]=nil;return false end
  P.state.useJob={code=A.run.."/"..t,who=who,run=A.run,key=k,item=obj.item,pos=obj.pos,at=t,areaVerified=true}
  return true
end

local function goal()
  if A.mode~="auto" then return end
  local hunt
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    local g=s and s.goal
    if g and g.kind=="hunt" then hunt=hunt or g
    elseif g and g.kind=="talk" and not g.report then return g end
  end
  if hunt then return hunt end
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    if s and s.goal and s.goal.kind=="talk" then return s.goal end
  end
end
local function task(t,my,g,questOnly)
  if A.mode~="auto" then return false end
  if g and g.kind=="hunt" then
    local name,spot
    for k,p in pairs(map.mobs) do if A.matches(k,g.name) then name,spot=k,p;break end end
    if not spot then A.travel="Ara "..g.name;return false end
    if A.distance(my,spot)>7 then return moveTo(t,my,spot,4,"Av "..name) end
    return false
  end
  if not C.autoTalk then return false end
  local npc=g and g.name
  local p=npc and map.npcs[npc]
  local function allowed(k)
    if k=="daily tasker" and not A.gateLevel("level 300") then return false end
    return not A.ignored(C.ignoredNpcs,k) and not (k:find("banker") or k:find("trader") or k:find("dealer") or k:find("merchant"))
  end
  if not npc then
    local best=1e9
    for k,c in pairs(A.screen.npcs) do
      local h=P.store.words[k] or {}
      local d=A.distance(my,c:getPosition())-((k:find("task") or k:find("quest") or k:find("mission")) and 12 or 0)
      local relevant=k:find("quest") or k:find("task") or k:find("mission") or h.success
      if (not questOnly or relevant) and allowed(k) and d<best and (h.untilAt or 0)<os.time() then best,npc,p=d,k,P.copyPos(c:getPosition()) end
    end
  end
  if not p or not allowed(npc) or (avoid[P.posKey(p)] or 0)>t then return false end
  if A.distance(my,p)>C.npcRange then return moveTo(t,my,p,2,"NPC "..npc) end
  if not A.screen.npcs[npc] then return false end
  local hist=P.store.words[npc]
  if hist and hist.nextTry and os.time()<hist.nextTry then return false end
  A.travel="NPC "..npc
  A.openConversation(npc,p)
  return true
end
-- Visit the local hunting hall's quest givers in order. A pending objective
-- takes precedence over asking another NPC for work.
local function hallTasks(t,my,g)
  if not expedition() or not hall() or #J.npcOrder==0 or not C.autoTalk then return false end
  if g then
    if g.kind=="hunt" then
      for k,gate in pairs(J.gates) do
        local caption=J.labels[k] or map.signs[k] or ""
        if (A.matches(gate.hunt,g.name) or (#caption>0 and A.matches(caption,g.name))) and
          gateAllowed(caption) and A.distance(my,gate.pos)<=24 then
          J.assignment={key=k,name=g.name,pos=gate.pos}
          return false
        end
      end
      if not explore(t,my) then A.travel="Av yeri ara "..g.name end
      return true
    end
    A.travel="Gorev "..(g.name or "kontrol")
    return true
  end
  for _,name in ipairs(J.npcOrder) do
    local k=P.key(name)
    local h=P.store.words[k] or {}
    local p=map.npcs[k]
    if (k~="daily tasker" or A.gateLevel("level "..(h.level or 300))) and p and A.distance(my,p)<=45 and not A.ignored(C.ignoredNpcs,k)
      and (h.untilAt or 0)<os.time() and (h.nextTry or 0)<os.time() then
      if task(t,my,{kind="talk",name=k}) then return true end
    end
  end
  if task(t,my,nil,true) then return true end
  if not explore(t,my) then A.travel="NPC gorev bekle" end
  return true
end
P.on("aiReset",function() A.travel,A.want,A.nav,previous,J.assignment=nil,nil,nil,nil,nil end)
-- Each client owns its Tasks window. Wait for all four server snapshots.
local function boardGoal(t,my)
  local d=J.data
  if not expedition() or not (hall() or d.trip) or not g_ui or not modules or not modules.game_tasks then return end
  local fill=hall() and isInPz() and not d.trip
  local key=A.run.."/"..(fill and "hall" or d.trip and d.trip.name or "field")
  if not P.state.boardRequest or P.state.boardRequest.key~=key then
    P.state.boardRequest={run=A.run,key=key,fill=fill,levels=map.huntLevels}
    J.boardAt=t
  end
  local count,active={},{}
  local available=0
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    local b=s and s.board
    if not b or b.run~=A.run or b.busy or b.key~=key or not b.rows then
      if d.trip and not fill and t-(J.boardAt or t)>9000 and (not b or not b.busy) then return d.trip.name end
      return nil,"Task "..(b and b.reason or m.name)
    end
    for _,r in ipairs(b.rows) do
      if r.state=="active" or r.state=="done" or r.state=="reward" then
        count[r.name]=(count[r.name] or 0)+1
      end
      if r.state=="active" and A.hallEligible(r.name) then active[r.name]=r.id end
      if r.state=="free" or r.state=="locked" then available=available+1 end
    end
  end
  local chosen,rank=nil,9999
  for name,id in pairs(active) do
    if id<rank and count[name]==#P.members then chosen,rank=name,id end
  end
  if d.trip then
    if d.trip.mission then return end
    if active[d.trip.name] then return d.trip.name end
    if count[d.trip.name]==#P.members then return nil,"donus" end
    return d.trip.name
  end
  if chosen then return chosen end
  for _ in pairs(active) do return nil,"Task kontrol" end
  if available>0 then return nil,"Task kontrol" end
end
local function boardHold(t,my)
  if not expedition() or not J.data.nextQuest or #J.npcOrder==0 then return false end
  local d=J.data
  if not d.trip and not hall() then return advance(t,my) end
  if d.pause then A.travel=d.pause;return true end
  local name,reason=boardGoal(t,my)
  if reason and reason~="donus" then A.travel=reason;return true end
  if not A.groupOK then return false end
  if d.trip then
    local trip=d.trip
    local exit=reason=="donus"
    if trip.mission then
      A.spawnArea=trip.name
      exit=true
      for _,m in ipairs(P.members) do
        local s=A.data(m.key)
        local g=s and s.goal
        if g and not g.report then exit=false end
      end
    end
    trip.leaving=exit or nil
    if exit and P.Talent and P.Talent.need() then
      if not isInPz() then return false end
      if not explore(t,my) then A.travel="Talent bekle" end
      return true
    end
    if exit then
      A.want=nil
      local p=findGate(my,true)
      -- Fresh hunts have no saved exit yet. An unambiguous blue orb in
      -- the arrival alcove is the fallback after all four receipts.
      if not p then
        local total=0
        for id,gate in pairs(J.gates) do
          if gate.id=="1949" and A.distance(gate.pos,trip.origin)<=3 and gateAllowed(J.labels[id]) then
            local conflict=false
            for _,r in ipairs(F.routes) do
              if r.enter and r.to and P.samePos(r.enter,gate.pos) and A.distance(r.to,J.home)>12 then conflict=true end
            end
            if not conflict then p=gate.pos;total=total+1 end
          end
        end
        if total~=1 then p=nil end
      end
      if not p then
        if A.distance(my,trip.origin)>3 then moveTo(t,my,trip.origin,1,"Cikisa don")
        else A.travel="Cikis teyidi bekle" end
        return true
      end
      J.assignment={key=P.posKey(p),name=trip.name,pos=p,exit=true}
      return advance(t,my)
    end
    if t-(J.arrived or 0)<850 then A.travel="Tanimla "..trip.name;return true end
    -- Some hunting portals first transfer the party to a common lobby.
    -- Require a repeatedly observed forward tile with several distinct destinations.
    if isInPz() and not trip.second and not (P.Talent and P.Talent.total) and (P.state.mobs or 0)==0 then
      local paths={}
      for _,r in ipairs(F.routes) do
        if r.enter and r.to and A.distance(trip.origin,r.from)<=1 and A.distance(trip.origin,r.enter)==1
          and A.distance(r.to,J.home)>20 and A.distance(r.to,trip.origin)>35 and not r.use and not r.useWith then
          local k=P.posKey(r.enter)
          paths[k]=paths[k] or {p=r.enter,seen={},n=0}
          local q=paths[k]
          if not q.seen[P.posKey(r.to)] then q.seen[P.posKey(r.to)]=true;q.n=q.n+1 end
        end
      end
      for k,q in pairs(paths) do
        if q.n>=2 and J.gates[k] and A.distance(my,q.p)>0 and t-(J.arrived or t)<8000 then
          if A.distance(my,q.p)>1 then moveTo(t,my,q.p,1,"Av gecidi")
          elseif A.distance(my,q.p)==1 and t-(J.lastWalk or 0)>1700 and not P.me():isWalking() then
            J.lastWalk=t
            walk(P.dirTo(my,q.p))
          end
          A.travel="Av gecidi "..k
          return true
        end
      end
    end
    if trip.mission then
      if nextAction() then return false end
      A.travel="Boss onayi bekle"
      return true
    end
    A.want=trip.name
    if pendingTalent() and not isInPz() then return false end
    if not explore(t,my) then patrol(t,my) end
    return true
  end
  local k="daily tasker"
  local h=P.store.words[k] or {}
  if C.autoTalk and A.gateLevel("level "..(h.level or 300)) and map.npcs[k] and
    (h.untilAt or 0)<os.time() and (h.nextTry or 0)<os.time() and not J.dailyAsked then
    if task(t,my,{name=k,kind="talk"}) then
      if A.busy then J.dailyAsked=true end
      return true
    end
  end
  local action=nextAction()
  local mission=false
  if action and action.mission and (not name or name==action.area) then name,mission=action.area,true end
  if not name then return false end
  if not A.hallEligible(name) then A.travel="Seviye bekle "..name;return true end
  for k,gate in pairs(J.gates) do
    if gate.hunt==name and not J.skip[k] and A.distance(my,gate.pos)<=C.questRadius and gateAllowed(J.labels[k]) then
      J.assignment={key=k,name=name,pos=gate.pos,mission=mission}
      return advance(t,my)
    end
  end
  local nearby
  for mob,p in pairs(map.mobs) do
    if A.matches(mob,name) and A.distance(my,p)<40 then nearby=p end
  end
  if nearby and A.distance(my,nearby)>4 and moveTo(t,my,nearby,3,"Task "..name) then return true end
  if not explore(t,my) then A.travel="Portal ara "..name end
  return true
end
P.on("aiReset",function() P.state.boardRequest,P.state.hallWay=nil,nil end)
local lastRoute=-1e9
P.every("ai.route",100,function(t)
  if not A.active or A.mode=="assist" or not A.screen then return end
  if A.fighting or A.manual or not A.groupOK or A.busy or A.scan or A.updating then
    if J.intent then J.intent.at=t end
    if J.boxNav then J.boxNav.at=t end
    if J.chest then J.chest.at=t end
    if P.state.treasure then P.state.treasure.at=t end
  end
  if not A.cruise() and not A.quick() and t-lastRoute<300 then return end
  lastRoute=t
  local me=P.me()
  local my=me:getPosition()
  if A.updating and not A.focus then A.travel="Surum bekleniyor";return end
  if not A.readyFight or A.manual or A.busy or A.scan then A.travel=nil;return end
  if hall() and J.edges[1] then
    local r=J.edges[1]
    P.state.hallWay={run=A.run,id=r.id,kind="portal",enter=r.enter,to=r.to,from=r.from}
  else P.state.hallWay=nil end
  if not A.groupOK then
    A.travel=A.status
    -- Do not pull farther away. Close a small gap to a straggler on the same floor.
    if not A.crossFloor and not A.near and A.healthy and A.far and A.splitAt and
       t-A.splitAt>=C.regroupAfterMs and A.maxGap<=20 and not A.fighting then
      local s=A.data(A.far)
      if s and s.pos and s.pos.z==my.z then
        A.dest=nil
        A.rejoinUntil=t+500
        A.travel="Geri don "..s.n
        F.goTo(t,s.pos,{precision=3,steps=2,longWalk=false})
      end
    elseif A.focus and A.mobs(A.focus) and A.healthy and A.reserve and not A.crossFloor and not A.inTown then
      local p=A.focus:getPosition()
      if A.distance(my,p)>1 and A.distance(my,p)<=4 and A.far then
        local far=A.data(A.far)
        if far and A.distance(p,far.pos)<=A.maxGap then
          A.rejoinUntil=t+450
          F.goTo(t,p,{precision=1,steps=1,longWalk=false})
        end
      end
    end
    return
  end
  if P.Talent and P.Talent.priority() then
    A.dest=nil
    if P.Talent.busy then A.travel="Hidden Talent";return end
    if P.Talent.relay(t,my) then return end
    A.travel="Talent isareti"
    return
  end
  if not A.focus and ((P.Pickup and P.Pickup.target) or (P.Talent and P.Talent.busy)) then A.travel=P.Talent and P.Talent.busy and "Hidden Talent" or nil;return end
  local g=goal()
  local trip=expedition() and J.data.trip
  A.want=trip and not trip.leaving and trip.name or (g and g.kind=="hunt" and g.name or nil)
  if A.focus and A.mobs(A.focus) then
    local p=A.focus:getPosition()
    A.dest=nil
    if J.sent then J.sent.at=t end
    if p and A.distance(my,p)>1 and not A.inTown and (A.mode=="auto" or A.distance(p,A.anchor)<=C.farmRadius+2) then
      F.goTo(t,p,{precision=1,steps=3,longWalk=false})
    elseif F.move.dest then F.stop() end
    A.travel="Hedef "..A.focus:getName()
    return
  end
  if P.Talent and P.Talent.relay(t,my) then A.dest=nil;return end
  if A.fighting then return end
  if A.mode~="farm" and boardHold(t,my) then return end
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    if s and s.talent and s.talent.busy and m.key~=P.myKey and A.mode=="auto" then A.travel="Talent "..m.name;return end
  end
  local action,owner=nextAction()
  if interaction(t,my,action,owner) then return end
  if expedition() and J.chest and not J.data.pause and claim(t,my) then return end
  if expedition() and J.data.reward and not pendingTalent() and advance(t,my) then return end
  if pendingTalent() then
    if P.Talent and P.Talent.checkFlash and P.Talent.checkFlash(t,my) then return end
    if P.Talent and P.Talent.approach and P.Talent.approach(t,my) then return end
    if explore(t,my) then A.travel="Talent ara "..(P.Talent.area or "");return end
    if not J.empty or t-J.empty<500 then A.travel="Talent tara";return end
    if J.cover>0 then
      patrol(t,my)
      A.travel="Talent ara "..(P.Talent.area or "")
    else A.travel="Talent izi yok" end
    return
  end
  if action then
    if not explore(t,my) then A.travel="Ara "..(action.area or action.name) end
    return
  end
  if g and not (hall() and g.kind=="hunt") and task(t,my,g) then return end
  if hallTasks(t,my,g) then return end
  if not g and expedition() and hall() and not J.intent and task(t,my,nil,true) then return end
  if advance(t,my) then A.dest=nil;return end
  if explore(t,my) then return end
  if expedition() and stage() and not g then
    A.dest=nil
    A.travel="Gecit taraniyor"
    return
  end
  if not A.inTown then
    for _,c in ipairs(A.screen.monsters) do
      if A.mobs(c) and A.distance(my,c:getPosition())<=8 and A.distance(my,c:getPosition())>1 and
        A.canApproach(c,t) then
        local dest=c:getPosition()
        if F.path(my,dest,14,{precision=1}) then
          A.travel="Yaklas "..c:getName()
          F.goTo(t,dest,{precision=1,steps=2,longWalk=false})
          return
        end
      end
    end
  end
  if not expedition() and not g and task(t,my,g) then A.dest=nil;return end
  patrol(t,my)
end)
