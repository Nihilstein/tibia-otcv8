-- Hidden talent (Eldervale): a random object in a hunting area shows "Do you see me?" above it; using it
-- (right click) gives a talent point - to EACH character. Whoever sees the text first shares its position
-- (state.ht); every member walks next to it and uses the top thing of that tile once. Done positions are kept
-- per character (P.store.talentsDone). While busy: followers stop following, the roamer waits.
-- Never in a protection zone; the leader is only walked while the roamer is on (else it just uses a talent it
-- stands next to); followers only go for talents within cfg.leash tiles of the leader (following comes first).
-- UNVERIFIED: which event carries the text on Eldervale (animated text / static text) and the
-- reward message: both are listened to; unknown talent texts are written to the console once.
local P = Party
local cfg = P.cfg.talent or {}
if not P.isMember or cfg.enabled == false then
  return
end

local T = { status = "", busy = false, list = {}, tries = {}, startAt = {}, skip = {} }
P.Talent = T
P.store.talentsDone = type(P.store.talentsDone) == "table" and P.store.talentsDone or {}
local done = P.store.talentsDone

local PAT = cfg.texts or { "do you see me" }
local function matches(text)
  local l = tostring(text or ""):lower()
  for _, p in ipairs(PAT) do
    if l:find(p, 1, true) then
      return true
    end
  end
  return false
end

local function posOk(p)
  return type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" and type(p.z) == "number"
end

local function found(pos, how)
  if not posOk(pos) then
    return
  end
  local key = P.posKey(pos)
  if done[key] or T.list[key] then
    return
  end
  T.list[key] = { pos = { x = pos.x, y = pos.y, z = pos.z }, at = P.now() }
  P.log(string.format("Hidden talent at %d,%d,%d (%s)", pos.x, pos.y, pos.z, how), "talent:" .. key, 0)
end
T.found = found

local function thingPos(thing)
  local ok, pos = pcall(function()
    return thing:getPosition()
  end)
  return ok and pos or nil
end

-- The counter belongs to the individual client, and restarts on area transitions.
local A=P.AI
local ledger=P.store.hiddenAreas or {}
P.store.hiddenAreas=ledger
local function entry(p)
  if not p then return end
  T.origin=P.copyPos(p)
  T.zone=P.posKey(p)
  T.entryAt=now
  T.heading,T.provisional,T.signalAt=nil,nil,nil
  T.cur,T.usedAt,T.usedKey,T.busy,T.area,T.count,T.total=nil,nil,nil,false,nil,nil,nil
  T.list,T.tries,T.startAt,T.skip={},{},{},{}
  local last=ledger[T.zone]
  if last then
    T.count,T.total=last.got,last.total
    T.area=last.got.."/"..last.total
    for _,q in pairs(last.points or {}) do found(q,"memory") end
  end
end
local function save()
  if not T.zone or not T.total then return end
  local n,first,at=0,nil,1e15
  for k,v in pairs(ledger) do
    n=n+1
    if v.time<at and k~=T.zone then first,at=k,v.time end
  end
  if n>=90 and first and not ledger[T.zone] then ledger[first]=nil end
  local row=ledger[T.zone] or {points={}}
  row.got,row.total,row.time=T.count,T.total,os.time()
  for k,v in pairs(T.list) do row.points[k]=v.pos end
  ledger[T.zone]=row
  P.store.hiddenLast={zone=T.zone,origin=T.origin,near=P.copyPos(P.me():getPosition()),time=os.time()}
end
local function counter(text)
  if type(text)~="string" or not P.me() then return end
  local s=text:lower():gsub("[{}]",""):gsub("%s+"," ")
  local explicit=s:find("talent",1,true) or s:find("hidden point",1,true)
  if not explicit then
    local fraction=s:match("^%s*%[?%s*(%d+%s*/%s*%d+)%s*%]?%s*$")
    if not fraction then return end
    if T.heading and now-T.heading<=2500 then
      T.heading=nil
      s="hidden talent points "..fraction
    elseif T.entryAt and now-T.entryAt<3500 and fraction:match("^0%s*/%s*[12]$") and not T.total then
      -- A bare entry counter can trigger a search, but never credits a reward.
      T.provisional=fraction
      T.untilAt=now+90000
      A.note("talent","Aday "..fraction)
      return
    else return end
  end
  if not T.zone then entry(P.me():getPosition()) end
  if s:find("hidden talent") and not s:find("%d") and not s:find("you ") then T.heading=now end
  local part=s:match("hidden[^%.]*talent[^%.]*") or s:match("talent[^%.]*") or s
  local a,b=part:match("(%d+)%s*/%s*(%d+)")
  if not a then a,b=part:match("(%d+)%s+of%s+(%d+)") end
  if not a then a,b=s:match("(%d+)%s*/%s*(%d+)%s*hidden") end
  a,b=tonumber(a),tonumber(b)
  local prev=T.count
  local valid=a and b and b>0 and b<=12 and a<=b and (s:find("hidden") or s:find("area") or s:find("found") or s:find("zone") or s:find("talent point"))
  if valid and (not prev or a>=prev or T.total~=b) then
    T.provisional,T.heading=nil,nil
    T.count,T.total,T.area=a,b,a.."/"..b
    T.signalAt=now
    A.note("talent",T.area.." "..T.zone)
    save()
  end
  if not T.usedKey or not T.usedAt or now-T.usedAt>4200 then return end
  local reward=(s:find("you have found") or s:find("you found") or s:find("you gained") or
    s:find("you received") or s:find("you have received") or s:find("you obtained") or s:find("you gained"))
  if (valid and a>(prev or 0)) or (not a and reward and s:find("talent point") and not s:find("not ") and not s:find("already")) then
    local k=T.usedKey
    if not valid and T.total then T.count=math.min(T.total,T.count+1);T.area=T.count.."/"..T.total end
    save()
    done[k]=os.time()
    T.list[k]=nil
    T.usedKey,T.usedAt,T.busy,T.cur=nil,nil,false,nil
    A.note("talent","Onay "..k)
    A.note("odul",s:sub(1,85))
  end
end
T.counter=counter
P.on("text",function(_,text) counter(text) end)
P.on("selfMove",function(new,old)
  if new and old and (new.z~=old.z or P.dist(new,old)>=5) then
    local recent=T.signalAt and T.count==0 and now-T.signalAt<600
    local a,b=T.count,T.total
    entry(new)
    if recent and b then T.count,T.total,T.area=a,b,a.."/"..b;save() end
  end
end)
P.on("aiStart",function()
  if T.zone then return end
  local p=P.me():getPosition()
  local last=P.store.hiddenLast
  if last and last.near.z==p.z and P.dist(last.near,p)<=35 and os.time()-last.time<900 then entry(last.origin)
  else entry(p) end
end)
P.on("aiReset",function() T.busy,T.cur,T.usedAt,T.usedKey=false,nil,nil,nil end)
function T.observe(p,text)
  if not posOk(p) or type(text)~="string" or text=="" then return end
  if A.active and text:lower():find("hidden talent",1,true) and A.distance(p,P.me():getPosition())<=1 then counter(text) end
  if matches(text) then
    local k=P.posKey(p)
    if not T.list[k] and not done[k] then found(p,"tile");save();A.note("talent","Isaret "..k) end
  end
end
if onAnimatedText then onAnimatedText(function(thing,text) T.observe(thingPos(thing),text) end) end
if onStaticText then onStaticText(function(thing,text) T.observe(thingPos(thing),text) end) end
P.on("talk",function(name,_,mode,text,_,pos)
  if (name=="" or not name) and mode~=1 then
    if pos then T.observe(pos,text) end
    counter(text)
  end
end)
function T.remaining()
  return T.total and T.count<T.total or false
end
function T.need()
  if T.provisional and now<(T.untilAt or 0) then return true end
  if T.remaining() then return true end
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    if s and s.run==A.run and s.talent and s.talent.left>0 and A.distance(s.pos,P.me():getPosition())<=6 then return true end
  end
  return false
end
-- After the first server receipt, stage the leader two tiles away and let
-- followers approach one at a time. Never infer another player's reward.
local relay,assigned
local previous=P.store.talentResult
if previous and previous.n<4 and not previous.clearance and os.time()-previous.at<360 then
  P.store.talentClosed=nil
  previous.clearance=true
end
local function recentPoint(my)
  local key,latest=nil,0
  for k,v in pairs(done) do
    if type(v)=="number" and v>latest and os.time()-v>=0 and os.time()-v<=720 then
      local x,y,z=k:match("^(%d+),(%d+),(%d+)$")
      local p=x and {x=tonumber(x),y=tonumber(y),z=tonumber(z)}
      if p and A.distance(p,my)<=65 and k~=P.store.talentClosed then key,latest=k,v end
    end
  end
  if not key then return end
  local x,y,z=key:match("^(%d+),(%d+),(%d+)$")
  return {key=key,pos={x=tonumber(x),y=tonumber(y),z=tonumber(z)},tried={},best=999}
end
local function release()
  P.state.talentOrder,relay,assigned=nil,nil,nil
  T.busy,T.cur=false,nil
end
P.on("aiReset",release)
P.on("selfMove",function(p,prev)
  if p and prev and A.distance(p,prev)>=5 then
    if relay then P.store.talentClosed=relay.key end
    release()
  end
end)
function T.relay(t,my)
  if not P.isLeader or A.mode~="auto" or A.inTown then return false end
  if not relay then
    if t<(T.nextCheck or 0) then return false end
    T.nextCheck=t+1400
    relay=recentPoint(my)
    if not relay then return false end
  end
  local r=relay
  local d=A.distance(my,r.pos)
  local F=P.Follow
  local order=P.state.talentOrder
  if d<r.best then r.best,r.at=d,t end
  if d>3 or not order then
    if d>65 or (d>3 and r.at and t-r.at>26000) then
      P.store.talentClosed=r.key;A.note("talent","Yol kapali "..r.key);release();return false
    end
    if d>2 then
      P.state.talentOrder=nil
      A.travel="Talent bulusma"
      F.goTo(t,r.pos,{precision=2,longWalk=false,maxPath=120,steps=3})
      return true
    end
  end
  if d<=1 and t-(r.away or 0)>1200 then
    for i=0,7 do
      local p=P.offset(my,i)
      local tile=g_map.getTile(p)
      if P.dist(p,r.pos)==2 and tile and tile:isWalkable(false) and not F.isUnsafe(p) then
        r.away=t
        A.travel="Talent yer ac"
        F.goTo(t,p,{steps=1,longWalk=false})
        return true
      end
    end
  end
  if order then
    local s=A.data(order.who)
    if s and s.talent and s.talent.credit==r.key then
      r.tried[order.who]=true
    elseif t-order.at>19500 then
      r.tried[order.who]=false
      A.note("talent","Teyit yok "..order.who)
    else
      A.travel="Talent "..order.who
      return true
    end
    P.state.talentOrder=nil
  end
  local n=1
  for _,m in ipairs(P.followers) do
    if r.tried[m.key]==nil then
      P.state.talentOrder={run=A.run,key=r.key,pos=r.pos,who=m.key,at=t}
      A.travel="Talent "..m.name
      return true
    elseif r.tried[m.key] then n=n+1 end
  end
  P.store.talentClosed=r.key
  P.store.talentResult={key=r.key,n=n,at=os.time(),clearance=true}
  A.note("talent","Takim "..n.."/4 "..r.key)
  release()
  return false
end
P.every("talent.wait",250,function(t)
  if P.isLeader and relay and (A.fighting or not A.groupOK or A.manual) then
    relay.at=t
    if P.state.talentOrder then P.state.talentOrder.at=t end
  end
end)
-- Keep the only adjacent square free for the member whose turn it is.
local function clearApproach(my,t)
  if P.isLeader then return false end
  local lead=A.data(P.leaderKey)
  local order=lead and lead.talentOrder
  if not order or order.run~=A.run or order.who==P.myKey or A.distance(my,order.pos)>6 then return false end
  T.busy,T.cur,T.status=true,nil,"Talent sira "..order.who
  if t-(T.yieldAt or 0)<500 or A.distance(my,order.pos)>=3 then return true end
  local best,bestScore=nil,-999
  for i=0,7 do
    local p=P.offset(my,i)
    local tile=g_map.getTile(p)
    if tile and tile:isWalkable(false) and not P.Follow.isUnsafe(p)
      and P.dist(p,lead.pos)<=4 and P.dist(p,order.pos)>P.dist(my,order.pos) then
      local actor=A.data(order.who)
      local score=10*P.dist(p,order.pos)+P.dist(p,actor and actor.pos)-P.dist(p,lead.pos)
      if score>bestScore then best,bestScore=p,score end
    end
  end
  if best then
    T.yieldAt=t
    P.Follow.goTo(t,best,{steps=1,longWalk=false})
  end
  return true
end

local function dispatch()
  local lead=A.data(P.leaderKey)
  local order=lead and lead.talentOrder
  if not order or order.run~=A.run then assigned=nil;return end
  if order.who~=P.myKey then return false end
  if done[order.key] then return false end
  if assigned~=order.key then
    assigned=order.key
    T.startAt[assigned],T.skip[assigned],T.tries[assigned]=nil,nil,nil
    found(order.pos,"order")
  end
  return true
end

-- share with the others
P.on("beforeWrite", function(st)
  if T.provisional and now>=(T.untilAt or 0) then T.provisional=nil end
  st.talent={candidate=T.provisional,left=(T.total or 0)-(T.count or 0),area=T.area,zone=T.zone,busy=T.busy}
  local lead=A.data(P.leaderKey)
  local job=lead and lead.talentOrder
  st.talent.credit=job and done[job.key] and job.key or nil
  st.talent.result=P.store.talentResult
  st.talent.current=T.cur
  st.talent.reason=T.status
  st.talent.tries=T.cur and T.tries[T.cur] or nil
  local ht = {}
  for _, v in pairs(T.list) do
    if A.distance(v.pos,st.pos)<=24 then ht[#ht + 1] = v.pos end
  end
  st.ht = #ht > 0 and ht or nil
end)
P.on("peerState", function(_, s)
  if type(s.ht) == "table" and (not s.talent or not T.total or s.talent.zone==T.zone or A.distance(s.pos,P.me():getPosition())<=6) then
    for _, p in ipairs(s.ht) do
      if posOk(p) and A.distance(p,P.me():getPosition())<=25 then found(p, "party") end
    end
  end
end)

local function enabled()
  local c = P.ctl()
  return c.talent ~= false and c.mode ~= "stop"
end

local function drop(status)
  T.cur, T.busy, T.status = nil, false, status or ""
end

P.every("talent", 250, function(t)
  local me = P.me()
  local my = me and me:getPosition()
  if my and enabled() and not isInPz() and clearApproach(my,t) then return end
  local directed=dispatch()
  if not my or directed==false or not enabled() or (T.total and not T.remaining()) then
    return drop()
  end
  -- protection zone (teleport room, town): hidden talents are in hunting areas; never walk around in there
  if isInPz() then
    return drop()
  end
  -- the leader is played by hand: the bot never walks it (only the roamer does). Next to a talent it is used.
  local F = P.Follow
  local walkOk = true
  local lead
  if P.isLeader then
    walkOk = P.ctl().roam == true and not (F and F.lastKeyAt and t - F.lastKeyAt < (cfg.leaderIdleMs or 3000))
  else
    local a = P.memberInfo(P.leaderKey)
    lead = a and a.pos
  end
  local keep = (cfg.keepMin or 30) * 60000
  local best, bestKey
  for key, v in pairs(T.list) do
    if done[key] or t - v.at > keep then
      T.list[key] = nil
    elseif
      (not directed or key==assigned) and (P.isLeader or directed or not A.readyFight)
      and (T.skip[key] or 0) < t
      and v.pos.z == my.z
      and P.dist(my, v.pos) <= (directed and 10 or (walkOk and (cfg.range or 30) or 1))
      -- following comes first: only talents near the leader (it left through a portal / walked on -> follow)
      and (not lead or (lead.z == v.pos.z and P.dist(lead, v.pos) <= (cfg.leash or 12)))
    then
      if not best or P.dist(my, v.pos) < P.dist(my, best.pos) then
        best, bestKey = v, key
      end
    end
  end
  if not best then
    return drop()
  end
  if T.cur ~= bestKey then
    T.cur = bestKey
    T.startAt[bestKey] = t
  end
  T.busy = true
  T.status = "Hidden talent " .. bestKey
  if P.dist(my, best.pos) <= 1 then
    if t - (T.usedAt or -1e9) < math.max(cfg.useGapMs or 0,4300) then
      return
    end
    local tries = T.tries[bestKey] or 0
    if tries >= (cfg.maxTries or 8) then
      T.skip[bestKey], T.tries[bestKey] = t+300000, 0
      P.AI.note("talent", "onay yok " .. bestKey)
      return drop()
    end
    local tile = g_map.getTile(best.pos)
    local thing = tile and tile.getTopUseThing and tile:getTopUseThing()
    if thing and (not thing.isItem or thing:isItem()) and not (thing.isPickupable and thing:isPickupable()) and not (thing.isGround and thing:isGround()) then
      T.usedKey=bestKey
      A.note("talent","Dene "..bestKey)
      T.tries[bestKey], T.usedAt = tries + 1, t
      g_game.use(thing)
    elseif t-T.startAt[bestKey]>4000 then
      T.skip[bestKey],T.startAt[bestKey]=t+60000,nil;drop()
    end
    return
  end
  if t - T.startAt[bestKey] > (directed and 16000 or cfg.giveUpMs or 30000) then
    T.skip[bestKey], T.startAt[bestKey] = t + 300000, nil -- unreachable: try again in 5 min
    P.log("Hidden talent " .. bestKey .. ": cannot reach it", "talent:far:" .. bestKey, 0)
    return drop()
  end
  -- a free tile next to it (members stand around it too); none free -> as close as possible
  local spot, sd
  for dx = -1, 1 do
    for dy = -1, 1 do
      if dx ~= 0 or dy ~= 0 then
        local p = { x = best.pos.x + dx, y = best.pos.y + dy, z = best.pos.z }
        local tile = g_map.getTile(p)
        if tile and tile:isWalkable(false) and not F.isUnsafe(p) and (not sd or P.dist(my, p) < sd) then
          spot, sd = p, P.dist(my, p)
        end
      end
    end
  end
  if F and F.goTo then
    F.goTo(t, spot or best.pos, { precision = spot and 0 or 1 })
  end
end)
