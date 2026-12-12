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
local avoid,drift={},nil
local function patrol(t,my)
  for k,v in pairs(avoid) do if v<t then avoid[k]=nil end end
  if isInPz() then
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
  F.goTo(t,A.dest,{precision=1,longWalk=false})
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
local function task(t,my,g)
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
    return not A.ignored(C.ignoredNpcs,k) and not (k:find("banker") or k:find("trader") or k:find("dealer") or k:find("merchant"))
  end
  if not npc then
    local best=1e9
    for k,c in pairs(A.screen.npcs) do
      local h=P.store.words[k] or {}
      local d=A.distance(my,c:getPosition())-((k:find("task") or k:find("quest") or k:find("mission")) and 12 or 0)
      if allowed(k) and d<best and (h.untilAt or 0)<os.time() then best,npc,p=d,k,P.copyPos(c:getPosition()) end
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
P.on("aiReset",function() A.travel,A.want,A.nav,previous=nil,nil,nil,nil end)
P.every("ai.route",300,function(t)
  if not A.active or A.mode=="assist" or not A.screen then return end
  local me=P.me()
  local my=me:getPosition()
  if A.updating and not A.focus then A.travel="Surum bekleniyor";return end
  if not A.readyFight or A.manual or A.busy or A.scan then A.travel=nil;return end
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
    elseif A.focus and A.mobs(A.focus) and A.healthy and not A.crossFloor and not A.inTown then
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
  if not A.focus and ((P.Pickup and P.Pickup.target) or (P.Talent and P.Talent.busy)) then A.travel=nil;return end
  local g=goal()
  A.want=g and g.kind=="hunt" and g.name or nil
  if A.focus and A.mobs(A.focus) then
    local p=A.focus:getPosition()
    A.dest=nil
    if p and A.distance(my,p)>1 and not A.inTown and (A.mode=="auto" or A.distance(p,A.anchor)<=C.farmRadius+2) then
      F.goTo(t,p,{precision=1,steps=3,longWalk=false})
    elseif F.move.dest then F.stop() end
    A.travel="Hedef "..A.focus:getName()
    return
  end
  if A.fighting then return end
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
  if task(t,my,g) then A.dest=nil;return end
  patrol(t,my)
end)
