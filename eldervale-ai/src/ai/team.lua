local P=Party
local A,C=P.AI,P.cfg.ai
local missing={}
local inactive={mode="stop",pickup=false,roam=false}
function A.data(key)
  if key==P.myKey then return P.state end
  local p=P.peers[key]
  if p and P.peerOnline(key) and p.s and P.key(p.s.n)==key and p.s.boot and p.s.ready then
    return p.s
  end
end
-- One persistent preference on the leader. Share it only within the current run.
if P.isLeader then
  if P.store.fastTravel==nil then P.store.fastTravel=C.fastTravel~=false end
  P.state.fast=P.store.fastTravel==true
end
function A.quick()
  if not A.active or (A.mode~="auto" and A.mode~="farm") then return false end
  local leader=A.data(P.leaderKey)
  return leader and leader.run==A.run and leader.fast==true or false
end
function A.cruise()
  return A.quick() and A.readyFight and A.healthy and A.reserve and not A.crossFloor and
    not A.busy and not A.manual and not A.updating and not A.scan and not A.fighting and not A.focus
    and not A.claiming and not A.switching and not (P.Talent and P.Talent.busy)
    and A.screen and A.screen.danger==0
end
function A.travelSteps(normal)
  if not A.cruise() or not A.groupOK or #A.screen.monsters>0 then return normal end
  local gap=A.maxGap or 0
  return math.max(1,math.min(5,C.regroupDistance-gap))
end
function A.ignored(list,name)
  for _,s in ipairs(list or {}) do if P.key(s)==P.key(name) then return true end end
  return false
end
function A.distance(a,b)
  if not a or not b or a.z~=b.z then return 99999 end
  return P.dist(a,b)
end
function A.mobs(c)
  if not c or c:isRemoved() or c:isDead() or not c:isMonster() or c:isPlayer() or c:isNpc() then return false end
  if c.isSummon and c:isSummon() then return false end
  return not A.ignored(C.ignoredMonsters,c:getName())
end
function A.act(s)
  A.msg=s
  A.acted=now
end
function A.canLoot()
  return A.active and not A.updating and A.allOnline and A.groupOK and C.pickBoxes and not A.claiming and not A.switching and not P.state.useJob and not P.state.treasure and not A.busy and not A.fighting
    and A.mode~="assist" and not A.manual and not A.inTown and not (P.Talent and P.Talent.priority())
end
P.ctl=function()
  if not A.active or not A.allOnline then return inactive end
  return {mode="auto",pickup=A.canLoot(),roam=A.mode~="assist"}
end
local function freeze()
  if P.Follow then pcall(P.Follow.stop) end
  if A.ownAttack then
    local att=g_game.getAttackingCreature()
    if att and att:getId()==A.ownAttack then pcall(g_game.cancelAttack) end
  end
  if A.prevChase~=nil then pcall(g_game.setChaseMode,A.prevChase) end
  A.prevChase,A.ownAttack,A.fighting,A.holdFollow,A.busy,A.focus=nil,nil,false,false,false,nil
  A.dest,A.job,A.dialog=nil,nil,nil
  A.splitAt,A.rejoinUntil=nil,nil
  P.state.focus,P.state.job,P.state.answer=nil,nil,nil
  if P.Pickup then P.Pickup.target,P.Pickup.busy=nil,false end
  P.emit("aiReset")
end
function A.halt(manual)
  if manual then
    P.state.manualBrake=A.run
    P.state.loss=nil
    A.rescueRun=nil
    P.state.stopSerial=(P.state.stopSerial or 0)+1
    if A.stopUpdateResume then A.stopUpdateResume() end
  end
  local leader=A.data(P.leaderKey)
  local run=leader and leader.order and leader.order.run or A.run
  if run then P.state.brake=run end
  A.guard,A.readyFight,A.groupOK=false,false,false
  A.active,A.mode,A.status=false,"stop","DURDU"
  if P.isLeader then P.state.order=nil end
  freeze()
end
function A.begin(mode)
  if not P.isLeader or not A.ready then return end
  if not A.allOnline then warn("Once dort istemcide de EldervaleAI ac. Eksik: "..table.concat(missing,", "));return end
  if A.active then A.halt() end
  A.seq=A.seq+1
  local run=A.boot.."/"..A.seq
  local order={run=run,mode=mode,center=P.copyPos(P.me():getPosition()),members={},stops={}}
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    if not s or not s.boot or s.alive==false then warn("Eksik: "..m.name);return end
    order.members[m.key],order.stops[m.key]=s.boot,s.stopSerial or 0
  end
  P.state.order=order
  P.state.run=nil
  P.state.brake=nil
  A.status="Baglaniyor"
end
P.on("beforeWrite",function(s)
  s.ready=A.ready
  s.run=A.active and A.run or nil
  s.action=A.active and A.msg:sub(1,55) or nil
  s.alive=not P.me():isDead()
  s.pz=isInPz()
end)
local function heartbeat(t)
  if not A.ready then return end
  local me=P.me()
  local my=me:getPosition()
  if not my then return end
  missing={}
  local lead=A.data(P.leaderKey)
  local order=lead and lead.order
  local start=order and order.run and order.members and order.stops and order.members[P.myKey]==A.boot
  local abort,near,healthy,ack=false,true,true,true
  local lost,stopped=false,false
  local reserve=true
  local far,gap,crossFloor=nil,0,false
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    if A.run and s then
      if s.loss==A.run or (s.alive==false and (A.active or A.rescueRun)) then lost=true end
      if s.manualBrake==A.run then stopped=true end
    end
    if start and s and s.alive==false then abort=true end
    if not s or not s.pos or s.alive==false then
      table.insert(missing,m.name)
      near=false
    else
      if start and (s.brake==order.run or order.members[m.key]~=s.boot or order.stops[m.key]~=(s.stopSerial or 0)) then abort=true end
      if start and s.run~=order.run and m.key~=P.myKey then ack=false end
      local distance=A.distance(s.pos,lead and lead.pos)
      if distance>C.regroupDistance then near=false end
      if distance==99999 then crossFloor=true
      elseif distance>gap then far,gap=m.key,distance end
      if (s.hp or 0)<78 or (m.role=="druid" and (s.mp or 0)<45) or (m.role=="sorcerer" and (s.mp or 0)<27) then reserve=false end
      if (s.hp or 0)<C.minGroupHealth or (m.role=="druid" and (s.mp or 0)<C.minDruidMana) then healthy=false end
    end
  end
  A.reserve=reserve
  if A.active and lost and not stopped then
    A.rescueRun=A.run
    P.state.loss=A.run
    local here=P.copyPos(my)
    P.store.lastLoss={pos=here,at=os.time(),mobs=P.state.mobs}
    A.note("takim","Kayip "..P.posKey(here))
  end
  if stopped or isInPz() or me:isDead() then A.rescueRun=nil end
  A.maxGap,A.far,A.crossFloor=gap,far,crossFloor
  A.count=#P.members-#missing
  A.allOnline=A.count==4 and not me:isDead()
  if start and (abort or P.state.brake==order.run or me:isDead()) then
    if P.isLeader or A.active then A.halt() end
    start=false
  end
  if not start then
    if A.active and not lead and not P.isLeader then
      freeze()
      A.guard,A.active,A.readyFight,A.groupOK=true,false,false,false
      P.state.brake=A.run
    elseif A.active then A.halt() end
    if A.rescueRun and not me:isDead() and not isInPz() then
      A.guard=true
    elseif (lead and A.guard and (not lead.order or lead.order.run~=A.run)) or stopped or me:isDead() then A.guard=false end
    A.status=A.guard and "Sadece savunma" or (A.allOnline and "DURDU" or ("Bekle "..A.count.."/4"))
    return
  end
  if A.run~=order.run then
    A.guard=false
    A.rescueRun,P.state.loss,P.state.manualBrake=nil,nil,nil
    if A.active then freeze() end
    A.active,A.mode,A.run,A.anchor,A.started=true,order.mode,order.run,order.center,t
    A.msg="Hazir"
    A.prevChase=g_game.getChaseMode()
    if A.prevChase~=0 then g_game.setChaseMode(0) end
    P.emit("aiStart")
  end
  if not A.active then return end
  A.inTown=isInPz()
  A.manual=P.Follow and P.Follow.lastKeyAt and t-P.Follow.lastKeyAt<3500 or false
  A.near,A.healthy=near,healthy
  if near then A.splitAt=nil else A.splitAt=A.splitAt or t end
  A.groupOK=A.allOnline and ack and healthy and near and reserve
  A.readyFight=A.allOnline and ack
  if not A.allOnline then
    A.status="Eksik "..A.count.."/4"
  elseif not ack then A.status="Eslesiyor"
  elseif not healthy or not reserve then A.status="Toparlaniyor"
  elseif not near then A.status=crossFloor and "Kat gecisi" or ("Toplan "..(far or "-").." "..gap)
  elseif A.manual then A.status="Elle kontrol"
  else A.status=A.mode=="auto" and "OTONOM" or (A.mode=="farm" and "FARM" or "DESTEK") end
  local F=P.Follow
  if F and F.move and F.move.dest and ((not A.groupOK and P.isLeader and not A.manual and not (A.rejoinUntil and t<A.rejoinUntil and A.readyFight and not A.crossFloor))
      or (not A.allOnline and not P.isLeader)) then F.stop() end
end
P.every("ai.team",100,function(t)
  local ok,msg=pcall(heartbeat,t)
  if not ok then A.halt();P.warn("Takim: "..tostring(msg),"team",5000) end
end)
