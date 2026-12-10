-- NPC senkronu: lider bir NPC ile konusunca (hi, mission, yes, trade, bless...) takipciler ayni NPC'ye
-- gelir ve ayni cumleleri ayni sirayla soyler. Gorev al / teslim et ayni NPC olsa da sorun yok:
-- NPC her karaktere kendi asamasina gore cevap verir; takipcinin aldigi son cevap lider panelinde gorunur.
-- Kapat: lider panelinde "NPC senk" ya da ekrandaki NPC ikonu (ctl.npcSync).
local P = Party
local cfg = P.cfg.npc
local N = { status = "", busy = false }
P.Npc = N

-- MessageModes: gamelib/const.lua:243-284 (Say 1, NpcFrom 10, NpcTo 11, NpcFromStartBlock 51)
local SAY, NPC_FROM, NPC_TO, NPC_FROM_BLOCK = 1, 10, 11, 51
local GREET = { hi = true, hello = true, hail = true, hey = true, greetings = true, salutations = true }
-- Varsayilan kanalda NPC yanindayken atilan buyuler kopyalanmasin
local SPELL_PREFIX = { "exura", "exori", "exeta", "exevo", "exani", "exiva", "exana", "utani", "utevo", "utamo" }
local SPELL_PREFIX2 = { "utito", "utura", "utori", "utana", "adori", "adura", "adevo", "adana", "adito", "adeta" }

local function isGreeting(text)
  local w = text:lower():match("^%s*(%a+)")
  return w ~= nil and GREET[w] == true
end
local function looksLikeSpell(text)
  local w = text:lower():match("^%s*(%a+)") or ""
  for _, list in ipairs({ SPELL_PREFIX, SPELL_PREFIX2 }) do
    for _, sp in ipairs(list) do
      if w == sp then
        return true
      end
    end
  end
  return false
end

local function nearestNpc(pos, range, name)
  local best, bd
  for _, c in ipairs(g_map.getSpectators(pos, false)) do
    if c:isNpc() and (not name or c:getName() == name) then
      local d = P.dist(c:getPosition(), pos)
      if d <= range and (not bd or d < bd) then
        best, bd = c, d
      end
    end
  end
  return best
end

--------------------------------------------------------------------------
-- Lider: kendi NPC konusmasini kaydet (P.state.npc -> takipcilere senk)
--------------------------------------------------------------------------
local lastLineAt = -1e9
local lastRec = { t = "", at = -1e9 }
local function record(mode, text)
  if type(text) ~= "string" or text == "" then
    return
  end
  -- ayni satir iki yoldan gelirse (filtre + sunucu yansimasi) bir kez
  if lastRec.t == text and P.now() - lastRec.at < 1500 then
    return
  end
  local my = P.me():getPosition()
  local npc = my and nearestNpc(my, cfg.hearRange)
  if not npc then
    return
  end
  local s = P.state.npc
  local greet = isGreeting(text)
  -- 3 dk: uzun gorev metnini okurken konusma kopmasin
  local active = s and s.name == npc:getName() and P.now() - lastLineAt < 180000
  -- varsayilan kanal: selamlama ya da suren konusma; buyu degil
  if mode == SAY and not greet and (not active or looksLikeSpell(text)) then
    return
  end
  if greet or not active then
    s = {
      sid = os.time() * 100 + math.random(0, 99),
      name = npc:getName(),
      pos = P.copyPos(npc:getPosition()),
      lines = {},
    }
    P.state.npc = s
  end
  if #s.lines >= 20 then
    return
  end
  table.insert(s.lines, { m = mode, t = text, at = os.time() })
  lastLineAt = P.now()
  lastRec = { t = text, at = lastLineAt }
end

P.on("talk", function(name, _, mode, text)
  if not P.isLeader or name ~= P.myName then
    return
  end
  if mode == SAY or mode == NPC_TO then
    record(mode, text)
  end
end)

-- NPC sekmesine yazilan mesaj sunucudan GERI GELMEZ (TFS playerSpeakToNpc sadece NPC'ye iletir;
-- console.lua:859 sendMessage istemcide kendisi yazar) -> onTalk gormez. Konsol filtresiyle yakala
-- (filtre false doner: mesaj normal gonderilir). Yeniden yuklemede eski filtre kaldirilir.
if P.isLeader and type(modules) == "table" and type(modules.game_console) == "table" then
  local gc = modules.game_console
  if gc.addFilter and gc.getCurrentTab then
    if gc._partyNpcFilter and gc.removeFilter then
      pcall(gc.removeFilter, gc._partyNpcFilter)
    end
    local function filter(message)
      pcall(function()
        local tab = gc.getCurrentTab()
        if tab and tab.npcChat then
          record(NPC_TO, (tostring(message):gsub("^%s+", "")))
        end
      end)
      return false
    end
    gc._partyNpcFilter = filter
    gc.addFilter(filter)
  end
end

--------------------------------------------------------------------------
-- Takipci: liderin satirlarini sirayla soyle
--------------------------------------------------------------------------
local latest -- liderin son NPC oturumu
local doneSid, done = nil, 0
local job = { startAt = 0, sentAt = 0, replyAt = 0, reachFrom = 0 }

P.on("peerState", function(key, s)
  if P.isLeader or key ~= P.leaderKey or type(s.npc) ~= "table" then
    return
  end
  local n = s.npc
  if not n.sid or type(n.lines) ~= "table" or type(n.name) ~= "string" then
    return
  end
  if n.sid ~= doneSid then
    doneSid, done = n.sid, 0
    -- sirayla: 1. takipci hemen, 2. takipci staggerMs sonra... (eski NPC'ler tek kisiyle konusur)
    job = { startAt = P.now() + cfg.staggerMs * math.max(0, P.followerIndex - 1), sentAt = 0, replyAt = 0 }
  end
  latest = n
end)

P.on("talk", function(name, _, mode, text)
  if P.isLeader or not latest or name ~= latest.name then
    return
  end
  if mode == NPC_FROM or mode == NPC_FROM_BLOCK or mode == SAY then
    N.reply, N.replyAt, N.replyOs = tostring(text):sub(1, 80), P.now(), os.time()
    job.replyAt = P.now()
  end
end)

P.on("beforeWrite", function(st)
  st.npcr = (N.reply and os.time() - (N.replyOs or 0) < 60) and N.reply or nil
end)

local function finish(status)
  done = latest and #latest.lines or done
  N.busy, N.status = false, status
end

P.every("npc", 100, function(t)
  if P.isLeader or not latest or doneSid ~= latest.sid then
    return
  end
  local lines = latest.lines
  if done >= #lines then
    -- son cevabi bekle, sonra takibe don
    if N.busy and t - job.sentAt > cfg.replyWaitMs then
      N.busy = false
    end
    return
  end
  if not P.ctl().npcSync then
    return finish("NPC senk kapali")
  end
  local last = lines[#lines]
  if os.time() - (tonumber(last.at) or 0) > cfg.staleSec then
    return finish("") -- eski oturum (ornegin client yeni acildi): tekrar etme
  end
  local my = P.me():getPosition()
  local npc = my and nearestNpc(my, 9, latest.name)
  if not npc then
    return finish("NPC gorunmuyor: " .. latest.name)
  end
  N.busy = true
  local np = npc:getPosition()
  if np.z ~= my.z or P.dist(np, my) > cfg.range then
    if job.reachFrom == nil or job.reachFrom == 0 then
      job.reachFrom = t
    elseif t - job.reachFrom > cfg.reachMs then
      return finish("NPC'ye ulasilamadi")
    end
    N.status = "NPC'ye gidiyor: " .. latest.name
    if P.Follow and P.Follow.goTo then
      P.Follow.goTo(t, np, { precision = cfg.range })
    end
    return
  end
  if t < job.startAt then
    N.status = "NPC sirasi bekleniyor"
    return
  end
  -- onceki satira cevap geldi ya da bekleme doldu + en az gapMs
  if job.sentAt > 0 then
    local answered = job.replyAt >= job.sentAt
    if t - job.sentAt < cfg.gapMs or (not answered and t - job.sentAt < cfg.replyWaitMs) then
      return
    end
  end
  done = done + 1
  local line = lines[done]
  job.sentAt = t
  N.status = "NPC: " .. line.t
  if line.m == NPC_TO then
    NPC.say(line.t)
  else
    say(line.t)
  end
end)
