-- Takipci istemeden portal/merdivene girmemeli (onceki surumdeki sorun)
local fake = require("spec.support.fake_otc")

local FAR = 70 -- portal hedefleri x >= 80

describe("takip guvenligi", function()
  local W, tank, sup
  before_each(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
  end)
  after_each(function()
    W:cleanup()
  end)

  local function watch(ms)
    local entered = false
    W:run(ms, function()
      if sup.player.pos.x >= FAR or sup.player.pos.z ~= 7 then
        entered = true
      end
    end)
    return entered
  end

  it("kisa yol portaldan geciyorsa portala girmez, etrafindan dolasir", function()
    -- koridor y=50 (duvarlar y=49 ve y=51, x=45..49), ortasinda portal; uzun yol yukaridan
    for x = 45, 49 do
      W.blocked[fake.pk({ x = x, y = 49, z = 7 })] = true
      W.blocked[fake.pk({ x = x, y = 51, z = 7 })] = true
    end
    W.portals[fake.pk({ x = 47, y = 50, z = 7 })] = { x = 80, y = 80, z = 7 }
    tank = W:client("Tank", { x = 51, y = 50, z = 7 })
    sup = W:client("Support", { x = 44, y = 50, z = 7 })
    W:bootAll()
    assert.is_false(watch(8000))
    assert.is_true(fake.dist(sup.player.pos, tank.player.pos) <= 3)
    assert.are.same({}, W.failures)
  end)

  it("liderin etrafi portalla doluysa portal karesini durma yeri secmez", function()
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    tank.player.dir = 0 -- kuzeye bakiyor
    for dx = -1, 1 do
      for dy = 0, 1 do
        if not (dx == 0 and dy == 0) then
          W.portals[fake.pk({ x = 50 + dx, y = 50 + dy, z = 7 })] = { x = 80 + dx, y = 80 + dy, z = 7 }
        end
      end
    end
    sup = W:client("Support", { x = 50, y = 55, z = 7 })
    W:bootAll()
    assert.is_false(watch(8000))
    assert.is_true(fake.dist(sup.player.pos, tank.player.pos) <= 3)
    assert.are.same({}, W.failures)
  end)

  -- lider bilerek portala girer: takipci de girmeli (oyunda: Tank girdi, Nihilstein girmedi)
  local function leaderInto(dir, steps)
    for _ = 1, steps do
      W:run(250)
      W:step(tank.player, dir)
    end
    W:run(50) -- isinlanma
  end

  it("lider portala girince takipci de girer (hedef uzak, ekran disi)", function()
    W.portals[fake.pk({ x = 54, y = 50, z = 7 })] = { x = 120, y = 120, z = 7 }
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    sup = W:client("Support", { x = 48, y = 51, z = 7 })
    W:bootAll()
    W:run(2000)
    leaderInto(1, 4) -- 51,52,53 -> 54 = portal
    assert.equal(120, tank.player.pos.x)
    W:run(8000)
    assert.is_true(fake.dist(sup.player.pos, tank.player.pos) <= 3, "takipci " .. fake.pk(sup.player.pos))
    assert.are.same({}, W.failures)
  end)

  it("portal ekranda gorunen ama duvarla ayrilmis yere goturuyorsa takipci portali kullanir", function()
    for y = 1, 199 do
      W.blocked[fake.pk({ x = 56, y = y, z = 7 })] = true -- kapali duvar
    end
    W.portals[fake.pk({ x = 54, y = 50, z = 7 })] = { x = 58, y = 50, z = 7 }
    tank = W:client("Tank", { x = 52, y = 50, z = 7 })
    sup = W:client("Support", { x = 50, y = 51, z = 7 })
    W:bootAll()
    W:run(2000)
    leaderInto(1, 2) -- 53 -> 54 = portal -> 58,50
    W:run(250)
    W:step(tank.player, 1) -- 59,50
    assert.equal(59, tank.player.pos.x)
    W:run(8000)
    assert.is_true(sup.player.pos.x > 56, "takipci duvarin otesine gecmeli: " .. fake.pk(sup.player.pos))
    assert.are.same({}, W.failures)
  end)
end)
