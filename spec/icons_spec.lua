-- Oyun ekrani kontrol ikonlari (liderde)
local fake = require("spec.support.fake_otc")

describe("ekran ikonlari", function()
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

  it("sadece liderde 11 ikon, alt kenarda ve ortada", function()
    local n = 0
    for _, w in pairs(tank.icons) do
      n = n + 1
      assert.is_true(w.opts.y >= 0.9)
      assert.is_true(w.opts.x > 0.2 and w.opts.x < 0.8)
      assert.is_false(w.opts.switchable)
    end
    assert.equal(11, n)
    assert.equal(38, tank.icons.party_mode.width) -- varsayilandan (50) kucuk
    assert.equal(38, tank.icons.party_mode.height)
    assert.equal("verdana-9px", tank.icons.party_mode.font)
    local dx = tank.icons.party_spread.opts.x - tank.icons.party_mode.opts.x
    assert.is_true(math.abs(dx - 0.0456) < 0.001) -- boyutla orantili aralik
    assert.is_nil(next(druid.icons))
    assert.equal("MOD\nAUTO\n[F6]", tank.icons.party_mode.label)
  end)

  it("ikona tiklamak lider kontrolunu degistirir, takipciye ulasir, renk guncellenir", function()
    tank.icons.party_stop.click()
    assert.equal("stop", tank.ctx.Party.store.ctl.mode)
    assert.equal("#00ff00", tank.icons.party_stop.color)
    W:run(600)
    assert.equal("stop", druid.ctx.Party.ctl().mode)
    tank.icons.party_stop.click() -- tekrar: onceki moda don
    assert.equal("auto", tank.ctx.Party.store.ctl.mode)
    assert.equal("#ff4040", tank.icons.party_stop.color)

    tank.icons.party_heal.click()
    assert.is_false(tank.ctx.Party.store.ctl.heal)
    assert.equal("#ff4040", tank.icons.party_heal.color)
    tank.icons.party_mode.click()
    assert.equal("MOD\nSTACK\n[F6]", tank.icons.party_mode.label)
    assert.are.same({}, W.failures)
  end)

  it("kisayol ile degisince ikon da guncellenir", function()
    tank.hotkeys.F10()
    assert.is_false(tank.ctx.Party.store.ctl.targetSync)
    assert.equal("#ff4040", tank.icons.party_targetSync.color)
  end)

  it("ui.icons=false ise ikon yok", function()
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

  it("yeni ikon eklenince eski kayitli yerler sifirlanir, ikonlar ust uste binmez", function()
    W:cleanup()
    -- onceki surum: 8 ikon, kendi (8'li) yerleri storage'da kayitli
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
      assert.is_true(xs[i] - xs[i - 1] > 0.04, "ust uste: " .. xs[i - 1] .. " " .. xs[i])
    end
    -- ayni ikon seti: kullanicinin tasidigi yer korunur
    t.ctx.storage._icons.party_mode.x = 0.1
    W:cleanup()
    W = fake.new({ config = fake.PARTY_CONFIG })
    local t2 = W:client("Tank", { x = 50, y = 50, z = 7 }, { storage = t.ctx.storage })
    W:boot(t2)
    assert.equal(0.1, t2.icons.party_mode.x)
  end)
end)
