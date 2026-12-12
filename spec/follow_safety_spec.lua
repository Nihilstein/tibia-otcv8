-- A follower must not enter a portal/stairs unintentionally (problem in an earlier version)
local fake = require("spec.support.fake_otc")

local FAR = 70 -- portal destinations x >= 80

describe("follow safety", function()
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

  it("if the short path goes through a portal it does not enter it, it walks around", function()
    -- corridor y=50 (walls at y=49 and y=51, x=45..49), portal in the middle; the long way goes around the top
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

  it("if the leader is surrounded by portals it does not pick a portal tile as its spot", function()
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    tank.player.dir = 0 -- facing north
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

  -- the leader enters a portal on purpose: the follower must enter too (in game: Tank entered, Nihilstein did not)
  local function leaderInto(dir, steps)
    for _ = 1, steps do
      W:run(250)
      W:step(tank.player, dir)
    end
    W:run(50) -- teleport
  end

  it("when the leader enters a portal the follower enters too (destination far, off screen)", function()
    W.portals[fake.pk({ x = 54, y = 50, z = 7 })] = { x = 120, y = 120, z = 7 }
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    sup = W:client("Support", { x = 48, y = 51, z = 7 })
    W:bootAll()
    W:run(2000)
    leaderInto(1, 4) -- 51,52,53 -> 54 = portal
    assert.equal(120, tank.player.pos.x)
    W:run(8000)
    assert.is_true(fake.dist(sup.player.pos, tank.player.pos) <= 3, "follower " .. fake.pk(sup.player.pos))
    assert.are.same({}, W.failures)
  end)

  it("if the portal leads to a visible place that is cut off by a wall the follower uses the portal", function()
    for y = 1, 199 do
      W.blocked[fake.pk({ x = 56, y = y, z = 7 })] = true -- solid wall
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
    assert.is_true(sup.player.pos.x > 56, "follower must get past the wall: " .. fake.pk(sup.player.pos))
    assert.are.same({}, W.failures)
  end)
end)
