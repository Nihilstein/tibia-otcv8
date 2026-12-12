-- Gezgin (80_roam): rota dosyasi olmadan harita acma + canavari bol bolgeye gitme
local fake = require("spec.support.fake_otc")
local dist = fake.dist

-- iki oda: A x=36..54, B x=56..74 (y=41..59), aralarinda x=55 duvari, tek gecit y=45
local function rooms(W)
  for x = 35, 75 do
    for y = 40, 60 do
      local edge = x == 35 or x == 75 or y == 40 or y == 60
      local mid = x == 55 and y ~= 45
      if edge or mid then
        W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
      end
    end
  end
  W.stairs[fake.pk({ x = 45, y = 55, z = 7 })] = { x = 45, y = 55, z = 8 } -- merdiven: girmemeli
end
local function config()
  local c = {}
  for k, v in pairs(fake.PARTY_CONFIG) do
    c[k] = v
  end
  c.roam = { radius = 40, maxPath = 60 }
  return c
end
local function world()
  local W = fake.new({ config = config() })
  rooms(W)
  local tank = W:client("Tank", { x = 40, y = 50, z = 7 })
  local sup = W:client("Support", { x = 38, y = 50, z = 7 })
  W:bootAll()
  W:run(2000)
  return W, tank, sup
end
local function coverage(W)
  local open, seen = 0, 0
  for x = 36, 74 do
    for y = 41, 59 do
      local k = fake.pk({ x = x, y = y, z = 7 })
      if not W.blocked[k] then
        open = open + 1
        if W.seen[k] then
          seen = seen + 1
        end
      end
    end
  end
  return seen / open
end

describe("Gezgin", function()
  it("varsayilan kapali: acilmadan yurumez", function()
    local W, tank = world()
    W:run(5000)
    assert.are.same({ x = 40, y = 50, z = 7 }, tank.player.pos)
    assert.equal("kapali", tank.ctx.Party.Roam.status)
    W:cleanup()
  end)

  it("haritayi kendi acar, merdivene girmez, takipci de gelir", function()
    local W, tank, sup = world()
    assert.is_true(coverage(W) < 0.5)
    tank.ctx.Party.setCtl("roam", true)
    W:run(90000)
    assert.is_true(coverage(W) >= 0.97, "acilan " .. coverage(W))
    assert.equal(7, tank.player.pos.z)
    assert.equal(7, sup.player.pos.z)
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 4)
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("canavari gorunce saldirir; harita acildiktan sonra canavarli odaya geri doner", function()
    math.randomseed(tonumber(os.getenv("ROAM_SEED")) or 7)
    local W, tank = world()
    W.killMs = 1500
    local spots = { { x = 70, y = 52 }, { x = 71, y = 55 }, { x = 68, y = 56 } }
    local function spawn()
      for _, s in ipairs(spots) do
        W:creature("Rat", { x = s.x, y = s.y, z = 7 }, "monster")
      end
    end
    spawn()
    tank.ctx.Party.setCtl("roam", true)
    W:run(90000)
    -- hepsi olduruldu, harita acik
    local alive = 0
    for _, c in pairs(W.creatures) do
      if c.kind == "monster" then
        alive = alive + 1
      end
    end
    assert.equal(0, alive)
    assert.is_true(coverage(W) >= 0.97)
    -- oda A'ya git, sonra B'de yeniden dogsunlar: gezgin isi haritasiyla B'ye doner
    local inB, total = 0, 0
    W:run(60000, function()
      if W.now % 1000 == 0 then
        total = total + 1
        if tank.player.pos.x > 55 then
          inB = inB + 1
        end
      end
    end)
    -- tur puani butun bolgeleri dolasir (A dahil); isi yuzunden B yine de belirgin pay alir
    assert.is_true(inB / total >= 0.35, "B odasinda zaman orani " .. inB / total)
    spawn()
    local found = false
    W:run(40000, function()
      if tank.attacked then
        found = true
      end
    end)
    assert.is_true(found, "yeniden dogan canavara saldirmadi")
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("baslangica bagli sinir yok: uzun alani sonuna kadar acar, renksiz zeminde takilmaz", function()
    -- 20..140 x 40..60 uzun alan; ortada sutunlar; x=70..85 renksiz zemin (minimap 255)
    local W = fake.new({ config = config() })
    for x = 19, 141 do
      for y = 39, 61 do
        local k = fake.pk({ x = x, y = y, z = 7 })
        if x == 19 or x == 141 or y == 39 or y == 61 or (x % 12 == 0 and y % 6 == 0) then
          W.blocked[k] = true
        elseif x >= 70 and x <= 85 then
          W.nocolor[k] = true
        end
      end
    end
    math.randomseed(tonumber(os.getenv("ROAM_SEED")) or 7)
    local tank = W:client("Tank", { x = 22, y = 50, z = 7 })
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    local maxX, turns, lastDir = 0, 0, 0
    local lastX = tank.player.pos.x
    W:run(150000, function()
      if W.now % 1000 == 0 then
        local x = tank.player.pos.x
        maxX = math.max(maxX, x)
        local dir = x > lastX + 1 and 1 or (x < lastX - 1 and -1 or 0)
        if dir ~= 0 and lastDir ~= 0 and dir ~= lastDir and maxX < 130 then
          turns = turns + 1
        end
        if dir ~= 0 then
          lastDir = dir
        end
        lastX = x
      end
    end)
    assert.is_true(
      maxX >= 135,
      "en uzak x " .. maxX .. " " .. tank.ctx.Party.Roam.status .. " @" .. fake.pk(tank.player.pos)
    )
    -- alan ekrandan yuksek: ust/alt seritleri acmak icin arada geri donmesi normal
    assert.is_true(turns <= 10, "ileri-geri donus " .. turns)
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("tusa basinca bekler, can dusukse bekler", function()
    local W, tank = world()
    tank.ctx.Party.setCtl("roam", true)
    W:run(1000)
    local p0
    W:run(6000, function()
      if W.now % 500 == 0 then
        W:fire(tank, "onKeyDown", "Up")
        p0 = p0 or fake.pk(tank.player.pos)
      end
    end)
    assert.equal("elle yuruyorsun, bekliyor", tank.ctx.Party.Roam.status)
    tank.player.hp = 20
    W:run(8000)
    assert.equal("can dusuk, bekliyor", tank.ctx.Party.Roam.status)
    W:cleanup()
  end)

  it("teleport varisi koruma alaninda (PZ), etrafi canavarla sarili: bos kenardan cikar ve saldirir", function()
    -- ekran goruntusu: tas platform (PZ) 46..52 x 47..53, sol/ust/alt kenarlar rotworm dolu, sag bos
    local W = fake.new({ config = config() })
    W.serverChase = true
    for x = 46, 52 do
      for y = 47, 53 do
        W.pzTiles[fake.pk({ x = x, y = y, z = 7 })] = true
      end
    end
    local mobs = {}
    local function mob(x, y)
      local m = W:creature("Rotworm", { x = x, y = y, z = 7 }, "monster")
      m.hp = 1e9
      table.insert(mobs, m)
    end
    for y = 46, 54 do
      mob(45, y)
    end
    for x = 46, 52 do
      mob(x, 46)
      mob(x, 54)
    end
    local tank = W:client("Tank", { x = 49, y = 50, z = 7 })
    W:client("Support", { x = 48, y = 50, z = 7 })
    -- Eldervale vBot: CaveBot.isOn hata atar (config.lua:230 "attempt to index field 'switch'")
    tank.ctx.CaveBot = {
      isOn = function()
        error("config.lua:230: attempt to index field 'switch' (a nil value)")
      end,
    }
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    W:run(15000)
    assert.is_nil(W.pzTiles[fake.pk(tank.player.pos)], "PZ'de kaldi: " .. tank.ctx.Party.Roam.status)
    assert.is_truthy(tank.attacked, tank.ctx.Party.Roam.status)
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("canavar PZ seridinin arkasinda: sunucu takibi PZ'ye sokunca geri cikip donmez, karsiya gecip vurur", function()
    -- bati alan | x=45 duvar (gecit y47..53) | PZ serit x46..49 | x=50 duvar (gecit) | dogu, canavar 51,50
    local W = fake.new({ config = config() })
    for x = 29, 71 do
      for y = 40, 60 do
        local edge = x == 29 or x == 71 or y == 40 or y == 60
        local wall = (x == 45 or x == 50) and (y < 47 or y > 53)
        if edge or wall then
          W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
        elseif x >= 46 and x <= 49 then
          W.pzTiles[fake.pk({ x = x, y = y, z = 7 })] = true
        end
      end
    end
    W.serverChase, W.killMs = true, 3000
    local m = W:creature("Rotworm", { x = 51, y = 50, z = 7 }, "monster")
    local tank = W:client("Tank", { x = 40, y = 50, z = 7 })
    W:client("Support", { x = 38, y = 50, z = 7 })
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    local entries, wasPz = 0, false
    W:run(40000, function()
      local inPz = W.pzTiles[fake.pk(tank.player.pos)] == true
      if inPz and not wasPz then
        entries = entries + 1
      end
      wasPz = inPz
    end)
    assert.is_true(m.dead == true, "canavar olmedi, PZ girisi " .. entries .. ": " .. tank.ctx.Party.Roam.status)
    assert.is_true(entries <= 4, "PZ'ye girip cikma dongusu: " .. entries)
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("tek sinir 143 adim uzakta (8.6: 127 adimdan uzun yol reddedilir): parca parca yurur, ulasir", function()
    local W = fake.new({ config = config() })
    for x = 10, 210 do
      for y = 47, 53 do
        local k = fake.pk({ x = x, y = y, z = 7 })
        if x == 10 or x == 210 or y ~= 50 then
          W.blocked[k] = true
        end
        if x < 165 then
          W.seen[k] = true -- koridorun cogu minimapte acik (onceki oturum)
        end
      end
    end
    local tank = W:client("Tank", { x = 22, y = 50, z = 7 })
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    local maxX = 0
    W:run(60000, function()
      maxX = math.max(maxX, tank.player.pos.x)
    end)
    assert.is_true(maxX >= 160, "en uzak x " .. maxX .. " " .. tank.ctx.Party.Roam.status)
    assert.is_nil(tank.tooLong, "127+ adimlik yol verildi")
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("teleportla baska kata gecince gezmeye devam eder", function()
    local W, tank = world()
    tank.ctx.Party.setCtl("roam", true)
    W:run(3000)
    local old = tank.player.pos
    tank.player.pos = { x = 40, y = 50, z = 8 }
    W:moved(tank.player, old)
    W:run(10000)
    assert.are_not.equal("kat degisti, durdu (kapat-ac: burada baslar)", tank.ctx.Party.Roam.status)
    assert.are_not.equal("40,50,8", fake.pk(tank.player.pos))
    W:cleanup()
  end)

  it("uzak sinir (60 adimdan uzun yol): beklemeden yurur", function()
    local W = fake.new({ config = config() })
    for x = 19, 160 do
      for y = 44, 56 do
        local k = fake.pk({ x = x, y = y, z = 7 })
        if x == 19 or y == 44 or y == 56 or x == 160 then
          W.blocked[k] = true
        end
        if x <= 115 then
          W.seen[k] = true -- bu kisim zaten acik (minimapte goruldu)
        end
      end
    end
    math.randomseed(tonumber(os.getenv("ROAM_SEED")) or 7)
    local tank = W:client("Tank", { x = 22, y = 50, z = 7 })
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    local maxX = 0
    W:run(40000, function()
      maxX = math.max(maxX, tank.player.pos.x) -- harita bitince ava doner (geri gelebilir)
    end)
    assert.is_true(maxX >= 150, "en uzak x " .. maxX .. " " .. tank.ctx.Party.Roam.status)
    W:cleanup()
  end)

  it("ulasilamayan hedefte takilmaz: 8 sn ilerleme yoksa birakir, gezmeye devam eder", function()
    local W, tank = world()
    W.blocked[fake.pk({ x = 54, y = 45, z = 7 })] = nil
    -- B odasinda, A'dan gorunen ama gecidi kapali (y=45 duvar) canavar
    W.blocked[fake.pk({ x = 55, y = 45, z = 7 })] = true
    local m = W:creature("Rat", { x = 57, y = 50, z = 7 }, "monster")
    m.hp = 1e9
    tank.ctx.Party.setCtl("roam", true)
    W:run(1000)
    tank.ctx.g_game.attack(m)
    local p0 = fake.pk(tank.player.pos)
    W:run(20000)
    assert.is_nil(tank.attacked)
    assert.are_not.equal(p0, fake.pk(tank.player.pos))
    W:cleanup()
  end)

  it("harita acikken olmus canavarlarin iki bolgesi arasinda ping-pong yapmaz, butun bolgeleri dolasir", function()
    local W = fake.new({ config = config() })
    rooms(W)
    for x = 35, 75 do
      for y = 40, 60 do
        W.seen[fake.pk({ x = x, y = y, z = 7 })] = true
      end
    end
    W.killMs = 1500
    math.randomseed(tonumber(os.getenv("ROAM_SEED")) or 7)
    local tank = W:client("Tank", { x = 40, y = 50, z = 7 })
    W:creature("Rat", { x = 40, y = 44, z = 7 }, "monster")
    W:creature("Rat", { x = 70, y = 56, z = 7 }, "monster")
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    local last, prev, alt, picks, cells, waits = nil, nil, 0, 0, {}, 0
    W:run(180000, function()
      local R = tank.ctx.Party.Roam
      local k = R.target and (R.target.x .. "," .. R.target.y)
      if k and k ~= last then
        if k == prev then
          alt = alt + 1 -- A -> B -> A (ping-pong)
        end
        prev, last, picks = last, k, picks + 1
      end
      cells[math.floor(tank.player.pos.x / 8) .. "," .. math.floor(tank.player.pos.y / 8)] = true
      if W.now % 300 == 0 and R.status:find("araniyor") then
        waits = waits + 1
      end
    end)
    local n = 0
    for _ in pairs(cells) do
      n = n + 1
    end
    assert.is_true(alt <= picks / 5, "ping-pong " .. alt .. "/" .. picks) -- once: neredeyse hep A-B-A
    assert.is_true(n >= 12, "dolasilan bolge " .. n)
    assert.is_true(waits <= 10, "sinir arama beklemesi " .. waits)
    W:cleanup()
  end)

  it("sunucu saldiriyi hep iptal ederse yerinde beklemez, gezmeye devam eder", function()
    local W, tank = world()
    local m = W:creature("Rat", { x = 44, y = 50, z = 7 }, "monster")
    m.hp = 1e9
    W.refuseAttack[m] = true
    tank.ctx.Party.setCtl("roam", true)
    W:run(4000)
    local p0 = fake.pk(tank.player.pos)
    local moved = false
    W:run(15000, function()
      moved = moved or fake.pk(tank.player.pos) ~= p0
    end)
    assert.is_true(moved, tank.ctx.Party.Roam.status)
    assert.is_true(coverage(W) > 0.5, "acilan " .. coverage(W))
    W:cleanup()
  end)
end)
