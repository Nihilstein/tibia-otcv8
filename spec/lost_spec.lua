-- Kayip / olen takipci: lideri uzun yoldan arar, olunce yeniden girip geri doner
local fake = require("spec.support.fake_otc")
local dist = fake.dist

describe("kayip takipci", function()
  local W
  after_each(function()
    W:cleanup()
  end)

  it("lider ekran disinda cok uzakta (60+ adim): uzun yol yuruyup yanina gelir", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    local tank = W:client("Tank", { x = 20, y = 50, z = 7 })
    local sup = W:client("Support", { x = 140, y = 50, z = 7 })
    W:bootAll()
    W:run(60000)
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 4, "uzaklik " .. dist(sup.player.pos, tank.player.pos))
    assert.is_true(sup.longWalks >= 1)
    assert.are.same({}, W.failures)
  end)

  it("olunce yeniden girer, tapinaktan liderin merdivenini kullanip ust kata doner", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    W.temple = { x = 150, y = 50, z = 7 }
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local sup = W:client("Support", { x = 48, y = 50, z = 7 })
    W:bootAll()
    W:run(2000)
    -- lider merdivenden ust kata cikar, takipci de
    local stair = { x = 53, y = 50, z = 7 }
    W.stairs[fake.pk(stair)] = { x = 53, y = 49, z = 6 }
    for _ = 1, 3 do
      while W.now < tank.player.stepEnd do
        W:run(10)
      end
      W:step(tank.player, 1)
      W:run(220)
    end
    assert.equal(6, tank.player.pos.z)
    W:run(8000)
    assert.equal(6, sup.player.pos.z)
    -- takipci olur
    sup.player.hp = 0
    W:run(5000)
    assert.equal(1, sup.relogs)
    assert.equal(1, sup.deathWindowClosed)
    assert.equal(7, sup.player.pos.z) -- tapinak
    W:run(90000)
    assert.equal(6, sup.player.pos.z)
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 4, "uzaklik " .. dist(sup.player.pos, tank.player.pos))
    assert.are.same({}, W.failures)
  end)
end)
