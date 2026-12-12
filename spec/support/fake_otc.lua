-- Sahte OTCv8 bot sandbox'i + basit dunya + SAHTE SAAT.
-- Gercek bot dosyalarini (bot/) gecici bir /bot/<cfg>/ klasorune kopyalar, her client icin ayri
-- sandbox (context) kurar; dosya senkronu gercek dosya sistemiyle calisir.
--   local W = require("spec.support.fake_otc").new()
--   local tank = W:client("Tank", {x=50,y=50,z=7}); W:bootAll(); W:run(2000)
local dkjson = require("dkjson")

local M = {}

local DIRS = { [0] = { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 } }
local function pk(p)
  return p.x .. "," .. p.y .. "," .. p.z
end
local function off(p, d)
  return { x = p.x + DIRS[d][1], y = p.y + DIRS[d][2], z = p.z }
end
local function dist(a, b)
  return math.max(math.abs(a.x - b.x), math.abs(a.y - b.y))
end
M.dist, M.pk = dist, pk

local ROOT = os.getenv("OTC_ROOT") or "."

function M.new(opts)
  opts = opts or {}
  local W = {
    now = opts.start or 100000,
    blocked = {},
    stairs = {}, -- merdiven/delik: minimap 210 + pathable degil
    portals = {}, -- portal/forcefield: minimap rengi YOK + pathable degil
    creatures = {},
    nextId = 1000,
    clients = {},
    failures = {},
    logs = {},
    http = {}, -- bekleyen HTTP.get istekleri
    httpLog = {}, -- istenen url'ler (sorgu haric)
    httpDelay = 100,
    later = {},
    seen = {}, -- minimapte gorulmus kareler
    items = {}, -- items[pk] = { id, ... } yerdeki esyalar
    picked = {},
    nocolor = {},
    -- sahte sunucu buyuleri: spellDb[kelime] = { id, grp, cd, gcd, mana, lvl, kind = "tek"|"alan"|"heal",
    --   dmg, heal, learn = true (ogrenilmesi gerek; cl.learned[kelime]) }; runeDb[itemId] = { grp, gcd, kind, dmg, heal }
    spellDb = nil,
    runeDb = {},
    refuseAttack = {}, -- creature -> true: saldiri hemen iptal
    itemNames = {}, -- esya id -> look adi ("a mana rune")
    multiUse = {}, -- esya id -> true (runeDb disinda "kullan ... ile" esyalari)
    pzTiles = {}, -- koruma alani kareleri (pk -> true): saldiri reddedilir, isInPz
    spellList = nil, -- "!spells" metin penceresi
    casts = {}, -- { by, w, at }
    cdPackets = true, -- sunucu bekleme bildirimi gonderir
    remoteUrl = "https://raw.githubusercontent.com/Nihilstein/tibia-otcv8/main/bot/",
  }
  W.tmp = os.tmpname()
  os.remove(W.tmp)
  os.execute("mkdir -p " .. W.tmp .. "/bot/cfg && cp -r " .. ROOT .. "/bot/. " .. W.tmp .. "/bot/cfg/")
  os.execute("rm -rf " .. W.tmp .. "/bot/cfg/party/sync " .. W.tmp .. "/bot/cfg/party/config.json")
  if opts.config then
    os.execute("mkdir -p " .. W.tmp .. "/bot/cfg/party")
    local f = assert(io.open(W.tmp .. "/bot/cfg/party/config.json", "w"))
    f:write(type(opts.config) == "string" and opts.config or dkjson.encode(opts.config))
    f:close()
  end

  ------------------------------------------------------------ dunya
  local function creatureAt(p)
    for _, c in pairs(W.creatures) do
      if not c.dead and c.pos.x == p.x and c.pos.y == p.y and c.pos.z == p.z then
        return c
      end
    end
  end
  local function walkable(p)
    return p.x > 0 and p.y > 0 and p.x < 200 and p.y < 200 and not W.blocked[pk(p)]
  end
  W.creatureAt, W.walkable = creatureAt, walkable

  local Creature = {}
  Creature.__index = Creature
  function W:creature(name, pos, kind)
    self.nextId = self.nextId + 1
    local c = setmetatable({
      id = self.nextId,
      name = name,
      pos = pos,
      dir = 2,
      hp = 100,
      kind = kind or "monster",
      shield = 0,
      mana = 1000,
      maxMana = 1000,
      level = 500,
      queue = {},
      stepEnd = 0,
    }, Creature)
    self.creatures[c.id] = c
    return c
  end
  function Creature:isCreature()
    return true
  end
  function Creature:getId()
    return self.id
  end
  function Creature:getName()
    return self.name
  end
  function Creature:getPosition()
    return { x = self.pos.x, y = self.pos.y, z = self.pos.z }
  end
  function Creature:getDirection()
    return self.dir
  end
  function Creature:isPlayer()
    return self.kind == "player"
  end
  function Creature:isNpc()
    return self.kind == "npc"
  end
  function Creature:isMonster()
    return self.kind == "monster"
  end
  -- sirt cantasi (slot 3): sahibi client'in cantasi
  function Creature:getInventoryItem(slot)
    local cl = self.cl
    if slot ~= 3 or not cl or cl.noBag then
      return nil
    end
    return cl.bagItem
  end
  function Creature:isDead()
    return self.dead == true
  end
  function Creature:isRemoved()
    return self.dead == true
  end
  function Creature:getHealthPercent()
    return self.hp
  end
  function Creature:getHealth()
    return self.hp
  end
  function Creature:getMaxHealth()
    return 100
  end
  function Creature:getMana()
    return self.mana
  end
  function Creature:getMaxMana()
    return self.maxMana
  end
  function Creature:getLevel()
    return self.level
  end
  function Creature:getMagicLevel()
    return self.ml or 0
  end
  function Creature:getVocation()
    return self.voc or 0
  end
  function Creature:getShield()
    return self.shield
  end
  function Creature:isWalking()
    return W.now < self.stepEnd
  end
  function Creature:isAutoWalking()
    return #self.queue > 0
  end
  function Creature:stopAutoWalk()
    self.queue = {}
  end

  function W:fire(cl, name, ...)
    for _, fn in ipairs(cl.cb[name] or {}) do
      local ok, err = pcall(fn, ...)
      if not ok then
        table.insert(self.failures, cl.name .. " callback " .. name .. ": " .. tostring(err))
      end
    end
  end
  function W:fireAll(name, ...)
    for _, cl in ipairs(self.clients) do
      self:fire(cl, name, ...)
    end
  end

  -- adim at; herkese bildir (merdiven: hedef kata isinlar)
  function W:step(c, d)
    local np = off(c.pos, d)
    if d <= 3 then
      c.dir = d -- engellense de doner
    end
    if not walkable(np) or creatureAt(np) then
      return false
    end
    c.dir = d -- OTC creature.cpp:336 setDirection(m_lastStepDirection): capraz adimda da
    local old = c.pos
    -- merdiven: kat degisimi dogrudan komsu kareden (TFS floorChange); portal: once karesine adim, sonra isinlanma
    local st = self.stairs[pk(np)]
    if st then
      np = { x = st.x, y = st.y, z = st.z }
    end
    c.pos, c.lastWalkDir, c.stepEnd = np, d, self.now + 200
    if c.kind == "player" and self.items[pk(np)] then
      self.items[pk(np)] = nil -- Eldervale Box/Orb: ustune basinca alinir
      table.insert(self.picked, { by = c.name, at = pk(np) })
    end
    self:moved(c, old)
    local tp = self.portals[pk(np)]
    if tp then
      c.teleportAt, c.teleportTo = self.now + 10, { x = tp.x, y = tp.y, z = tp.z }
    end
    return true
  end
  function W:reveal(p)
    for dx = -8, 8 do
      for dy = -6, 6 do
        self.seen[p.x + dx .. "," .. p.y + dy .. "," .. p.z] = true
      end
    end
  end
  function W:moved(c, old)
    if c.kind == "player" then
      self:reveal(c.pos)
    end
    for _, cl in ipairs(self.clients) do
      if cl.player == c then
        self:fire(cl, "onPlayerPositionChange", c:getPosition(), old)
      end
      self:fire(cl, "onCreaturePositionChange", c, c:getPosition(), old)
    end
  end

  -- BFS yol bulma (8 yon), findPath parametrelerinin bir kismi
  local function bfs(from, to, maxDist, params)
    params = params or {}
    local prec = params.precision or 0
    local function goal(p)
      return p.z == to.z and dist(p, to) <= prec and (prec > 0 or (p.x == to.x and p.y == to.y))
    end
    local q, head, prev = { from }, 1, { [pk(from)] = false }
    while q[head] do
      local p = q[head]
      head = head + 1
      if goal(p) and head > 2 then
        local dirs, k = {}, pk(p)
        while prev[k] do
          table.insert(dirs, 1, prev[k].d)
          k = prev[k].k
        end
        return dirs
      end
      for d = 0, 7 do
        local np = off(p, d)
        local k = pk(np)
        if
          prev[k] == nil
          and dist(np, from) <= maxDist
          and walkable(np)
          -- map.cpp findEveryPath: merdiven (renk 210-213) ignoreStairs yoksa, pathable olmayan
          -- ignoreNonPathable yoksa yasak; hedef karenin kendisi haric
          and not (W.stairs[k] and not params.ignoreStairs and k ~= pk(to))
          and not ((W.stairs[k] or W.portals[k] or (W.itemNotPathable and W.items[k])) and not params.ignoreNonPathable and k ~= pk(
            to
          ))
          and (params.ignoreCreatures or not creatureAt(np) or (goal(np) and prec > 0))
        then
          prev[k] = { k = pk(p), d = d }
          table.insert(q, np)
        end
      end
    end
    return nil
  end

  ------------------------------------------------------------ client sandbox
  function W:client(name, pos, o)
    o = o or {}
    local cl = { name = name, cb = {}, macros = {}, said = {}, attacked = nil, chase = 1, autowalks = 0 }
    cl.player = self:creature(name, pos, "player")
    cl.player.cl = cl
    cl.bagItem = {
      isBag = true,
      getId = function()
        return 2854
      end,
      isContainer = function()
        return true
      end,
    }
    self:reveal(pos)
    -- LocalPlayer:autoWalk(hedef): istemcinin uzun yol aramasi (gercekte minimap, 127 adimlik parcalar)
    cl.longWalks = 0
    cl.player.autoWalk = function(c, dest)
      local dirs = bfs(c.pos, dest, 400, { ignoreCreatures = true, precision = 1 })
      if not dirs then
        return false
      end
      c.queue = {}
      for i, d in ipairs(dirs) do
        c.queue[i] = d
      end
      cl.longWalks = cl.longWalks + 1
      return true
    end
    cl.loggedIn = o.loggedIn ~= false
    local ctx = {}
    cl.ctx = ctx
    for _, k in ipairs({
      "pairs",
      "ipairs",
      "tostring",
      "tonumber",
      "type",
      "pcall",
      "setmetatable",
      "assert",
      "error", -- asagida logger ile ezilir (context.error)
    }) do
      ctx[k] = _G[k]
    end
    ctx.math, ctx.table, ctx.string, ctx.bit = math, table, string, rawget(_G, "bit")
    ctx.os = {
      time = function()
        return math.floor(W.now / 1000)
      end,
      clock = os.clock,
      date = os.date,
      difftime = os.difftime,
    }
    ctx.print = function() end
    ctx.info = function(t)
      table.insert(W.logs, name .. " INFO " .. t)
    end
    ctx.warn = function(t)
      table.insert(W.logs, name .. " WARN " .. t)
      if not o.allowWarn then
        table.insert(W.failures, name .. " WARN " .. t)
      end
    end
    ctx.error = function(t)
      table.insert(W.failures, name .. " ERROR " .. tostring(t))
    end
    ctx.json = {
      encode = function(v, i)
        return dkjson.encode(v, { indent = i ~= nil })
      end,
      decode = function(s)
        local v, _, err = dkjson.decode(s)
        if err then
          error(err)
        end
        return v
      end,
    }
    ctx.configDir = "/bot/cfg"
    ctx.storage = o.storage or { _macros = {} }
    ctx.player = cl.player
    ctx.now = W.now
    local function fsPath(p)
      return W.tmp .. p
    end
    ctx.g_resources = {
      fileExists = function(p)
        local f = io.open(fsPath(p))
        if f then
          f:close()
          return true
        end
        return false
      end,
      directoryExists = function(p)
        local r = os.execute("test -d '" .. fsPath(p) .. "'")
        return r == 0 or r == true
      end,
      makeDir = function(p)
        os.execute("mkdir -p '" .. fsPath(p) .. "'")
        return true
      end,
      readFileContents = function(p)
        local f = assert(io.open(fsPath(p)))
        local s = f:read("*a")
        f:close()
        return s
      end,
      writeFileContents = function(p, s)
        local f = assert(io.open(fsPath(p), "w"))
        f:write(s)
        f:close()
        return true
      end,
      deleteFile = function(p)
        return os.remove(fsPath(p)) ~= nil
      end,
      listDirectoryFiles = function(p)
        local r, h = {}, io.popen("ls '" .. fsPath(p) .. "' 2>/dev/null")
        for l in h:lines() do
          table.insert(r, l)
        end
        h:close()
        return r
      end,
    }
    -- g_clock sandbox'ta YOK (executor.lua:115-128); zaman icin `now` kullanilir
    cl.groupCd = {}
    -- konsol: kullanici yazar (cl.type): filtreler (console.lua:859 sendMessage), sonra sekmeye gore gonder
    cl.consoleFilters, cl.tab = {}, { npcChat = false }
    cl.type = function(text, npcTab)
      cl.tab = { npcChat = npcTab == true }
      for _, f in ipairs(cl.consoleFilters) do
        if f(text) then
          return
        end
      end
      if npcTab then
        ctx.NPC.say(text)
      else
        ctx.say(text)
      end
    end
    ctx.modules = {
      game_playerdeath = {
        reset = function()
          cl.deathWindowClosed = (cl.deathWindowClosed or 0) + 1
        end,
      },
      -- olum penceresi "Ok": ayni karakterle yeniden gir -> W.temple'da dogar
      client_entergame = {
        CharacterList = {
          doLogin = function()
            cl.relogs = (cl.relogs or 0) + 1
            if not cl.loggedIn then
              -- cevrimdisiydi: yeniden giris -> onGameStart -> bot yeniden yuklenir
              cl.loggedIn = true
              table.insert(W.later, {
                at = W.now + 200,
                fn = function()
                  W:boot(cl)
                end,
              })
            end
            local old = cl.player.pos
            if W.temple then
              cl.player.pos = { x = W.temple.x, y = W.temple.y, z = W.temple.z }
            end
            cl.player.hp, cl.player.queue = 100, {}
            W:moved(cl.player, old)
          end,
        },
      },
      game_console = {
        addFilter = function(f)
          table.insert(cl.consoleFilters, f)
        end,
        removeFilter = function(f)
          for i, x in ipairs(cl.consoleFilters) do
            if x == f then
              table.remove(cl.consoleFilters, i)
              return
            end
          end
        end,
        getCurrentTab = function()
          return cl.tab
        end,
      },
      -- modul ortami global ortama acilir: scheduleEvent bot temizlense de calisir
      game_bot = {
        scheduleEvent = function(fn, ms)
          cl.globalEvents = (cl.globalEvents or 0) + 1
          table.insert(W.later, { at = W.now + (ms or 0), fn = fn })
        end,
      },
      game_cooldown = {
        isGroupCooldownIconActive = function(g)
          return (cl.groupCd[g] or 0) > W.now
        end,
      },
    }
    ctx.g_game = {
      getLocalPlayer = function()
        return cl.loggedIn and cl.player or nil
      end,
      isOnline = function()
        return cl.loggedIn
      end,
      getAttackingCreature = function()
        return cl.attacked
      end,
      attack = function(c)
        if c and W.refuseAttack[c] then
          cl.attacked = nil -- sunucu hedefi hemen iptal eder (gorus yok vb.)
          return
        end
        if c and W.pzTiles[pk(cl.player.pos)] then
          W:fire(cl, "onTextMessage", 17, "You may not attack a person while you are in a protection zone.")
          cl.attacked = nil
          return
        end
        if cl.attacked ~= c then
          cl.attackAt = W.now
        end
        cl.attacked = c
      end,
      cancelAttack = function()
        cl.attacked = nil
      end,
      partyInvite = function(id)
        local c = W.creatures[id]
        if c then
          c.invitedBy = cl.player
        end
      end,
      partyJoin = function(id)
        cl.player.shield = 3
        local l = W.creatures[id]
        if l.shield == 0 then
          l.shield = 4
        end
      end,
      partyShareExperience = function()
        cl.player.shield = 6
      end,
      getChaseMode = function()
        return cl.chase
      end,
      setChaseMode = function(m)
        cl.chase = m
      end,
      autoWalk = function(dirs)
        -- game.cpp Game::autoWalk: GameNewWalking yoksa (8.6) 127 adimdan uzun yol reddedilir
        if #dirs > 127 then
          cl.tooLong = (cl.tooLong or 0) + 1
          return
        end
        cl.player.queue = {}
        for i, d in ipairs(dirs) do
          cl.player.queue[i] = d
        end
        -- W.autoWalkLatency: 8.6 autoWalk on-yurume yapmaz; ilk adim sunucu cevabini bekler (ping)
        cl.player.queueAt = W.now + (W.autoWalkLatency or 0)
        cl.autowalks = cl.autowalks + 1
      end,
      stop = function()
        cl.player.queue = {}
      end,
      use = function() end,
      useWith = function(item, target)
        if item and item.runeId then
          cl.castRune(item.runeId, target)
        end
      end,
      turn = function(d)
        cl.player.dir = d
        cl.turns = (cl.turns or 0) + 1
      end,
      getLastWalkDir = function()
        return cl.player.lastWalkDir
      end,
    }
    -- bu clientin gozunden creature: lider beni davet ettiyse kalkani 1 (WhiteYellow) gorunur
    local function viewOf(c)
      if cl.player.invitedBy == c and cl.player.shield == 0 then
        return setmetatable({
          getShield = function()
            return 1
          end,
        }, {
          __index = function(_, k)
            return function(_, ...)
              return c[k](c, ...)
            end
          end,
        })
      end
      return c
    end
    ctx.g_map = {
      getTile = function(p)
        return {
          isWalkable = function(_, ignoreCreatures)
            return walkable(p) and (ignoreCreatures or not creatureAt(p))
          end,
          isPathable = function()
            -- W.itemNotPathable: Box/Orb karesi "pathable" degil (Eldervale'de oyle gorunuyor: yanina kadar gelip duruyordu)
            return not (W.stairs[pk(p)] or W.portals[pk(p)] or (W.itemNotPathable and W.items[pk(p)]))
          end,
          getCreatures = function()
            local c = creatureAt(p)
            return c and { c } or {}
          end,
          hasCreature = function()
            return creatureAt(p) ~= nil
          end,
          getTopUseThing = function()
            return nil
          end,
          getItems = function()
            local r = {}
            for _, id in ipairs(W.items[pk(p)] or {}) do
              table.insert(r, {
                getId = function()
                  return id
                end,
              })
            end
            return r
          end,
          getGround = function()
            return nil
          end,
        }
      end,
      getCreatureById = function(id)
        local c = W.creatures[id]
        return c and viewOf(c)
      end,
      getSpectators = function(p)
        local r = {}
        for _, c in pairs(W.creatures) do
          if c.pos.z == p.z and dist(c.pos, p) <= 8 then
            table.insert(r, c)
          end
        end
        return r
      end,
      -- minimap: gorulen kare renkli (yurunur 121, duvar 186). Gorulmeyen kare 255 (minimap.h:46 MinimapTile
      -- varsayilan color(255)); renksiz zemin de 255 (tile.cpp:472) -> W.nocolor
      isSightClear = function()
        return true
      end,
      getMinimapColor = function(p)
        if W.stairs[pk(p)] then
          return 210
        end
        if not W.seen[pk(p)] or W.nocolor[pk(p)] then
          return 255
        end
        if W.pzTiles[pk(p)] then
          return 86 -- spawn platformu (tas): ayri renk
        end
        return walkable(p) and 121 or 186
      end,
      -- map.cpp isWalkable: ekran disinda sadece minimap NotPathable bayragi -> duvar da "true"
      -- olabilir (en kotu durum). W.strictOffscreen = false ise eski davranis.
      isWalkable = function(p, ignoreCreatures)
        if not W.seen[pk(p)] then
          return true
        end
        if dist(p, cl.player.pos) > 8 and W.strictOffscreen ~= false then
          return true
        end
        return walkable(p) and (ignoreCreatures or not creatureAt(p))
      end,
    }
    ctx.findPath = function(a, b, m, prm)
      return bfs(a, b, m, prm)
    end
    ctx.InventorySlotBack = 3
    local function mkItem(id)
      return {
        runeId = id,
        getId = function()
          return id
        end,
        getCount = function()
          return cl.inv[id]
        end,
        isMultiUse = function()
          return W.runeDb[id] ~= nil or W.multiUse[id] == true
        end,
        isContainer = function()
          return false
        end,
      }
    end
    ctx.findItem = function(id)
      if (cl.inv[id] or 0) > 0 and not cl.bagClosed then
        return mkItem(id)
      end
      return nil
    end
    -- acik canta: cl.inv'deki esyalar (id sirasiyla)
    ctx.getContainers = function()
      local items, ids = {}, {}
      for id, n in pairs(cl.inv) do
        if n > 0 and not cl.bagClosed then
          table.insert(ids, id)
        end
      end
      table.sort(ids)
      for _, id in ipairs(ids) do
        table.insert(items, mkItem(id))
      end
      if cl.bagClosed then
        return {}
      end
      return {
        [0] = {
          getItems = function()
            return items
          end,
          getContainerItem = function()
            return cl.bagItem
          end,
        },
      }
    end
    -- canta ac/kapat (tek canta modeli: hepsi birlikte)
    ctx.g_game.open = function(item)
      if item and item.isBag then
        cl.bagClosed = false
        cl.bagOpens = (cl.bagOpens or 0) + 1
      end
      return 1
    end
    ctx.g_game.close = function()
      cl.bagClosed = true
    end
    ctx.g_game.getContainers = ctx.getContainers
    -- hotkey kullanimi (konum 0xFFFF): canta kapali olsa da sunucu bulur; yoksa "Sorry, not possible."
    ctx.g_game.useInventoryItemWith = function(id, target)
      cl.hotkeyUses = (cl.hotkeyUses or 0) + 1
      if (cl.inv[id] or 0) > 0 and W.runeDb[id] then
        cl.castRune(id, target)
      else
        W:fire(cl, "onTextMessage", 17, "Sorry, not possible.")
      end
    end
    -- look: sunucu 100 ms sonra "You see ..." (MessageInfoDescription) yollar
    ctx.g_game.look = function(thing)
      local id = thing and thing.getId and thing.getId()
      local seen = id and W.itemNames[id] or "a strange object"
      cl.looks = (cl.looks or 0) + 1
      table.insert(W.later, {
        at = W.now + 100,
        fn = function()
          W:fire(cl, "onTextMessage", 22, "You see " .. seen .. ".\nIt weighs 0.50 oz.")
        end,
      })
    end
    ctx.getPlayerByName = function(n)
      for _, c in pairs(W.creatures) do
        if c.kind == "player" and c.name:lower() == n:lower() and c.pos.z == cl.player.pos.z then
          return viewOf(c)
        end
      end
    end
    ctx.walk = function(d)
      if not cl.player:isWalking() then
        cl.player.queue = {}
        W:step(cl.player, d)
      end
    end
    -- sunucu kendi sozunu geri yollar (onTalk); 3 kare icindeki NPC 300 ms sonra cevap verir
    cl.spellCd, cl.learned, cl.inv = {}, {}, {}
    local function fail(msg)
      W:fire(cl, "onTextMessage", 17, msg)
    end
    local function hit(c, dmg)
      c.hp = c.hp - (dmg or 0)
      W:fireAll("onCreatureHealthPercentChange", c, c.hp)
      if c.hp <= 0 then
        c.dead = true
        for _, other in ipairs(W.clients) do
          if other.attacked == c then
            other.attacked = nil
          end
        end
      end
    end
    -- buyu/rune etkisi (sunucu): bekleme kontrol, mana, bildirimler, mermi, hasar/heal
    local function cast(key, sp, target)
      local p = cl.player
      local gkey = "g" .. (sp.grp or 0)
      if (cl.spellCd[key] or 0) > W.now or (cl.spellCd[gkey] or 0) > W.now then
        fail("You are exhausted.")
        return false
      end
      -- p.realMana: sunucudaki gercek mana (istemciye 0-100 yuzde gidiyorsa)
      if sp.mana and (p.realMana or p.mana) < sp.mana then
        fail("You do not have enough mana.")
        return false
      end
      if sp.onlyVoc and p.voc ~= sp.onlyVoc then
        fail("This potion can only be consumed by knights of level 80 or higher.")
        return false
      end
      if sp.kind == "tek" and (not target or target.dead) then
        fail("You can only use it on creatures.")
        return false
      end
      if sp.mana and sp.mana > 0 and not p.realMana then
        local old = p.mana
        p.mana = p.mana - sp.mana
        W:fire(cl, "onManaChange", p, p.mana, p.maxMana, old, p.maxMana)
      end
      cl.spellCd[key] = W.now + (sp.cd or 0)
      cl.spellCd[gkey] = W.now + (sp.gcd or 2000)
      if W.cdPackets and not sp.nocd then
        if sp.id then
          W:fire(cl, "onSpellCooldown", sp.id, sp.cd or 0)
        end
        W:fire(cl, "onGroupSpellCooldown", sp.grp or 1, sp.gcd or 2000)
      end
      table.insert(W.casts, { by = cl.name, w = key, at = W.now })
      -- mermi: tek hedef (yakin dovus vurusu haric: missile = false), alan rune (missile = true)
      if (sp.kind == "tek" and sp.missile ~= false) or (sp.kind == "alan" and target and sp.missile) then
        local src = { x = p.pos.x, y = p.pos.y, z = p.pos.z }
        local dst = target.getPosition and target:getPosition() or src
        W:fire(cl, "onMissle", {
          getSource = function()
            return src
          end,
          getDestination = function()
            return dst
          end,
        })
      end
      if sp.kind == "tek" then
        hit(target, sp.dmg)
      elseif sp.kind == "alan" then
        local center = (target and target.pos) or p.pos
        for _, c in pairs(W.creatures) do
          if c.kind == "monster" and not c.dead and c.pos.z == center.z and dist(c.pos, center) <= (sp.radius or 3) then
            hit(c, sp.dmg)
          end
        end
      elseif sp.kind == "heal" then
        p.hp = math.min(100, p.hp + (sp.heal or 0))
      elseif sp.kind == "haste" then
        cl.hasteUntil = W.now + (sp.dur or 30000)
      elseif sp.kind == "shield" then
        cl.shieldUntil = W.now + (sp.dur or 200000)
      elseif sp.kind == "mana" then
        local old = p.mana
        p.mana = math.min(p.maxMana, p.mana + (sp.gain or 0))
        W:fire(cl, "onManaChange", p, p.mana, p.maxMana, old, p.maxMana)
      end
      if sp.after then
        W:fire(cl, "onTextMessage", 19, sp.after) -- buyu sonrasi alakasiz mesaj
      end
      return true
    end
    cl.castRune = function(id, target)
      local r = W.runeDb[id]
      if not r or (cl.inv[id] or 0) <= 0 then
        return
      end
      if cast("#" .. id, r, target) then
        cl.inv[id] = cl.inv[id] - 1
      end
    end
    local function talk(t, mode)
      local lw = t:lower():gsub('%s*".*$', "")
      if mode == 1 and t == "!spells" then
        table.insert(cl.said, { t = W.now, text = t, mode = mode })
        if W.spellList then
          table.insert(W.later, {
            at = W.now + 200,
            fn = function()
              W:fire(cl, "onGameEditText", 1, 0, 0, W.spellList, "", 0)
            end,
          })
        end
        return
      end
      local sp = mode == 1 and W.spellDb and W.spellDb[lw]
      if sp then
        if sp.learn and not cl.learned[lw] then
          table.insert(cl.said, { t = W.now, text = t, mode = mode, failed = true })
          return fail("You need to learn this spell first.")
        end
        if sp.lvl and cl.player.level < sp.lvl then
          table.insert(cl.said, { t = W.now, text = t, mode = mode, failed = true })
          return fail("Your level is too low.")
        end
        if not cast(lw, sp, sp.kind == "tek" and cl.attacked or (sp.kind ~= "heal" and cl.attacked) or nil) then
          table.insert(cl.said, { t = W.now, text = t, mode = mode, failed = true })
          return
        end
      end
      table.insert(cl.said, { t = W.now, text = t, mode = mode })
      local p = cl.player.pos
      -- NPC kanali (11) geri yansimaz: TFS playerSpeakToNpc sadece NPC'ye iletir, istemci kendisi yazar
      if mode ~= 11 then
        W:fire(cl, "onTalk", cl.name, 100, mode, t, 0, { x = p.x, y = p.y, z = p.z })
      end
      for _, c in pairs(W.creatures) do
        -- NPC: NPC kanali (11) ya da selam; buyulere cevap vermez
        if c.kind == "npc" and c.pos.z == p.z and dist(c.pos, p) <= 3 and (mode == 11 or t:lower():match("^hi")) then
          table.insert(W.later, {
            at = W.now + 300,
            fn = function()
              W:fire(cl, "onTalk", c.name, 0, 51, (W.npcReply or "Re: ") .. t, 0, c.pos)
            end,
          })
          break
        end
      end
    end
    ctx.say = function(t)
      talk(t, 1)
    end
    ctx.NPC = {
      say = function(t)
        talk(t, 11)
      end,
    }
    ctx.isInPz = function()
      return cl.pz == true or W.pzTiles[pk(cl.player.pos)] == true
    end
    ctx.hasManaShield = function()
      return (cl.shieldUntil or 0) > W.now
    end
    ctx.hasHaste = function()
      return (cl.hasteUntil or 0) > W.now
    end
    ctx.isInFight = function()
      return cl.inFight == true
    end
    ctx.setDefaultTab = function() end
    -- her alan/metod ayni sahte widget'i doner (widget.right:setText(...) gibi zincirler icin)
    local widget
    widget = setmetatable({}, {
      __index = function()
        return widget
      end,
      __call = function()
        return widget
      end,
    })
    ctx.UI = setmetatable({}, {
      __index = function()
        return function()
          return widget
        end
      end,
    })
    -- addIcon: tiklama ve yazi/renk kaydi (testler icin)
    cl.icons = {}
    -- icon.lua: ilk yer storage._icons[id]'de kalici; sonraki varsayilanlar yok sayilir
    ctx.addIcon = function(id, iconOpts, cb)
      local st = ctx.storage
      st._icons = type(st._icons) == "table" and st._icons or {}
      st._icons[id] = type(st._icons[id]) == "table" and st._icons[id] or {}
      local conf = st._icons[id]
      if type(conf.x) ~= "number" and type(conf.y) ~= "number" then
        conf.x, conf.y = iconOpts.x, iconOpts.y
      end
      local w = { id = id, opts = iconOpts, cb = cb, x = conf.x, y = conf.y }
      w.text = {
        setText = function(_, t)
          w.label = t
        end,
        setColor = function(_, c)
          w.color = c
        end,
      }
      w.text.setFont = function(_, f)
        w.font = f
      end
      w.setBackgroundColor = function() end
      w.setWidth = function(_, v)
        w.width = v
      end
      w.setHeight = function(_, v)
        w.height = v
      end
      w.click = function()
        cb(w, true)
      end
      cl.icons[id] = w
      return w
    end
    ctx.hotkey = function(k, fn)
      cl.hotkeys = cl.hotkeys or {}
      cl.hotkeys[k] = fn
    end
    ctx.macro = function(ms, n, fn)
      if type(n) == "function" then
        fn = n
      end
      local m = { ms = math.max(50, ms), fn = fn, last = 0, on = true }
      m.setOn = function()
        m.on = true
      end
      m.isOn = function()
        return m.on
      end
      table.insert(cl.macros, m)
      return m
    end
    for _, ev in ipairs({
      "onPlayerPositionChange",
      "onCreaturePositionChange",
      "onCreatureHealthPercentChange",
      "onTextMessage",
      "onTalk",
      "onUse",
      "onUseWith",
      "onTurn",
      "onKeyDown",
      "onKeyPress",
      "onSpellCooldown",
      "onGroupSpellCooldown",
      "onMissle",
      "onManaChange",
      "onGameEditText",
    }) do
      ctx[ev] = function(fn)
        cl.cb[ev] = cl.cb[ev] or {}
        table.insert(cl.cb[ev], fn)
      end
    end
    ctx.HTTP = {
      get = function(url, cb)
        table.insert(W.http, { at = W.now + W.httpDelay, url = url, cb = cb })
        return #W.http
      end,
    }
    cl.reloads = 0
    ctx.reload = function()
      cl.reloads = cl.reloads + 1
      cl.macros, cl.cb = {}, {}
      W:boot(cl)
    end
    ctx.dofile = function(rel)
      local f = assert(io.open(W.tmp .. "/bot/cfg/" .. rel))
      local code = f:read("*a")
      f:close()
      local chunk = assert(loadstring(code, rel))
      setfenv(chunk, ctx)
      return chunk()
    end
    table.insert(self.clients, cl)
    return cl
  end

  function W:boot(cl)
    local ok, err = pcall(cl.ctx.dofile, "party_controller.lua")
    if not ok then
      table.insert(self.failures, cl.name .. " boot: " .. tostring(err))
    end
  end
  function W:bootAll()
    for _, cl in ipairs(self.clients) do
      self:boot(cl)
    end
  end

  ------------------------------------------------------------ sahte uzak sunucu (online guncelleme)
  local function djb2(str)
    local h = 5381
    for i = 1, #str do
      h = (h * 33 + str:byte(i)) % 4294967296
    end
    return h
  end
  W.djb2 = djb2
  local function readAll(path)
    local f = io.open(path, "rb")
    if not f then
      return nil
    end
    local d = f:read("*a")
    f:close()
    return d
  end
  W.readAll = readAll
  local function writeAll(path, d)
    os.execute("mkdir -p '" .. path:match("^(.*)/[^/]+$") .. "'")
    local f = assert(io.open(path, "wb"))
    f:write(d)
    f:close()
  end
  -- uzak sunucuyu repo'daki bot/ ile baslat (manifest dahil)
  function W:serve()
    self.remoteDir = self.tmp .. "/remote"
    os.execute("mkdir -p " .. self.remoteDir .. " && cp -r " .. ROOT .. "/bot/. " .. self.remoteDir .. "/")
    os.execute("rm -rf " .. self.remoteDir .. "/party/sync " .. self.remoteDir .. "/party/config.json")
  end
  -- uzakta dosya degistir/ekle (false = sil) ve manifest'i yeniden uret
  function W:publish(changes, version)
    for rel, data in pairs(changes) do
      if data == false then
        os.remove(self.remoteDir .. "/" .. rel)
      else
        writeAll(self.remoteDir .. "/" .. rel, data)
      end
    end
    local files = {}
    local h = io.popen(
      "cd '" .. self.remoteDir .. "' && find . -type f \\( -name '*.lua' -o -name '*.otui' -o -name '*.txt' \\)"
    )
    for l in h:lines() do
      local rel = l:sub(3)
      if not rel:find("^party/sync/") and not rel:find("^party/backup/") then
        local d = readAll(self.remoteDir .. "/" .. rel)
        files[rel] = { h = djb2(d), n = #d }
      end
    end
    h:close()
    self.remoteVersion = version or ("test-" .. tostring(self.now))
    writeAll(self.remoteDir .. "/party/manifest.json", dkjson.encode({ version = self.remoteVersion, files = files }))
  end
  -- GitHub: dal adresi CDN'de 5 dk eski kalabilir (sorgu parametresi yok sayilir);
  -- commit sha'li adres degismez. W.sha = dalin son commit'i, W.stale = CDN'deki eski manifest.
  W.apiRef = "https://api.github.com/repos/Nihilstein/tibia-otcv8/git/ref/heads/main"
  W.sha = "0123456789abcdef0123456789abcdef01234567"
  local function respond(req)
    local path = req.url:gsub("%?.*$", "")
    table.insert(W.httpLog, path)
    if not W.remoteDir then
      return req.cb(nil, "offline")
    end
    if path == W.apiRef then
      if W.apiDown then
        return req.cb("", "Invalid http status code (403)")
      end
      return req.cb('{"ref":"refs/heads/main","object":{"sha":"' .. W.sha .. '","type":"commit"}}', nil)
    end
    local shaUrl = W.remoteUrl:gsub("/main/", "/" .. W.sha .. "/")
    local rel
    if path:sub(1, #shaUrl) == shaUrl then
      rel = path:sub(#shaUrl + 1)
    elseif path:sub(1, #W.remoteUrl) == W.remoteUrl then
      rel = path:sub(#W.remoteUrl + 1)
      if W.stale and W.stale[rel] then
        return req.cb(W.stale[rel], nil)
      end
    else
      return req.cb(nil, "offline")
    end
    local d = (W.corrupt and W.corrupt[rel]) or readAll(W.remoteDir .. "/" .. rel)
    if not d then
      if W.http404AsError then -- gercek istemci (ekran goruntusu): hata metni
        return req.cb("", "Invalid http status code (404)")
      end
      return req.cb("404: Not Found", nil) -- govde olarak 404
    end
    req.cb(d, nil)
  end

  -- sahte saat: 10 ms adimlarla ilerle, yuruyus kuyruklari + macro'lar
  function W:run(ms, each)
    local stop = self.now + ms
    while self.now < stop do
      self.now = self.now + 10
      for _, c in pairs(self.creatures) do
        if c.teleportAt and self.now >= c.teleportAt then
          local old = c.pos
          c.pos, c.teleportAt, c.queue = c.teleportTo, nil, {}
          self:moved(c, old)
        end
        if #c.queue > 0 and self.now >= c.stepEnd and self.now >= (c.queueAt or 0) then
          local d = table.remove(c.queue, 1)
          if not self:step(c, d) then
            c.queue = {}
          end
        end
      end
      for i = #self.later, 1, -1 do
        if self.later[i].at <= self.now then
          local job = table.remove(self.later, i)
          local ok, err = pcall(job.fn)
          if not ok then
            table.insert(self.failures, "later: " .. tostring(err))
          end
        end
      end
      -- W.serverChase: sunucu takip modu (chase 1) oyuncuyu saldirilan canavara yurutur (PZ'den de gecer);
      -- PZ karesine girince sunucu saldiriyi iptal eder (TFS Player::onChangeZone)
      if self.serverChase then
        for _, cl in ipairs(self.clients) do
          local p, c = cl.player, cl.attacked
          if c and self.pzTiles[pk(p.pos)] then
            cl.attacked = nil
          elseif
            c
            and not c.dead
            and cl.chase == 1
            and #p.queue == 0
            and self.now >= (p.stepEnd or 0)
            and c.pos.z == p.pos.z
            and dist(p.pos, c.pos) > 1
          then
            local dirs = bfs(p.pos, c.pos, 30, { precision = 1 })
            if dirs and dirs[1] then
              p.queue = { dirs[1] }
            end
          end
        end
      end
      -- W.killMs: saldirilan canavar bu surede olur (oyuncular vurur)
      if self.killMs then
        for _, cl in ipairs(self.clients) do
          local c = cl.attacked
          if c and not c.dead and self.now - (cl.attackAt or self.now) >= self.killMs then
            c.dead, c.hp = true, 0
            self.creatures[c.id] = nil
            for _, o in ipairs(self.clients) do
              if o.attacked == c then
                o.attacked = nil
              end
            end
          end
        end
      end
      local due = {}
      for i = #self.http, 1, -1 do
        if self.http[i].at <= self.now then
          table.insert(due, 1, table.remove(self.http, i))
        end
      end
      for _, req in ipairs(due) do
        local ok, err = pcall(respond, req)
        if not ok then
          table.insert(self.failures, "http callback: " .. tostring(err))
        end
      end
      -- W.deathDisconnect: 8.6 sunucu olumde baglantiyi keser -> onGameEnd -> bot temizlenir (macro/callback yok)
      if self.deathDisconnect then
        for _, cl in ipairs(self.clients) do
          if cl.loggedIn and cl.player.hp <= 0 then
            cl.loggedIn, cl.macros, cl.cb = false, {}, {}
            cl.disconnects = (cl.disconnects or 0) + 1
          end
        end
      end
      for _, cl in ipairs(self.clients) do
        cl.ctx.now = self.now
        for _, m in ipairs(cl.macros) do
          if m.on and self.now - m.last >= m.ms then
            m.last = self.now
            local ok, err = pcall(m.fn, m)
            if not ok then
              table.insert(self.failures, cl.name .. " macro: " .. tostring(err))
            end
          end
        end
      end
      if each then
        each()
      end
    end
  end

  function W:cleanup()
    os.execute("rm -rf " .. self.tmp)
  end

  return W
end

M.PARTY_CONFIG = {
  leader = "Tank",
  members = {
    { name = "Tank", role = "knight" },
    { name = "Support", role = "druid" },
    { name = "Pala", role = "paladin" },
    { name = "Mage", role = "sorcerer" },
  },
}

return M
