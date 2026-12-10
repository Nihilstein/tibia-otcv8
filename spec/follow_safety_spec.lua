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
end)
