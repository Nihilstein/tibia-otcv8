-- Senkron: ayni PC -> dosya (gecikmesiz). Dosya calismazsa BotServer yedegi.
local P = Party
local cfg = P.cfg.sync
local S = { transport = "baslatiliyor", seq = 0 }
P.Sync = S

local dir = P.dir .. "/" .. cfg.dirName
if not g_resources.directoryExists(dir) then
  g_resources.makeDir(dir)
end
local function fileOf(key)
  return dir .. "/" .. (key:gsub("[^%w]", "_")) .. ".json"
end

local lastBody, lastWrite, lastPayload = nil, 0, nil
local startAt = P.now()

function S.ingest(key, data, via)
  if key == P.myKey or not P.byKey[key] or type(data) ~= "table" or type(data.s) ~= "table" then
    return
  end
  local p = P.peers[key]
  if not p then
    p = { key = key, seq = -1, at = 0 }
    P.peers[key] = p
  end
  if data.seq ~= p.seq then
    p.seq, p.s, p.at, p.via = data.seq, data.s, P.now(), via
    P.emit("peerState", key, p.s)
  end
end

-- Kendi durumunu topla + dosyaya yaz
P.every("sync.write", cfg.writeInterval, function(t)
  local me = P.me()
  local st = P.state
  st.n = P.myName
  st.id = me:getId()
  st.pos = P.copyPos(me:getPosition())
  st.dir = me:getDirection()
  st.hp = P.hpPercent(me)
  st.mp = P.manaPercent()
  P.emit("beforeWrite", st)
  local body = json.encode(st)
  if body == lastBody and t - lastWrite < cfg.heartbeat then
    return
  end
  lastBody, lastWrite = body, t
  S.seq = S.seq + 1
  lastPayload = '{"seq":' .. S.seq .. ',"wt":' .. os.time() .. ',"s":' .. body .. "}"
  g_resources.writeFileContents(fileOf(P.myKey), lastPayload)
end)

-- Digerlerinin dosyalarini oku
P.every("sync.read", cfg.writeInterval, function()
  local now = os.time()
  for _, m in ipairs(P.members) do
    if m.key ~= P.myKey then
      local f = fileOf(m.key)
      if g_resources.fileExists(f) then
        local ok, data = pcall(function()
          return json.decode(g_resources.readFileContents(f))
        end)
        -- yarim yazilmis dosya -> decode hatasi -> sonraki turda tekrar
        if ok and type(data) == "table" and tonumber(data.wt) and math.abs(now - data.wt) <= cfg.staleSeconds then
          S.ingest(m.key, data, "file")
        end
      end
    end
  end
end)

-- BotServer yedegi: 6 sn icinde hic dosya eşi gorulmezse
P.every("sync.botserver", 100, function(t)
  local fileAlive = false
  for _, p in pairs(P.peers) do
    if p.via == "file" and t - p.at < 5000 then
      fileAlive = true
    end
  end
  if fileAlive then
    S.transport = "dosya"
    return
  end
  if t - startAt < 6000 then
    return
  end
  if not cfg.botServerFallback or type(BotServer) ~= "table" then
    S.transport = "YOK"
    return
  end
  S.transport = "botserver"
  if not BotServer._websocket then
    if t - (S.initAt or -10000) > 5000 then
      S.initAt = t
      pcall(BotServer.init, P.myName, cfg.botServerChannel)
    end
    return
  end
  if not S.listening then
    S.listening = true
    BotServer.listen("party5", function(name, msg)
      S.ingest(P.key(name), msg, "botserver")
    end)
  end
  if lastPayload and S.sentSeq ~= S.seq and t - (S.sentAt or 0) >= cfg.botServerInterval then
    S.sentAt, S.sentSeq = t, S.seq
    BotServer.send("party5", { seq = S.seq, s = P.state })
  end
end)
