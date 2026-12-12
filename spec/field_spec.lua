-- Fields (fire/poison/energy) on the way: followers walk through them; portals are still avoided
local fake = require("spec.support.fake_otc")
local dist = fake.dist

describe("fields on the way", function()
  local W
  after_each(function()
    W:cleanup()
  end)

  -- wall on x = 55 with one gap (55,50); followers west, the leader walks east through the gap
  local function world()
    W = fake.new({ config = fake.PARTY_CONFIG })
    W.itemNotPathable = true
    for y = 40, 60 do
      if y ~= 50 then
        W.blocked[fake.pk({ x = 55, y = y, z = 7 })] = true
      end
    end
    for x = 44, 66 do
      W.blocked[fake.pk({ x = x, y = 39, z = 7 })] = true
      W.blocked[fake.pk({ x = x, y = 61, z = 7 })] = true
    end
    for y = 39, 61 do
      W.blocked[fake.pk({ x = 44, y = y, z = 7 })] = true
      W.blocked[fake.pk({ x = 66, y = y, z = 7 })] = true
    end
    local tank = W:client("Tank", { x = 52, y = 50, z = 7 })
    local cls = {
      tank,
      W:client("Support", { x = 50, y = 50, z = 7 }),
      W:client("Pala", { x = 50, y = 51, z = 7 }),
      W:client("Mage", { x = 50, y = 49, z = 7 }),
    }
    W:bootAll()
    W:run(3000)
    tank.ctx.Party.setCtl("mode", "stop") -- the followers wait until the field is there
    W:run(1000)
    for _ = 1, 8 do
      local tries = 0
      while tries < 40 and not W:step(tank.player, 1) do
        W:run(50)
        tries = tries + 1
      end
      W:run(260)
    end
    assert.equal(60, tank.player.pos.x)
    return tank, cls
  end

  local function crossed(tank, cls)
    for i = 2, 4 do
      assert.is_true(
        cls[i].player.pos.x > 55 and dist(cls[i].player.pos, tank.player.pos) <= 4,
        cls[i].name
          .. " did not cross: "
          .. fake.pk(cls[i].player.pos)
          .. " "
          .. tostring(cls[i].ctx.Party.Follow.status)
      )
    end
    assert.are.same({}, W.failures)
  end

  it("a fire field in the only gap: the followers walk through it", function()
    local tank, cls = world()
    assert.is_true(cls[2].player.pos.x < 55)
    W.items[fake.pk({ x = 55, y = 50, z = 7 })] = { 1487 }
    tank.ctx.Party.setCtl("mode", "follow")
    W:run(12000)
    crossed(tank, cls)
  end)

  it("an unknown field (custom id) the leader walked through: learned, the followers cross it too", function()
    local tank, cls = world()
    W.items[fake.pk({ x = 55, y = 50, z = 7 })] = { 39999 }
    tank.ctx.Party.setCtl("mode", "follow")
    W:run(12000)
    crossed(tank, cls)
  end)

  it("an unknown not-pathable tile nobody walked through (possible portal) is not entered", function()
    local tank, cls = world()
    -- another gap with an unknown item; the known gap is closed
    W.blocked[fake.pk({ x = 55, y = 50, z = 7 })] = true
    W.blocked[fake.pk({ x = 55, y = 45, z = 7 })] = nil
    W.items[fake.pk({ x = 55, y = 45, z = 7 })] = { 39999 }
    tank.ctx.Party.setCtl("mode", "follow")
    W:run(12000)
    for i = 2, 4 do
      assert.is_true(cls[i].player.pos.x < 55, cls[i].name .. " entered it: " .. fake.pk(cls[i].player.pos))
    end
    assert.is_true(tank.player.pos.x > 55)
  end)

  it("a fire field (known id) in a gap nobody walked through yet: crossed", function()
    local tank, cls = world()
    W.blocked[fake.pk({ x = 55, y = 50, z = 7 })] = true
    W.blocked[fake.pk({ x = 55, y = 45, z = 7 })] = nil
    W.items[fake.pk({ x = 55, y = 45, z = 7 })] = { 1492 }
    tank.ctx.Party.setCtl("mode", "follow")
    W:run(15000)
    crossed(tank, cls)
  end)
end)
