-- Only the leader checks the public release. All clients share one local directory.
local P=Party
local A=P.AI
local root=configDir.."/"
local base="https://raw.githubusercontent.com/Nihilstein/tibia-otcv8/main/eldervale-ai/"
local names={"start.lua","ai/combat.lua","ai/learn.lua","ai/panel.lua","ai/quest.lua","ai/route.lua",
 "ai/team.lua","ai/hash.lua","ai/update.lua","party/core.lua"}
for _,n in ipairs({"10_sync","20_party","30_follow","54_spelllist","55_book","56_identify",
 "57_bags","75_pickup","76_talent"}) do names[#names+1]="party/modules/"..n..".lua" end
local allowed={}
for _,s in ipairs(names) do allowed[s]=true end
local function read(name)
  if not g_resources.fileExists(root..name) then return nil end
  local ok,r=pcall(g_resources.readFileContents,root..name)
  if ok then return r end
end
local function get(name)
  local ok,r=pcall(json.decode,read(name) or "")
  if ok and type(r)=="table" then return r end
  return {}
end
local function put(name,data)
  local ok=pcall(g_resources.writeFileContents,root..name,data)
  return ok and read(name)==data
end
local path="party/release.json"
local localRelease=get(path)
local serial=tonumber(localRelease.serial) or 0
local function marker() return read("ai/stop.json") or "-" end
local function stopFlag()
  put("ai/stop.json",json.encode({boot=A.boot,at=now}))
end
A.stopUpdateResume=stopFlag
local resume=get("ai/resume.json")
local function modeOK(m) return m=="farm" or m=="auto" or m=="assist" end
local function validResume()
  return P.isLeader and serial>0 and resume.serial==serial and modeOK(resume.mode)
    and type(resume.at)=="number" and math.abs(os.time()-resume.at)<=25 and resume.guard==marker()
end
local bootAt=now
local reloadStarted=false
P.state.build=serial
P.state.update="yerel"
---@type {stage:string,started:number,files:table<string,string>,index:integer,meta?:table,raw?:string}|nil
local job=nil
local nextCheck=now+7000
local function report(s)
  P.state.update=s
  if A.note and s~="guncel" then A.note("surum",s) end
end
local function failed(s)
  job=nil
  A.updating=false
  nextCheck=now+120000
  report(s)
end
local function fetch(rel,cb)
  if not HTTP or not HTTP.get then return failed("HTTP kapali") end
  local active=job
  local ok=pcall(HTTP.get,base..rel.."?ev="..os.time(),function(body,err)
    if active~=job or reloadStarted then return end
    if err or type(body)~="string" or #body>160000 then return failed("GitHub: "..tostring(err or "yanit"):sub(1,68)) end
    local good,why=pcall(cb,body)
    if not good then failed("dosya hatasi "..tostring(why):sub(1,60)) end
  end)
  if not ok then failed("ag hatasi") end
end
local function check()
  if not P.isLeader or job or reloadStarted then return end
  if not A.sha or not load then return failed("dogrulama yok") end
  job={stage="list",started=now,files={},index=1}
  fetch("release.json",function(text)
    local meta=json.decode(text)
    if type(meta)~="table" or type(meta.serial)~="number" or meta.serial%1~=0 or type(meta.files)~="table" then
      return failed("manifest hatasi")
    end
    if meta.serial<=serial then job=nil;nextCheck=now+120000;report("guncel");return end
    for name,digest in pairs(meta.files) do
      if not allowed[name] or type(digest)~="string" or #digest~=64 or not digest:match("^%x+$") then
        return failed("izin disi dosya")
      end
    end
    for _,name in ipairs(names) do if not meta.files[name] then return failed("eksik surum") end end
    job.meta,job.raw,job.stage=meta,text,"files"
    report("indiriliyor")
  end)
end
A.checkUpdate=check
local function stage()
  local name=names[job.index]
  if not name then
    job.stage="wait";report("PZ bekleniyor");return
  end
  job.index=job.index+1
  local wanted=job.meta.files[name]
  if A.sha(read(name) or "")==wanted then return end
  job.stage="network"
  fetch("src/"..name,function(text)
    if #text<10 or A.sha(text)~=wanted or text:byte(1)==27 then return failed("SHA-256: "..name) end
    local ok,chunk=pcall(load,text)
    if not ok or type(chunk)~="function" then return failed("Lua: "..name) end
    job.files[name]=text
    job.stage="files"
  end)
end
local function install()
  if (get(path).serial or 0)~=serial then return failed("surum degisti") end
  local backup={}
  for name in pairs(job.files) do
    local data=read(name)
    if not data then return failed("yerel dosya yok") end
    backup[name]=data
  end
  local prior=read(path)
  if not put("party/previous.json",json.encode({base=prior,files=backup})) then return failed("yedeklenemedi") end
  local recon={serial=job.meta.serial,at=os.time(),guard=marker()}
  if A.active and A.allOnline and A.readyFight then recon.mode=A.mode end
  if not put("ai/resume.json",json.encode(recon)) then return failed("yenileme hatasi") end
  local function rollback()
    for name,data in pairs(backup) do put(name,data) end
    if prior then put(path,prior) end
    failed("geri alindi")
  end
  for name,data in pairs(job.files) do
    if not put(name,data) then return rollback() end
  end
  if not put(path,job.raw) then return rollback() end
  job=nil
  report("kuruldu")
end
local function canSwitch()
  if not A.allOnline or not isInPz() or P.me():isWalking() or P.me():isAutoWalking() or A.manual or A.checkingNeck then return false end
  for _,m in ipairs(P.members) do
    local s=A.data(m.key)
    if not s or not s.pz or not s.alive or s.locked or s.fighting or s.npcBusy or (s.hp or 0)<85 then return false end
  end
  return not (A.fighting or A.busy or A.scan or g_game.getAttackingCreature())
end
P.on("beforeWrite",function(s)
  s.fighting=A.fighting==true
  s.npcBusy=A.busy==true
end)
local lastPoll=-1e9
P.every("ai.release",250,function(t)
  if not A.ready or reloadStarted then return end
  if t-lastPoll>=750 then
    lastPoll=t
    local disk=get(path)
    if type(disk.serial)=="number" and disk.serial>serial then
      if not isInPz() or A.fighting or P.me():isDead() then return end
      reloadStarted=true
      reload()
      return
    end
  end
  if not P.isLeader then return end
  if validResume() and t-bootAt>1000 and A.allOnline and not A.active and not P.state.order then
    for _,m in ipairs(P.members) do
      local s=A.data(m.key)
      if not s or s.build~=serial or s.alive~=true then return end
    end
    local mode=resume.mode
    resume={}
    if put("ai/resume.json","{}") then A.begin(mode) end
  end
  if job then
    if t-job.started>180000 then return failed("zaman asimi") end
    if job.stage=="files" then stage()
    elseif job.stage=="wait" then
      if canSwitch() then
        job.safeAt=job.safeAt or t
        if t-job.safeAt>=1800 then A.updating=true;install() end
      else job.safeAt=nil end
    end
  elseif t>=nextCheck and A.c.autoUpdate~=false then check() end
end)
if P.isLeader then addButton("evUpdate","GitHub kontrol et",check) end
