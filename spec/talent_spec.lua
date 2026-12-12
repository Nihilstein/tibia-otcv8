-- Hidden talent (76_talent): "Do you see me?" above an object -> each member uses it once
local fake = require("spec.support.fake_otc")
local dist = fake.dist

describe("hidden talent", function()
  local W
  after_each(function()
    W:cleanup()
  end)

  local function party()
    W = fake.new({ config = fake.PARTY_CONFIG })
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local cls = {
      tank,
      W:client("Support", { x = 48, y = 50, z = 7 }),
      W:client("Pala", { x = 48, y = 51, z = 7 }),
      W:client("Mage", { x = 49, y = 52, z = 7 }),
    }
    W:bootAll()
    W:run(3000)
    return tank, cls
  end

  local function walk(cl, dir, n)
    for _ = 1, n do
      local tries = 0
      while tries < 40 and not W:step(cl.player, dir) do
        W:run(50)
        tries = tries + 1
      end
      W:run(260)
    end
  end

  for _, kind in ipairs({ "animated", "static" }) do
    it("text above an object (" .. kind .. "): the followers walk there, use it once, then follow again", function()
      local tank, cls = party()
      local pos = { x = 56, y = 46, z = 7 }
      W.items[fake.pk(pos)] = { 2230 }
      W.talents = { [fake.pk(pos)] = "You found a hidden talent! Talent points: 1" }
      W.talentMiss = 2 -- the first two clicks are not taken
      W:mapText(pos, "Do you see me?", kind)
      W:run(25000)
      for i = 2, 4 do
        local cl = cls[i]
        assert.is_true((cl.talents or {})[fake.pk(pos)] == true, cl.name .. " did not take it")
        assert.is_true(#(cl.uses or {}) == 3, cl.name .. " uses " .. #(cl.uses or {})) -- stops at the reward
      end
      -- the leader is played by hand (roam off): the bot never walks it
      assert.are.same({ x = 50, y = 50, z = 7 }, tank.player.pos)
      assert.equal(0, #(tank.uses or {}))
      -- seen again later: nobody goes again
      W:mapText(pos, "Do you see me?", kind)
      local uses = 0
      W:run(5000)
      for _, cl in ipairs(cls) do
        uses = uses + #(cl.uses or {})
      end
      assert.equal(9, uses)
      for i = 2, 4 do
        assert.is_true(
          dist(cls[i].player.pos, tank.player.pos) <= 3,
          cls[i].name .. " not back with the leader: " .. tostring(cls[i].ctx.Party.Follow.status)
        )
      end
      -- the user walks the leader next to it: it is used without walking
      walk(tank, 1, 5)
      walk(tank, 0, 3)
      W:run(6000)
      assert.is_true((tank.talents or {})[fake.pk(pos)] == true, "leader next to it did not use it")
      assert.are.same({ x = 55, y = 47, z = 7 }, tank.player.pos)
      assert.are.same({}, W.failures)
    end)
  end

  it("protection zone (teleport room / town): a text moves nobody", function()
    local _, cls = party()
    for x = 30, 70 do
      for y = 30, 70 do
        W.pzTiles[fake.pk({ x = x, y = y, z = 7 })] = true
      end
    end
    local before = {}
    for i, cl in ipairs(cls) do
      before[i] = fake.pk(cl.player.pos)
    end
    local pos = { x = 56, y = 46, z = 7 }
    W.items[fake.pk(pos)] = { 2230 }
    W:mapText(pos, "Do you see me?", "animated")
    W:run(8000)
    for i, cl in ipairs(cls) do
      assert.equal(before[i], fake.pk(cl.player.pos), cl.name .. " moved")
      assert.is_false(cl.ctx.Party.Talent.busy)
      assert.equal(0, #(cl.uses or {}))
    end
    assert.are.same({}, W.failures)
  end)

  it("the leader leaves through a portal while the followers are at a talent: they follow at once", function()
    local tank, cls = party()
    -- a talent nobody can reach (walled in)
    local pos = { x = 56, y = 46, z = 7 }
    W.items[fake.pk(pos)] = { 2230 }
    for dx = -1, 1 do
      for dy = -1, 1 do
        if dx ~= 0 or dy ~= 0 then
          W.blocked[fake.pk({ x = pos.x + dx, y = pos.y + dy, z = 7 })] = true
        end
      end
    end
    W.portals[fake.pk({ x = 50, y = 54, z = 7 })] = { x = 200, y = 200, z = 7 }
    W:mapText(pos, "Do you see me?", "animated")
    W:run(1500)
    walk(tank, 2, 4)
    assert.equal(200, tank.player.pos.x)
    W:run(12000)
    for i = 2, 4 do
      assert.is_true(
        dist(cls[i].player.pos, tank.player.pos) <= 4,
        cls[i].name .. " did not follow through the portal: " .. tostring(cls[i].ctx.Party.Follow.status)
      )
    end
    assert.are.same({}, W.failures)
  end)

  it("ordinary texts do nothing", function()
    local _, cls = party()
    W:mapText({ x = 52, y = 50, z = 7 }, "150", "animated")
    W:mapText({ x = 52, y = 50, z = 7 }, "Hello there", "static")
    W:run(3000)
    for _, cl in ipairs(cls) do
      assert.is_false(cl.ctx.Party.Talent.busy)
      assert.equal(0, #(cl.uses or {}))
    end
    assert.are.same({}, W.failures)
  end)
end)
