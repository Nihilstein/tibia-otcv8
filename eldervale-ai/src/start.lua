-- EldervaleAI. A separate game_bot profile, with a versioned GitHub updater.
Party = {dir=configDir.."/party"}
InventorySlotBack = InventorySlotBack or SlotBack or 3
dofile("party/core.lua")
local P=Party
if not P.ready or not P.isMember then
  addLabel("evNo","EldervaleAI / Pasif")
  warn("Bu karakter takimda yok. party/config.json dosyasini kontrol et.")
  return
end
local A={c=P.cfg.ai, mode="stop", boot=tostring(os.time()).."-"..tostring(now).."-"..P.myKey,
         seq=0, msg="Bekliyor", status="DURDU", seen={}, here={}, ready=false}
P.AI=A
P.state.boot=A.boot
P.state.ctl=nil
P.store.ctl=nil
local seed={}
if g_resources.fileExists(configDir.."/ai/seed.json") then
  local ok,data=pcall(function() return json.decode(g_resources.readFileContents(configDir.."/ai/seed.json")) end)
  if ok and type(data)=="table" then seed=data end
end
A.c.regroupAfterMs=A.c.regroupAfterMs or 2200
if A.c.tankAutoTarget==nil then A.c.tankAutoTarget=true end
P.store.routes=P.store.routes or seed.routes or {}
P.store.unsafe=P.store.unsafe or {}
for _,r in ipairs(P.store.routes) do if r.enter then P.store.unsafe[P.posKey(r.enter)]=true end end
P.store.seenItems=P.store.seenItems or {}
P.store.seenItems["3157"]=true
for _,r in ipairs(P.store.routes) do r.badUntil=nil end
local function part(name) dofile("party/modules/"..name..".lua") end
part("10_sync")
dofile("ai/team.lua")
-- Jobs with side effects are only enabled after the Tank starts a session.
local every=P.every
P.every=function(name,interval,fn)
  every(name,interval,function(t)
    if not A.active or not A.ready or P.me():isDead() then return end
    if name=="follow" and (not A.allOnline or A.holdFollow or A.claiming or A.switching) then return end
    if name=="talent" and (A.mode~="auto" or not A.groupOK or A.updating or A.busy or A.manual or A.claiming or A.switching or ((A.fighting or (P.Pickup and P.Pickup.target)) and not P.Talent.priority())) then
      if P.Talent then P.Talent.busy=false end
      return
    end
    if name=="pickup" and not A.canLoot() then
      if P.Pickup then P.Pickup.busy,P.Pickup.target=false,nil end
      return
    end
    fn(t)
  end)
end
part("20_party")
part("30_follow")
part("54_spelllist")
part("55_book")
local B=P.Book
-- Stored monotonic clock values are invalid after restarting the game.
for _,e in pairs(B.book) do
  e.absentAt,e.absentN=nil,nil
  e._last,e.needMana,e.noneUntil,e.goodAt,e.okAt=nil,nil,nil,nil,nil
end
if not P.store.seeded then
  for key,learned in pairs(seed[P.myKey] or {}) do
    local entry=B.book[key]
    if entry then for k,v in pairs(learned) do entry[k]=v end end
  end
  P.store.seeded=true
end
part("56_identify")
part("57_bags")
part("75_pickup")
part("76_talent")
P.every=every
dofile("ai/combat.lua")
dofile("ai/learn.lua")
dofile("ai/quest.lua")
dofile("ai/route.lua")
dofile("ai/panel.lua")
dofile("ai/hash.lua")
dofile("ai/update.lua")
A.ready=true
info("EldervaleAI / "..P.myName.." / "..P.role)
