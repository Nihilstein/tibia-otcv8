-- Takilma / birbirini engelleme: eski V4.4.10 "yield + micro-step" davranisinin karsiligi
local fake = require("spec.support.fake_otc")
local dist = fake.dist

local function world(mode, tankPos, fpos)
  local W = fake.new({ config = fake.PARTY_CONFIG })
  local tank = W:client("Tank", tankPos)
  local fs = {}
  for i, n in ipairs({ "Support", "Pala", "Mage" }) do
    fs[i] = W:client(n, fpos[i])
  end
  W:bootAll()
  W:run(1500)
  tank.ctx.Party.setCtl("mode", mode)
  return W, tank, fs
end
local function corridor(W, y, x1, x2)
  for x = x1, x2 do
    W.blocked[fake.pk({ x = x, y = y - 1, z = 7 })] = true
    W.blocked[fake.pk({ x = x, y = y + 1, z = 7 })] = true
  end
end
-- lider tusla yurur, engellenirse 3 sn'ye kadar bekler; engellenme sayisini dondurur
local function walk(W, tank, dir, steps)
  local blocked = 0
  local KEY = { [0] = "Up", "Right", "Down", "Left" }
  for _ = 1, steps do
    local tries = 0
    while tries < 300 do
      if W.now >= tank.player.stepEnd then
        W:fire(tank, "onKeyPress", KEY[dir])
        if W:step(tank.player, dir) then
          break
        end
        blocked = blocked + 1
      end
      W:run(10)
      tries = tries + 1
    end
    W:run(220)
  end
  return blocked
end
local function far(tank, fs)
  local m = 0
  for _, f in ipairs(fs) do
    m = math.max(m, dist(f.player.pos, tank.player.pos))
  end
  return m
end

describe("takilma ve yer acma", function()
  it("koridorda sira ters (Mage onde): tek kare koridorda yine sira olur, kimse kilitlenmez", function()
    -- koridor y=50, x=40..80; lider x=60, arkada ters sira
    local W, tank, fs = world("line", { x = 60, y = 50, z = 7 }, {
      { x = 57, y = 50, z = 7 },
      { x = 58, y = 50, z = 7 },
      { x = 59, y = 50, z = 7 },
    })
    corridor(W, 50, 40, 80)
    walk(W, tank, 1, 12)
    W:run(4000)
    assert.is_true(far(tank, fs) <= 3, "en uzak " .. far(tank, fs))
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("lider geri donup koridorda takipcilere dogru yurur: takipciler geri cekilir", function()
    local W, tank = world("line", { x = 60, y = 50, z = 7 }, {
      { x = 59, y = 50, z = 7 },
      { x = 58, y = 50, z = 7 },
      { x = 57, y = 50, z = 7 },
    })
    corridor(W, 50, 40, 80)
    W:run(2000)
    local blocked = walk(W, tank, 3, 10) -- bati: takipcilerin ustune
    assert.is_true(blocked <= 60, "lider engellendi " .. blocked)
    assert.is_true(tank.player.pos.x <= 52, "lider " .. fake.pk(tank.player.pos))
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("kapi araligi (1 kare): takipciler sikismadan gecer", function()
    -- duvar x=55 boyunca, y=50'de tek kare bosluk
    local W, tank, fs = world("auto", { x = 53, y = 50, z = 7 }, {
      { x = 51, y = 49, z = 7 },
      { x = 51, y = 51, z = 7 },
      { x = 50, y = 50, z = 7 },
    })
    for y = 30, 70 do
      if y ~= 50 then
        W.blocked[fake.pk({ x = 55, y = y, z = 7 })] = true
      end
    end
    W:run(1500)
    walk(W, tank, 1, 8) -- x=61
    walk(W, tank, 2, 3)
    W:run(5000)
    assert.is_true(far(tank, fs) <= 3, "en uzak " .. far(tank, fs))
    for _, f in ipairs(fs) do
      assert.is_true(f.player.pos.x > 55, f.name .. " gecemedi " .. fake.pk(f.player.pos))
    end
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("lider haritaya tiklayip (tussuz) takipcinin uzerinden gecmek isterse takipci cekilir", function()
    local W, tank = world("stack", { x = 60, y = 50, z = 7 }, {
      { x = 59, y = 50, z = 7 },
      { x = 59, y = 49, z = 7 },
      { x = 59, y = 51, z = 7 },
    })
    corridor(W, 50, 40, 59) -- batida koridor: tek yol takipcilerin icinden
    W:run(2000)
    local blocked = 0
    for _ = 1, 6 do
      local tries = 0
      while tries < 300 do
        if W.now >= tank.player.stepEnd then
          tank.player.dir = 3
          if W:step(tank.player, 3) then
            break
          end
          blocked = blocked + 1
        end
        W:run(10)
        tries = tries + 1
      end
      W:run(220)
    end
    assert.is_true(tank.player.pos.x <= 55, "lider " .. fake.pk(tank.player.pos) .. " engel " .. blocked)
    assert.are.same({}, W.failures)
    W:cleanup()
  end)
end)
