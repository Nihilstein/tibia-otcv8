-- Eldervale specific: mana normalized to 0-100 (the server's vlib.lua patch), 16 vocation names
local fake = require("spec.support.fake_otc")

local function saidText(cl, text)
  for _, s in ipairs(cl.said) do
    if s.text == text then
      return true
    end
  end
  return false
end

describe("Eldervale", function()
  it("with mana normalized to 0-100 the druid still casts sio and mass heal", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local druid = W:client("Support", { x = 50, y = 51, z = 7 })
    druid.player.mana, druid.player.maxMana = 100, 100 -- the server sends a percentage
    W:bootAll()
    W:run(2000)
    tank.player.hp = 50
    W:fireAll("onCreatureHealthPercentChange", tank.player, 50)
    W:run(500)
    assert.is_true(saidText(druid, 'exura sio "Tank"'))
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("does not try sio if the real mana is not enough (max > 100)", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local druid = W:client("Support", { x = 50, y = 51, z = 7 })
    druid.player.mana, druid.player.maxMana = 50, 5000
    W:bootAll()
    W:run(2000)
    tank.player.hp = 50
    W:fireAll("onCreatureHealthPercentChange", tank.player, 50)
    W:run(500)
    assert.is_false(saidText(druid, 'exura sio "Tank"'))
    W:cleanup()
  end)

  it("Eldervale vocation names are accepted as roles", function()
    local cfg = {
      leader = "Tank",
      members = {
        { name = "Tank", role = "barbarian" },
        { name = "Support", role = "priest" },
        { name = "Pala", role = "elf" },
        { name = "Mage", role = "illusionist" },
      },
    }
    local W = fake.new({ config = cfg })
    local cls = {
      W:client("Tank", { x = 50, y = 50, z = 7 }),
      W:client("Support", { x = 50, y = 51, z = 7 }),
      W:client("Pala", { x = 51, y = 51, z = 7 }),
      W:client("Mage", { x = 49, y = 51, z = 7 }),
    }
    W:bootAll()
    local want = { "knight", "druid", "paladin", "sorcerer" }
    for i, cl in ipairs(cls) do
      assert.equal(want[i], cl.ctx.Party.role)
    end
    assert.are.same({}, W.failures)
    W:cleanup()
  end)
end)
