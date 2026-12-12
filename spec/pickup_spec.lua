-- Box/Orb pickup (75_pickup): the leader first (if idle + can reach it), otherwise the nearest follower
local fake = require("spec.support.fake_otc")

local BOX, ORB = 32612, 35575

describe("Box/Orb pickup", function()
  local W, tank, sup, pala
  before_each(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
  end)
  after_each(function()
    W:cleanup()
  end)

  local function setup(tankPos)
    tank = W:client("Tank", tankPos or { x = 50, y = 50, z = 7 })
    sup = W:client("Support", { x = 48, y = 52, z = 7 })
    pala = W:client("Pala", { x = 52, y = 52, z = 7 })
    W:bootAll()
    W:run(3000)
  end
  local function drop(pos, id)
    W.items[fake.pk(pos)] = { id }
  end
  local function pickedBy(pos)
    for _, p in ipairs(W.picked) do
      if p.at == fake.pk(pos) then
        return p.by
      end
    end
  end

  it("the leader picks up the Box if idle and able to reach it", function()
    setup()
    local box = { x = 54, y = 48, z = 7 }
    drop(box, BOX)
    W:run(5000)
    assert.equal("Tank", pickedBy(box))
    assert.are.same({}, W.failures)
  end)

  it("steps onto the Orb tile even if it is not pathable (does not stop next to it)", function()
    W.itemNotPathable = true
    setup()
    local orb = { x = 54, y = 48, z = 7 }
    local box = { x = 47, y = 55, z = 7 }
    drop(orb, ORB)
    drop(box, BOX)
    W:run(8000)
    assert.equal("Tank", pickedBy(orb))
    assert.is_truthy(pickedBy(box), "Box not picked up")
    assert.are.same({}, W.failures)
  end)

  it("if the leader walks manually (keys) the nearest follower picks it up", function()
    setup()
    local orb = { x = 54, y = 55, z = 7 } -- closest to Pala
    W:fire(tank, "onKeyDown", "Up") -- the user is already walking with keys
    W:run(100)
    drop(orb, ORB)
    W:run(5000, function()
      if W.now % 400 == 0 then
        W:fire(tank, "onKeyDown", "Up") -- the user presses a key (even if not walking)
      end
    end)
    local by = pickedBy(orb)
    assert.is_truthy(by == "Pala" or by == "Support", "picked by: " .. tostring(by))
    assert.are.same({}, W.failures)
  end)

  it(
    "if the leader cannot reach it (behind a wall) the nearest follower that can picks it up, only one goes",
    function()
      -- the leader is enclosed in the x<=51 area: wall at x=52 along y=40..60, followers outside
      for y = 30, 70 do
        W.blocked[fake.pk({ x = 47, y = y, z = 7 })] = true
      end
      for x = 1, 199 do
        if x ~= 47 then
          W.blocked[fake.pk({ x = x, y = 30, z = 7 })] = true
          W.blocked[fake.pk({ x = x, y = 70, z = 7 })] = true
        end
      end
      setup({ x = 45, y = 50, z = 7 }) -- left of the wall, cannot get around within 30 steps
      local box = { x = 52, y = 49, z = 7 }
      drop(box, BOX)
      local chasers = {}
      W:run(6000, function()
        for _, cl in ipairs({ sup, pala }) do
          if cl.ctx.Party.Pickup.busy then
            chasers[cl.name] = true
          end
        end
      end)
      assert.equal("Pala", pickedBy(box))
      assert.is_nil(chasers.Support)
      assert.are.same({}, W.failures)
    end
  )

  it("two items: both are picked up, the follower then returns to following", function()
    setup()
    drop({ x = 53, y = 49, z = 7 }, BOX)
    drop({ x = 47, y = 54, z = 7 }, ORB)
    W:run(10000)
    assert.is_not_nil(pickedBy({ x = 53, y = 49, z = 7 }))
    assert.is_not_nil(pickedBy({ x = 47, y = 54, z = 7 }))
    assert.is_false(sup.ctx.Party.Pickup.busy)
    assert.is_false(pala.ctx.Party.Pickup.busy)
    assert.are.same({}, W.failures)
  end)

  it("nobody goes when it is off or in STOP mode", function()
    setup()
    tank.ctx.Party.setCtl("pickup", false)
    W:run(600)
    local box = { x = 54, y = 48, z = 7 }
    drop(box, BOX)
    W:run(4000)
    assert.is_nil(pickedBy(box))
    tank.ctx.Party.setCtl("pickup", true)
    tank.ctx.Party.setCtl("mode", "stop")
    W:run(4000)
    assert.is_nil(pickedBy(box))
    assert.are.same({}, W.failures)
  end)
end)
