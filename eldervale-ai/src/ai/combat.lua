-- Signals from the game have priority over movement and longer-term plans.
local P=Party
local A,C,B=P.AI,P.cfg.ai,P.Book
local nextItem,tauntAt,protectAt,shieldAt,focusAt,attackAt=0,-1e9,-1e9,-1e9,0,-1e9
local focus,watch,avoid=nil,nil,{}
local damageAt=-1e9
function A.canApproach(c,t)
  return t>=(avoid[c:getId()] or 0)
end
local function metric(key)
  P.state[key]=(P.state[key] or 0)+1
end
P.on("beforeWrite",function(s)
  local c=g_game.getAttackingCreature()
  s.locked=A.mobs(c) and c:getId() or nil
  s.range=s.locked and A.distance(P.me():getPosition(),c:getPosition()) or nil
  s.enemyHP=s.locked and c:getHealthPercent() or nil
  s.fieldSteps=P.Follow.fieldSteps or 0
  s.version="1.9.3"
  s.crossed=P.Follow.crossed or 0
  s.mobs=A.screen and #A.screen.monsters or 0
  s.gap=A.maxGap
  s.hitProof=0
  for _,e in pairs(B.book) do
    if e.src=="list" and e.grp==1 then s.hitProof=s.hitProof+(e.ok or 0) end
  end
end)
local function ready(e,t)
  if not e or not B.usable(e) then return false end
  local me=P.me()
  if e.rune then return e.have and t>=(e.noneUntil or 0) and t-(e._last or -1e9)>=(e.cd or 900) end
  if e.lvl and me:getLevel()<e.lvl then return false end
  if e.manaPct and P.manaPercent()<e.manaPct then return false end
  if e.needMana and me:getMana()<e.needMana and t-(e.needManaAt or 0)<2400 then return false end
  if not P.hasMana(e.mana) or t-(e._last or -1e9)<(e.cd or 1100) then return false end
  if e.grp and ((B.gcdUntil[e.grp] or 0)>t or P.groupCooldown(e.grp)) then return false end
  return true
end
local function cast(w,t,arg)
  if t-B.lastSay<230 or not ready(B.book[w],t) then return false end
  local text=arg and w..' "'..arg..'"' or w
  B.say(text)
  A.act(text)
  return true
end
local function item(t,k)
  if t<nextItem then return false end
  local best
  for _,e in pairs(B.book) do
    if e.rune and e.kind==k and ready(e,t) and (not best or (e.pow or 0)>(best.pow or 0)) then best=e end
  end
  if best and B.useRune(best.rune,P.me()) then
    nextItem=t+math.max(800,best.cd or 950)
    A.act(k.." #"..best.rune)
    return true
  end
  return false
end
local function selfHeal(t)
  local best
  for _,e in pairs(B.book) do
    if not e.rune and e.src=="list" and e.w:match("^exura") and not e.w:find("sio") and not e.w:find(" mas")
        and ready(e,t) and (not best or (e.lvl or 0)>(best.lvl or 0)) then best=e end
  end
  return best and cast(best.w,t)
end
local function sight(a,b)
  if not g_map.isSightClear then return true end
  local ok,v=pcall(g_map.isSightClear,a,b)
  return not ok or v~=false
end
local function inspect()
  local me=P.me()
  local my=me:getPosition()
  local screen={monsters={},friends={},npcs={},danger=0,other=false}
  for _,c in ipairs(g_map.getSpectators(my,false)) do
    local p=c:getPosition()
    if p and p.z==my.z and not c:isDead() and not c:isRemoved() then
      local key=P.key(c:getName())
      if c:isPlayer() then
        if P.byKey[key] then screen.friends[key]=c else screen.other=true end
      elseif c:isNpc() then screen.npcs[key]=c
      elseif A.mobs(c) then
        table.insert(screen.monsters,c)
        if P.dist(my,p)<=C.tauntRange then screen.danger=screen.danger+1 end
      end
    end
  end
  screen.friends[P.myKey]=me
  return screen
end
-- Followers with an open task can tag different creatures already beside
-- the tank. They never walk away from the formation to obtain a target.
local function sideTarget(s,lead,my)
  local trip=lead.explore and lead.explore.trip
  local b=P.state.board
  if (P.Talent and P.Talent.priority()) or A.mode~="auto" or not trip or trip.mission or not b or b.run~=A.run or not b.rows or
     s.other or not A.groupOK or A.manual or A.updating or not lead.focus then return end
  local tank=s.friends[P.leaderKey]
  if not tank or tank:getHealthPercent()<85 or P.hpPercent(P.me())<80 then return end
  local active=false
  for _,r in ipairs(b.rows) do
    if r.name==trip.name and r.state=="active" then active=true;break end
  end
  if not active then return end
  local choices={}
  local a=tank:getPosition()
  for _,c in ipairs(s.monsters) do
    local p=c:getPosition()
    if c:getId()~=lead.focus and A.matches(c:getName(),trip.name) and A.distance(p,a)<=2
      and A.distance(my,p)<=C.attackRange and sight(my,p) then choices[#choices+1]=c end
  end
  if #choices==0 then return end
  table.sort(choices,function(x,y) return x:getId()<y:getId() end)
  local offset=P.role=="paladin" and 1 or P.role=="sorcerer" and 2 or 0
  return choices[1+offset%#choices]
end
A.sideTarget=sideTarget
local function choose(t,s)
  local me=P.me()
  local my=me:getPosition()
  if not P.isLeader then
    local lead=A.data(P.leaderKey)
    if not lead or lead.run~=A.run or not lead.focus then return end
    local other=sideTarget(s,lead,my)
    if other then return other end
    local c=g_map.getCreatureById(lead.focus)
    if A.mobs(c) and A.distance(c:getPosition(),my)<=C.attackRange then return c end
    return
  end
  local cur=g_game.getAttackingCreature()
  if A.mode=="assist" then
    if A.mobs(cur) and A.distance(my,cur:getPosition())<=C.attackRange then return cur end
    if not C.tankAutoTarget then return end
  end
  local best,high=nil,-1e6
  local tight=#s.monsters>10 and A.quick() and s.danger>0
  for _,c in ipairs(s.monsters) do
    local pos,id=c:getPosition(),c:getId()
    local d=P.dist(my,pos)
    local pathFocus=(tight or (A.pathPriority and A.pathPriority())) and d>3
    if pathFocus then
      for _,ally in pairs(s.friends) do
        if A.distance(ally:getPosition(),pos)<=2 then pathFocus=false;break end
      end
    end
    if not pathFocus and d<=C.attackRange and (avoid[id] or 0)<=t and (sight(my,pos) or d<=1) then
      local score=40-4*d+(100-c:getHealthPercent())/8
      if id==focus then score=score+12 end
      if A.want and A.matches(c:getName(),A.want) then score=score+16 end
      for key,ally in pairs(s.friends) do
        if key~=P.myKey and P.dist(ally:getPosition(),pos)<=1 then
          score=score+(P.byKey[key].role=="druid" and 38 or 18)
        end
      end
      if score>high then best,high=c,score end
    end
  end
  if best then
    local id,hp,d=best:getId(),best:getHealthPercent(),P.dist(my,best:getPosition())
    if not watch or watch.id~=id or watch.hp>hp or watch.d>d then
      watch={id=id,hp=hp,d=d,at=t}
    elseif t-watch.at>9000 and d>1 then
      avoid[id]=t+30000
      watch=nil
      return nil
    end
  end
  return best
end
local function target(t,s)
  local c
  if A.readyFight and not A.inTown and not A.busy and (not A.updating or g_game.getAttackingCreature() or s.danger>0) then c=choose(t,s) end
  local id=c and c:getId()
  if id~=focus then focus,focusAt=id,t end
  if P.isLeader then P.state.focus=id end
  for i,expiry in pairs(avoid) do if expiry<t then avoid[i]=nil end end
  local cur=g_game.getAttackingCreature()
  if A.ownAttack and (not cur or A.ownAttack~=cur:getId()) then A.ownAttack=nil end
  if not c then
    if A.ownAttack then pcall(g_game.cancelAttack);A.ownAttack=nil end
    return
  end
  local tank=s.friends[P.leaderKey]
  local lead=not P.isLeader and A.data(P.leaderKey)
  local split=lead and lead.focus~=id
  local delay=not P.isLeader and (not tank or (not split and t-focusAt<C.aggroDelay and A.distance(tank:getPosition(),c:getPosition())>1))
  if not delay and (not P.isLeader or A.mode~="assist" or C.tankAutoTarget) and t-attackAt>=(not cur and A.quick() and 150 or 450) then
    if not cur or cur:getId()~=id then
      if cur and cur:isPlayer() then return end
      g_game.attack(c)
      metric("attackCalls")
      A.ownAttack,attackAt=id,t
    end
  end
  return c
end
local function support(t,s,hp)
  if P.role~="druid" or hp<35 then return false end
  local my=P.me():getPosition()
  local tank=s.friends[P.leaderKey]
  local lowest,n=nil,0
  for k,c in pairs(s.friends) do
    local d=A.distance(my,c:getPosition())
    if d<=4 and c:getHealthPercent()<72 then n=n+1 end
    if k~=P.myKey and d<=7 and sight(my,c:getPosition()) and c:getHealthPercent()<68
        and (not lowest or c:getHealthPercent()<lowest:getHealthPercent()) then lowest=c end
  end
  local canSio=tank and A.distance(my,tank:getPosition())<=7 and sight(my,tank:getPosition())
  if lowest and lowest:getHealthPercent()<45 and (not canSio or tank:getHealthPercent()>=62) and cast("exura sio",t,lowest:getName()) then return true end
  if n>=2 and (not canSio or tank:getHealthPercent()>C.criticalTank) and cast("exura gran mas res",t) then return true end
  if canSio and tank:getHealthPercent()<C.sioBelow and cast("exura sio",t,P.cfg.leader) then return true end
  if n>=2 and cast("exura gran mas res",t) then return true end
  if lowest and cast("exura sio",t,lowest:getName()) then return true end
  return false
end
local function damage(t,c,s)
  local me=P.me()
  local cur=g_game.getAttackingCreature()
  if not c or not cur or not A.mobs(cur) or cur:getId()~=c:getId() then return end
  local d=A.distance(me:getPosition(),c:getPosition())
  if d>C.attackRange or (d>1 and not sight(me:getPosition(),c:getPosition())) then return end
  local pick,score=nil,-1e6
  local bestWord=""
  for _,e in pairs(B.book) do
    if not e.rune and e.src=="list" and e.grp==1 and not B.notAttack(e.w) and ready(e,t)
      and (e.w:find("^exori") or e.w:find("^exevo") or e.w:find("^utori")) and e.kind~="line" then
      local area=e.kind=="area" or e.w=="exori fury"
      local range=e.range or C.attackRange
      if P.role=="knight" and not e.w:find("hur") then range=math.min(range,e.w=="exori fury" and 3 or 1) end
      if area and e.radius then range=math.min(range,e.radius) end
      if d<=range and (not area or (C.allowArea and not s.other)) then
        local v=(e.lvl or 0)+math.min(20,(e.ok or 0)*2)+(area and #s.monsters>=2 and 24 or 0)
        if v>score or (v==score and e.w<bestWord) then pick,score,bestWord=e,v,e.w end
      end
    end
  end
  if pick and cast(pick.w,t) then
    metric("damageCasts")
    P.state.lastDamage=pick.w
    damageAt=t
    return true
  end
end
-- Only cast ordinary learned haste spells. A state change proves success.
local hasteCheck,hasteAfter,misses=nil,0,0
local function checkHaste(t)
  if type(hasHaste)~="function" then return nil end
  local ok,on=pcall(hasHaste)
  if not ok or type(on)~="boolean" then return nil end
  P.state.hasted=on
  if on then
    if hasteCheck then metric("hasteConfirmed") end
    hasteCheck,misses=nil,0
  elseif hasteCheck and t-hasteCheck>2200 then
    misses=misses+1
    hasteAfter=t+(misses==1 and 8000 or (misses==2 and 25000 or 120000))
    hasteCheck=nil
  end
  return on
end
local function haste(t,s,me,hp,mp)
  if not A.cruise() or A.inTown or hasteCheck or t<hasteAfter or P.state.hasted~=false or hp<90 or mp<75 then return false end
  local move=P.Follow.move
  local walking=me:isWalking() or me:isAutoWalking() or (move.dest and t-move.issuedAt<=500)
  if not walking or (P.isLeader and (not A.groupOK or A.maxGap>=4)) then return false end
  if not P.isLeader then
    local lead=A.data(P.leaderKey)
    if not lead or lead.fighting or lead.npcBusy or lead.talentOrder or lead.useJob or lead.treasure then return false end
  end
  if s.danger>0 or (P.role=="druid" and #s.monsters>0) then return false end
  for _,ally in pairs(s.friends) do if ally:getHealthPercent()<88 then return false end end
  local word=(P.role=="sorcerer" or P.role=="druid") and "utani gran hur" or "utani hur"
  local e=B.book[word]
  if not e or not B.usable(e) then word="utani hur";e=B.book[word] end
  if not e or (e.src~="list" and (e.ok or 0)<1) then return false end
  if cast(word,t) then
    hasteCheck,hasteAfter=t,t+4000
    metric("hasteCasts")
    return true
  end
  return false
end
local function fight(t)
  if (not A.active and not A.guard) or not A.ready or P.me():isDead() then return end
  if A.quick() then P.state.hasted=checkHaste(t) else P.state.hasted=nil end
  local s=inspect()
  A.screen=s
  A.inTown=isInPz()
  if A.busy and not A.inTown and #s.monsters>0 then A.cancelConversation("Tehlike") end
  local c=target(t,s)
  A.focus=c
  A.fighting=c~=nil or (not A.inTown and s.danger>0 and not P.isLeader)
  local me=P.me()
  local hp,mp=P.hpPercent(me),P.manaPercent()
  if t-B.lastSay<230 and P.hpPercent(me)>=38 then return end
  local tank=s.friends[P.leaderKey]
  local tankHp=tank and tank:getHealthPercent() or 100
  if hp<38 and (item(t,"heal") or item(t,"potheal") or selfHeal(t)) then return end
  if (A.readyFight or A.rescueRun or (A.active and not A.allOnline)) and not A.inTown and support(t,s,hp) then return end
  if hp<C.healItemBelow and (item(t,"heal") or item(t,"potheal")) then return end
  if hp<C.healBelow and selfHeal(t) then return end
  if mp<40 and item(t,"potmana") then return end
  if A.guard and not A.inTown and C.useManaShield and (P.role=="sorcerer" or P.role=="druid") and mp>45 and not hasManaShield() and t-shieldAt>30000 and cast("utamo vita",t) then shieldAt=t;return end
  if A.readyFight and not A.inTown and P.role=="knight" and s.danger>0 then
    if t-tauntAt>=(C.tauntMs or 1600) and (cast("exeta max res",t) or cast("exeta taunt",t)) then
      tauntAt=t;metric("taunts");return
    end
    if hp<78 and t-protectAt>10000 and cast("utamo tempo",t) then protectAt=t;return end
  end
  -- In sustained fights keep a damage slot between taunts and routine mana top-ups.
  if P.role=="knight" and c and hp>=50 and mp>=32 and t-damageAt>=950 and damage(t,c,s) then return end
  if mp<C.manaBelow and item(t,"potmana") then return end
  if A.inTown or A.busy or not A.readyFight then return end
  if C.useManaShield and (P.role=="sorcerer" or P.role=="druid") and t-shieldAt>30000
    and mp>45 and not hasManaShield() and cast("utamo vita",t) then shieldAt=t;return end
  if haste(t,s,me,hp,mp) then return end
  if hp<60 or (P.role=="druid" and mp<45) or (P.role=="sorcerer" and mp<30) or (P.role=="druid" and (not tank or tankHp<C.sioBelow or mp<C.minDruidMana)) then return end
  if not P.isLeader and not tank then return end
  if P.role=="druid" and tankHp<C.criticalTank then return end
  if A.readyFight then damage(t,c,s) end
end
P.every("ai.fight",100,fight)
P.on("aiReset",function() focus,watch,A.focus,hasteCheck,P.state.hasted=nil,nil,nil,nil,nil end)
