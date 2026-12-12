-- Takip modlari (STACK / LINE / CHAIN / SPREAD) ayni rotada olculur + liderin yurume niyeti
local fake = require("spec.support.fake_otc")
local dist = fake.dist

local KEY = { [0] = "Up", "Right", "Down", "Left", "Numpad9", "Numpad3", "Numpad1", "Numpad7" }
local D = { [0] = { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 } }

local function inCone(a, adir, p)
  local v = D[adir]
  return dist(a, p) <= 2 and (p.x - a.x) * v[1] + (p.y - a.y) * v[2] > 0
end

-- 4 client kur, modu sec; corridor: y=49/51 duvarlari x=52..80
local function world(mode, corridor)
  local W = fake.new({ config = fake.PARTY_CONFIG })
  local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
  local fs = {
    W:client("Support", { x = 48, y = 52, z = 7 }),
    W:client("Pala", { x = 52, y = 52, z = 7 }),
    W:client("Mage", { x = 50, y = 53, z = 7 }),
  }
  W:bootAll()
  W:run(3000)
  tank.ctx.Party.setCtl("mode", mode)
  W:run(1500)
  if corridor then
    for x = 52, 80 do
      W.blocked[fake.pk({ x = x, y = 49, z = 7 })] = true
      W.blocked[fake.pk({ x = x, y = 51, z = 7 })] = true
    end
  end
  return W, tank, fs
end

-- lider insan gibi: tusa basar (keys=true), engellenirse bekler (en fazla 30 deneme/adim)
local function walkRoute(W, tank, fs, route, keys)
  local s = { maxD = 0, cone = 0, blocked = 0, pairMin = 99 }
  local function sample()
    for i, f in ipairs(fs) do
      s.maxD = math.max(s.maxD, dist(f.player.pos, tank.player.pos))
      if inCone(tank.player.pos, tank.player.dir, f.player.pos) then
        s.cone = s.cone + 1
      end
      for j = i + 1, #fs do
        s.pairMin = math.min(s.pairMin, dist(f.player.pos, fs[j].player.pos))
      end
    end
  end
  for _, leg in ipairs(route) do
    for _ = 1, leg[2] do
      local tries = 0
      while tries < 30 do
        if W.now >= tank.player.stepEnd then
          if keys then
            W:fire(tank, "onKeyPress", KEY[leg[1]])
          end
          if W:step(tank.player, leg[1]) then
            break
          end
          W:fireAll("onTurn", tank.player, tank.player.dir)
          s.blocked, tries = s.blocked + 1, tries + 1
        end
        W:run(10, sample)
      end
      W:run(220, sample)
    end
  end
  W:run(2000)
  s.settle = 0
  for _, f in ipairs(fs) do
    s.settle = math.max(s.settle, dist(f.player.pos, tank.player.pos))
  end
  return s
end

local OPEN = { { 1, 10 }, { 2, 8 }, { 3, 10 }, { 0, 8 }, { 5, 5 } }

describe("takip modlari", function()
  for _, c in ipairs({
    { mode = "stack", settle = 1 },
    { mode = "line", settle = 3 },
    { mode = "chain", settle = 3 },
  }) do
    it(c.mode:upper() .. ": acik alanda yakin takip, lideri engellemez, durunca toplanir", function()
      local W, tank, fs = world(c.mode)
      local s = walkRoute(W, tank, fs, OPEN, true)
      assert.is_true(s.maxD <= 4, "maxD " .. s.maxD)
      assert.is_true(s.settle <= c.settle, "settle " .. s.settle)
      assert.is_true(s.blocked <= 30, "lider engel " .. s.blocked)
      assert.is_true(s.cone <= 20, "on koni " .. s.cone)
      assert.is_truthy(fs[1].ctx.Party.Follow.status:find(c.mode:upper(), 1, true))
      assert.are.same({}, W.failures)
      W:cleanup()
    end)
  end

  for _, mode in ipairs({ "line", "chain" }) do
    it(mode:upper() .. ": tek kare koridorda sira olur", function()
      local W, tank, fs = world(mode, true)
      local s = walkRoute(W, tank, fs, { { 1, 25 } }, true)
      assert.is_true(s.maxD <= 4, "maxD " .. s.maxD)
      assert.is_true(s.settle <= 3, "settle " .. s.settle)
      assert.equal(0, s.blocked)
      assert.are.same({}, W.failures)
      W:cleanup()
    end)
  end

  it("SPREAD: uyeler birbirinden ve liderden uzak durur", function()
    local W, tank, fs = world("spread")
    local s = walkRoute(W, tank, fs, { { 1, 6 } }, true)
    assert.is_true(s.pairMin >= 3, "uyeler arasi " .. s.pairMin)
    for _, f in ipairs(fs) do
      assert.is_true(dist(f.player.pos, tank.player.pos) >= 3)
    end
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("lider capraz geriye yurumek isteyince (tusla) takipciler yol acar", function()
    local W, tank, fs = world("auto")
    walkRoute(W, tank, fs, { { 0, 6 } }, true) -- kuzey: takipciler guneyde
    local s = walkRoute(W, tank, fs, { { 5, 5 } }, true) -- guneydogu (capraz tusla donulmez)
    assert.is_true(s.blocked <= 30, "lider engel " .. s.blocked) -- tus bilgisi olmadan ~150
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("WASD sadece chat kapaliyken yon sayilir", function()
    local W, tank = world("auto")
    local P = tank.ctx.Party
    W:fire(tank, "onKeyDown", "C") -- chat durumu bilinmiyor -> yazi sayilir
    assert.is_nil(P.state.intent)
    tank.ctx.modules.game_console = {
      isChatEnabled = function()
        return false
      end,
    }
    W:fire(tank, "onKeyDown", "C")
    assert.equal(5, P.state.intent.d)
    W:cleanup()
  end)
  -- 8.6 autoWalk sunucu cevabini bekler (ping): takipci her yeniden yolda bu kadar durur
  it("sunucu gecikmesiyle (150 ms) duz yuruyuste takipci geride kalmaz", function()
    local W, tank, fs = world("auto")
    W.autoWalkLatency = 150
    local far = 0
    for _ = 1, 30 do
      local tries = 0
      while tries < 80 and (tank.player:isWalking() or not W:step(tank.player, 1)) do
        W:run(10)
        tries = tries + 1
        for _, f in ipairs(fs) do
          far = math.max(far, dist(f.player.pos, tank.player.pos))
        end
      end
    end
    assert.is_true(far <= 3, "en fazla uzak " .. far)
    W:run(1000)
    for _, f in ipairs(fs) do
      assert.is_true(dist(f.player.pos, tank.player.pos) <= 2, f.player.name .. " toplanmadi")
    end
    assert.are.same({}, W.failures)
    W:cleanup()
  end)
  -- oyunda: tek kare koridorun ucu merdiven; lider geri donunce takipciler merdivenin onunde dizilip onu kilitliyordu
  for _, mode in ipairs({ "auto", "chain" }) do
    it(mode:upper() .. ": cikmaz koridor + merdiven: lider geri donup inerken kilitlenmez", function()
      local W = fake.new({ config = fake.PARTY_CONFIG })
      for y = 36, 51 do
        W.blocked[fake.pk({ x = 49, y = y, z = 6 })] = true
        W.blocked[fake.pk({ x = 51, y = y, z = 6 })] = true
      end
      W.blocked[fake.pk({ x = 50, y = 36, z = 6 })] = true
      W.stairs[fake.pk({ x = 50, y = 51, z = 7 })] = { x = 50, y = 50, z = 6 }
      W.stairs[fake.pk({ x = 50, y = 51, z = 6 })] = { x = 50, y = 52, z = 7 }
      local tank = W:client("Tank", { x = 50, y = 54, z = 7 })
      local fs = {
        W:client("Support", { x = 49, y = 56, z = 7 }),
        W:client("Pala", { x = 50, y = 57, z = 7 }),
        W:client("Mage", { x = 51, y = 56, z = 7 }),
      }
      W:bootAll()
      W:run(3000)
      tank.ctx.Party.setCtl("mode", mode)
      W:run(1000)
      local blocked = 0
      local function stepTank(d)
        for _ = 1, 60 do
          if W.now >= tank.player.stepEnd then
            W:fire(tank, "onKeyPress", KEY[d])
            if W:step(tank.player, d) then
              W:run(220)
              return
            end
            blocked = blocked + 1
          end
          W:run(10)
        end
      end
      for _ = 1, 11 do
        stepTank(0)
      end
      W:run(8000)
      assert.equal(6, fs[3].player.pos.z) -- takipciler koridorda, liderin guneyinde
      for _ = 1, 15 do
        if tank.player.pos.z == 7 then
          break
        end
        stepTank(2)
      end
      W:run(10000)
      assert.equal(7, tank.player.pos.z)
      assert.is_true(blocked <= 400, "lider engel " .. blocked)
      for _, f in ipairs(fs) do
        assert.equal(7, f.player.pos.z)
        assert.is_true(dist(f.player.pos, tank.player.pos) <= 3)
      end
      assert.are.same({}, W.failures)
      W:cleanup()
    end)
  end
  -- oyunda: gezgin acikken tank takipcilerin arasinda takiliyordu; yol verme sadece tus niyetiyle calisiyordu
  it("gezgin (bot yuruyusu) koridorda geri donunce takipciler yol acar, dolambaca sapmaz", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    for x = 20, 100 do
      W.blocked[fake.pk({ x = x, y = 49, z = 7 })] = true
      W.blocked[fake.pk({ x = x, y = 51, z = 7 })] = true
    end
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:client("Support", { x = 49, y = 50, z = 7 })
    W:client("Pala", { x = 48, y = 50, z = 7 })
    W:client("Mage", { x = 47, y = 50, z = 7 })
    W:bootAll()
    W:run(3000)
    local P = tank.ctx.Party
    local took = {}
    for _, dest in ipairs({ { x = 58, y = 50, z = 7 }, { x = 40, y = 50, z = 7 } }) do
      local t0, arrived = W.now, nil
      W:run(25000, function()
        if not arrived and P.Follow.goTo(P.now(), dest, { precision = 0 }) then
          arrived = W.now - t0
        end
      end)
      table.insert(took, arrived or -1)
    end
    assert.is_true(took[2] > 0 and took[2] < 13000, "geri donus " .. took[2]) -- eskiden koridorun etrafindan ~28 sn
    assert.are.same({}, W.failures)
    W:cleanup()
  end)
end)
