-- In-game party setup (without JSON): Add this character / Make leader / Save
local fake = require("spec.support.fake_otc")

local function names(cl)
  local r = {}
  for _, m in ipairs(cl.ctx.Party.members) do
    r[#r + 1] = m.name .. ":" .. m.role
  end
  return table.concat(r, ",")
end

describe("party setup", function()
  local W
  before_each(function()
    W = fake.new() -- no config.json: first setup
  end)
  after_each(function()
    W:cleanup()
  end)

  local function four()
    local cls = {
      W:client("Nihilstein", { x = 50, y = 50, z = 7 }, { allowWarn = true }),
      W:client("Healer", { x = 50, y = 51, z = 7 }, { allowWarn = true }),
      W:client("Archer", { x = 51, y = 51, z = 7 }, { allowWarn = true }),
      W:client("Wizard", { x = 49, y = 51, z = 7 }, { allowWarn = true }),
    }
    cls[1].player.voc, cls[2].player.voc, cls[3].player.voc, cls[4].player.voc = 16, 10, 7, 13 -- EK, ED, RP, MS
    W:bootAll()
    W:run(500)
    return cls
  end

  it(
    "'Add this character' on every client + 'Make leader' on the leader -> party is set up, vocations automatic",
    function()
      local cls = four()
      assert.is_false(cls[1].ctx.Party.isMember)
      for _, cl in ipairs(cls) do
        assert.is_true(cl.ctx.Party.Setup.addMe())
        W:run(2500) -- save -> all 4 clients reload
      end
      assert.is_true(cls[1].ctx.Party.Setup.makeMeLeader())
      W:run(2500)
      for _, cl in ipairs(cls) do
        assert.is_true(cl.ctx.Party.isMember)
      end
      assert.is_true(cls[1].ctx.Party.isLeader)
      assert.equal("knight", cls[1].ctx.Party.role)
      assert.equal("druid", cls[2].ctx.Party.role)
      assert.equal("paladin", cls[3].ctx.Party.role)
      assert.equal("sorcerer", cls[4].ctx.Party.role)
      assert.equal("nihilstein", cls[4].ctx.Party.leaderKey)
      W:run(6000) -- party + following work
      assert.equal(3, cls[2].player.shield)
    end
  )

  it("adding the same character twice gives a single entry", function()
    local cls = four()
    cls[2].ctx.Party.Setup.addMe()
    W:run(2500)
    cls[2].ctx.Party.Setup.addMe()
    W:run(2500)
    assert.equal("Healer:druid", names(cls[2]))
  end)

  it("a real character named 'Tank' is not removed when another client adds itself", function()
    W:cleanup()
    W = fake.new({
      config = {
        leader = "Tank",
        members = { { name = "Tank", role = "knight" }, { name = "Nihilstein", role = "druid" } },
      },
    })
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 }, { allowWarn = true })
    local mage = W:client("Mage", { x = 50, y = 51, z = 7 }, { allowWarn = true })
    mage.player.voc = 1
    W:bootAll()
    W:run(500)
    assert.is_true(mage.ctx.Party.Setup.addMe())
    W:run(2500)
    assert.equal("tank", tank.ctx.Party.leaderKey)
    assert.is_true(tank.ctx.Party.isLeader)
    assert.equal("Tank:knight,Nihilstein:druid,Mage:sorcerer", names(mage))
  end)

  it(
    "does not save the same name on two rows or no names at all; with an empty leader the first name becomes leader",
    function()
      local cls = four()
      local S = cls[1].ctx.Party.Setup
      assert.is_false(S.save({ { name = "A", role = "knight" }, { name = "a", role = "druid" } }))
      assert.is_false(S.save({ { name = "", role = "knight" }, { name = "", role = "druid" } }))
      assert.is_true(S.save({ { name = "", role = "knight" }, { name = "B", role = "druid" } }))
      W:run(2500)
      assert.equal("b", cls[1].ctx.Party.leaderKey)
    end
  )

  it("Eldervale vocation ids map to the right role", function()
    local cls = four()
    local v = cls[1].ctx.Party.Setup.vocRole
    assert.equal("sorcerer", v(1))
    assert.equal("druid", v(14))
    assert.equal("paladin", v(11))
    assert.equal("knight", v(4))
    assert.is_nil(v(0))
  end)
end)
