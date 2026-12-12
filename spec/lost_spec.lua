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
    W.deathDisconnect = true -- 8.6: olumde baglanti kopar, bot temizlenir (macro calismaz)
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
    assert.is_true(sup.player.shield ~= 0, "olmeden once partide")
    sup.player.hp, sup.player.shield = 0, 0 -- olum: sunucu partiden cikarir
    W:fireAll("onCreatureHealthPercentChange", sup.player, 0) -- olum paketi (baglanti kopmadan once)
    W:run(5000)
    assert.equal(1, sup.disconnects)
    assert.equal(1, sup.relogs)
    assert.equal(1, sup.deathWindowClosed)
    assert.equal(7, sup.player.pos.z) -- tapinak
    W:run(90000)
    assert.equal(6, sup.player.pos.z)
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 4, "uzaklik " .. dist(sup.player.pos, tank.player.pos))
    W:run(5000)
    assert.is_true(sup.player.shield ~= 0, "partiye geri katilmadi")
    assert.are.same({}, W.failures)
  end)

  it("olunce kasabada dogar, av alani sadece portalla bagli: kayitli rota ile portala gidip lidere doner", function()
    -- av alani x 10..60, kasaba x 100..140 (ayni kat, arasi duvar); kasabada portal 135,50 -> 20,50
    W = fake.new({ config = fake.PARTY_CONFIG })
    for x = 9, 141 do
      for y = 39, 61 do
        if x == 9 or x == 141 or y == 39 or y == 61 or (x >= 61 and x <= 99) then
          W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
        end
      end
    end
    W.portals[fake.pk({ x = 135, y = 50, z = 7 })] = { x = 20, y = 50, z = 7 }
    W.temple = { x = 105, y = 50, z = 7 }
    W.deathDisconnect = true
    local tank = W:client("Tank", { x = 130, y = 50, z = 7 })
    local sup = W:client("Support", { x = 128, y = 50, z = 7 })
    W:bootAll()
    W:run(3000)
    local function walkTank(dir, n)
      for _ = 1, n do
        local tries = 0
        while tries < 40 and not W:step(tank.player, dir) do
          W:run(50)
          tries = tries + 1
        end
        W:run(260)
      end
    end
    walkTank(1, 5) -- portala gir
    assert.equal(20, tank.player.pos.x)
    W:run(15000)
    assert.is_true(sup.player.pos.x < 61, "takipci portaldan gecmedi " .. fake.pk(sup.player.pos))
    walkTank(1, 15) -- av alaninda ilerle
    W:run(5000)
    -- liderin son gecis kaydi artik bu portali icermiyor (lider yeniden girdi / kayit doldu)
    tank.ctx.Party.state.tr = {}
    W:run(2000)
    sup.player.hp = 0
    W:fireAll("onCreatureHealthPercentChange", sup.player, 0)
    W:run(5000)
    assert.equal(1, sup.relogs)
    assert.is_true(sup.player.pos.x >= 100, "tapinakta degil")
    W:run(90000)
    assert.is_true(
      dist(sup.player.pos, tank.player.pos) <= 4,
      "lidere donmedi: " .. fake.pk(sup.player.pos) .. " " .. tostring(sup.ctx.Party.Follow.status)
    )
    assert.are.same({}, W.failures)
  end)
  -- oyunda: takipciler liderin yanina degil baska spawnlara gidiyordu (rota hafizasindaki yakin portal)
  it("ayni katta uzak lider: yakindaki baska spawn portalina girmez, yuruyerek gelir", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    for x = 55, 61 do
      for y = 38, 46 do
        if x == 55 or x == 61 or y == 38 or y == 46 then
          W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
        end
      end
    end
    W.portals[fake.pk({ x = 51, y = 52, z = 7 })] = { x = 58, y = 42, z = 7 }
    local tank = W:client("Tank", { x = 63, y = 48, z = 7 })
    local sup = W:client("Support", { x = 50, y = 51, z = 7 })
    W:bootAll()
    W:run(500)
    local F = sup.ctx.Party.Follow
    F.addRoute({
      kind = "portal",
      from = { x = 51, y = 51, z = 7 },
      enter = { x = 51, y = 52, z = 7 },
      to = { x = 58, y = 42, z = 7 },
    })
    F.plan = nil
    W:run(15000)
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 3, "uzaklik " .. dist(sup.player.pos, tank.player.pos))
    assert.are.same({}, W.failures)
  end)
end)
