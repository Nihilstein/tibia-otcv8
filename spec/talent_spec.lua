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

  for _, kind in ipairs({ "animated", "static" }) do
    it("text above an object (" .. kind .. "): all 4 walk there, use it once, then follow again", function()
      local tank, cls = party()
      local pos = { x = 56, y = 46, z = 7 }
      W.items[fake.pk(pos)] = { 2230 }
      W.talents = { [fake.pk(pos)] = "You found a hidden talent! Talent points: 1" }
      W.talentMiss = 2 -- the first two clicks are not taken
      W:mapText(pos, "Do you see me?", kind)
      W:run(25000)
      for _, cl in ipairs(cls) do
        assert.is_true((cl.talents or {})[fake.pk(pos)] == true, cl.name .. " did not take it")
        assert.is_true(#(cl.uses or {}) == 3, cl.name .. " uses " .. #(cl.uses or {})) -- stops at the reward
      end
      -- seen again later: nobody goes again
      W:mapText(pos, "Do you see me?", kind)
      local uses = 0
      W:run(5000)
      for _, cl in ipairs(cls) do
        uses = uses + #(cl.uses or {})
      end
      assert.equal(12, uses)
      for i = 2, 4 do
        assert.is_true(
          dist(cls[i].player.pos, tank.player.pos) <= 3,
          cls[i].name .. " not back with the leader: " .. tostring(cls[i].ctx.Party.Follow.status)
        )
      end
      assert.are.same({}, W.failures)
    end)
  end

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
