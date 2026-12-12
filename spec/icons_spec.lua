-- On-screen control icons (on the leader)
local fake = require("spec.support.fake_otc")

describe("screen icons", function()
  local W, tank, druid
  before_each(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    druid = W:client("Support", { x = 50, y = 51, z = 7 })
    W:bootAll()
    W:run(500)
  end)
  after_each(function()
    W:cleanup()
  end)

  it("12 icons only on the leader, at the bottom edge and centered", function()
    local n = 0
    for _, w in pairs(tank.icons) do
      n = n + 1
      assert.is_true(w.opts.y >= 0.9)
      assert.is_true(w.opts.x > 0.2 and w.opts.x < 0.8)
      assert.is_false(w.opts.switchable)
    end
    assert.equal(12, n)
    assert.equal(38, tank.icons.party_mode.width) -- smaller than the default (50)
    assert.equal(38, tank.icons.party_mode.height)
    assert.equal("verdana-9px", tank.icons.party_mode.font)
    local dx = tank.icons.party_spread.opts.x - tank.icons.party_mode.opts.x
    assert.is_true(math.abs(dx - 0.0456) < 0.001) -- spacing proportional to the size
    assert.is_nil(next(druid.icons))
    assert.equal("MODE\nAUTO\n[F6]", tank.icons.party_mode.label)
  end)

  it("clicking an icon changes the leader control, reaches the follower, updates the color", function()
    tank.icons.party_stop.click()
    assert.equal("stop", tank.ctx.Party.store.ctl.mode)
    assert.equal("#00ff00", tank.icons.party_stop.color)
    W:run(600)
    assert.equal("stop", druid.ctx.Party.ctl().mode)
    tank.icons.party_stop.click() -- again: back to the previous mode
    assert.equal("auto", tank.ctx.Party.store.ctl.mode)
    assert.equal("#ff4040", tank.icons.party_stop.color)

    tank.icons.party_heal.click()
    assert.is_false(tank.ctx.Party.store.ctl.heal)
    assert.equal("#ff4040", tank.icons.party_heal.color)
    -- auto attack: on by default (green), click -> off, click -> on
    assert.equal("#00ff00", tank.icons.party_attack.color)
    tank.icons.party_attack.click()
    assert.is_false(tank.ctx.Party.store.ctl.attack)
    assert.equal("#ff4040", tank.icons.party_attack.color)
    tank.icons.party_attack.click()
    assert.is_true(tank.ctx.Party.store.ctl.attack)
    tank.icons.party_mode.click()
    assert.equal("MODE\nSTACK\n[F6]", tank.icons.party_mode.label)
    assert.are.same({}, W.failures)
  end)

  it("the icon updates too when changed via hotkey", function()
    tank.hotkeys.F10()
    assert.is_false(tank.ctx.Party.store.ctl.targetSync)
    assert.equal("#ff4040", tank.icons.party_targetSync.color)
  end)

  it("no icons when ui.icons=false", function()
    W:cleanup()
    local cfg = {}
    for k, v in pairs(fake.PARTY_CONFIG) do
      cfg[k] = v
    end
    cfg.ui = { icons = false }
    W = fake.new({ config = cfg })
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:bootAll()
    assert.is_nil(next(tank.icons))
  end)

  it("when a new icon is added the old saved positions reset, icons do not overlap", function()
    W:cleanup()
    -- previous version: 8 icons, their own (8-icon) positions saved in storage
    local old = { _icons = {} }
    for i, id in ipairs({ "mode", "spread", "chain", "stop", "targetSync", "buffs", "exeta", "heal" }) do
      old._icons["party_" .. id] = { x = 0.5 + (i - 4.5) * 0.0456, y = 0.97 }
    end
    W = fake.new({ config = fake.PARTY_CONFIG })
    local t = W:client("Tank", { x = 50, y = 50, z = 7 }, { storage = old })
    W:boot(t)
    local xs = {}
    for _, w in pairs(t.icons) do
      table.insert(xs, w.x)
    end
    table.sort(xs)
    for i = 2, #xs do
      assert.is_true(xs[i] - xs[i - 1] > 0.04, "overlap: " .. xs[i - 1] .. " " .. xs[i])
    end
    -- same icon set: the position moved by the user is kept
    t.ctx.storage._icons.party_mode.x = 0.1
    W:cleanup()
    W = fake.new({ config = fake.PARTY_CONFIG })
    local t2 = W:client("Tank", { x = 50, y = 50, z = 7 }, { storage = t.ctx.storage })
    W:boot(t2)
    assert.equal(0.1, t2.icons.party_mode.x)
  end)
end)
