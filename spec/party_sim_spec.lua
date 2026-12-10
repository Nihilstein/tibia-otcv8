-- 4 client simulasyonu (sahte saat, gercek dosya senkronu): takip, kat, hedef, heal, modlar
local fake = require("spec.support.fake_otc")
local dist = fake.dist

describe("Party Controller 4 client simulasyonu", function()
  local W, tank, druid, pala, mage, followers

  local function maxFollowDist()
    local m = 0
    for _, f in ipairs(followers) do
      local d = (f.player.pos.z == tank.player.pos.z) and dist(f.player.pos, tank.player.pos) or 99
      m = math.max(m, d)
    end
    return m
  end

  -- lider insan gibi yurur: engellenirse doner ve tekrar dener
  local blocked = 0
  local function leaderWalk(dir, steps)
    for _ = 1, steps do
      local tries = 0
      while tries <= 30 do
        if W.now >= tank.player.stepEnd then
          if W:step(tank.player, dir) then
            break
          end
          W:fireAll("onTurn", tank.player, tank.player.dir)
          blocked, tries = blocked + 1, tries + 1
        end
        W:run(10)
      end
      W:run(220)
    end
  end

  setup(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    druid = W:client("Support", { x = 48, y = 52, z = 7 })
    pala = W:client("Pala", { x = 52, y = 52, z = 7 })
    mage = W:client("Mage", { x = 50, y = 53, z = 7 })
    followers = { druid, pala, mage }
    W:bootAll()
    W:run(2000)
  end)
  teardown(function()
    W:cleanup()
  end)
  after_each(function()
    assert.are.same({}, W.failures)
  end)

  it("dosya senkronu ile eslesir", function()
    assert.equal("dosya", druid.ctx.Party.Sync.transport)
    assert.is_true(druid.ctx.Party.peerOnline("tank"))
    assert.is_true(mage.ctx.Party.peerOnline("support"))
  end)

  it("partiyi kurar ve paylasimli exp acar", function()
    W:run(5000)
    for _, f in ipairs(followers) do
      assert.equal(3, f.player.shield)
    end
    assert.equal(6, tank.player.shield)
  end)

  it("acik alanda 1 kare icinde takip eder, lideri engellemez", function()
    blocked = 0
    leaderWalk(1, 12)
    W:run(1500)
    assert.is_true(maxFollowDist() <= 2)
    leaderWalk(0, 10)
    W:run(1500)
    assert.is_true(maxFollowDist() <= 2)
    leaderWalk(4, 6)
    W:run(1500)
    assert.is_true(maxFollowDist() <= 2)
    assert.is_true(blocked <= 3, "lider engellenme: " .. blocked)
  end)

  it("tek kare koridorda sira olur", function()
    local lp = tank.player.pos
    for x = lp.x + 2, lp.x + 22 do
      W.blocked[fake.pk({ x = x, y = lp.y - 1, z = 7 })] = true
      W.blocked[fake.pk({ x = x, y = lp.y + 1, z = 7 })] = true
    end
    blocked = 0
    leaderWalk(1, 20)
    W:run(2000)
    assert.is_true(maxFollowDist() <= 4)
    assert.is_true(blocked <= 2)
  end)

  it("liderin merdivenini kullanip ust kata cikar", function()
    local lp = tank.player.pos
    local stair = { x = lp.x + 3, y = lp.y, z = 7 }
    W.stairs[fake.pk(stair)] = { x = stair.x, y = stair.y - 1, z = 6 }
    leaderWalk(1, 3)
    assert.equal(6, tank.player.pos.z)
    leaderWalk(0, 3)
    W:run(6000)
    for _, f in ipairs(followers) do
      assert.equal(6, f.player.pos.z)
    end
    W:run(2000)
    assert.is_true(maxFollowDist() <= 3)
  end)

  it("lider hedefine saldirir, chase=stand", function()
    local mon = W:creature("Rat", { x = tank.player.pos.x + 2, y = tank.player.pos.y + 2, z = 6 })
    tank.attacked = mon
    W:run(1000)
    for _, f in ipairs(followers) do
      assert.equal(mon, f.attacked)
      assert.equal(0, f.chase)
    end
  end)

  it("druid lidere sio atar", function()
    druid.said = {}
    tank.player.hp = 50
    W:fireAll("onCreatureHealthPercentChange", tank.player, 50)
    W:run(500)
    local found = false
    for _, s in ipairs(druid.said) do
      found = found or s.text == 'exura sio "Tank"'
    end
    assert.is_true(found)
    tank.player.hp = 100
  end)

  it("SPREAD dagilir, STOP durur, AUTO toplanir", function()
    tank.ctx.Party.setCtl("mode", "spread")
    W:run(3000)
    local minD = 99
    for _, f in ipairs(followers) do
      minD = math.min(minD, dist(f.player.pos, tank.player.pos))
    end
    assert.is_true(minD >= 2)
    tank.ctx.Party.setCtl("mode", "stop")
    W:run(500)
    local before = druid.player:getPosition()
    leaderWalk(2, 3)
    W:run(1000)
    assert.are.same(before, druid.player:getPosition())
    tank.ctx.Party.setCtl("mode", "auto")
    W:run(4000)
    assert.is_true(maxFollowDist() <= 2)
  end)
end)
