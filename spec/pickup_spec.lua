-- Box/Orb toplama (75_pickup): once lider (bossa + ulasabiliyorsa), yoksa en yakin takipci
local fake = require("spec.support.fake_otc")

local BOX, ORB = 32612, 35575

describe("Box/Orb toplama", function()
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

  it("lider bossa ve ulasabiliyorsa Box'i lider alir", function()
    setup()
    local box = { x = 54, y = 48, z = 7 }
    drop(box, BOX)
    W:run(5000)
    assert.equal("Tank", pickedBy(box))
    assert.are.same({}, W.failures)
  end)

  it("Orb karesi pathable degilse de ustune basar (yanina gelip durmaz)", function()
    W.itemNotPathable = true
    setup()
    local orb = { x = 54, y = 48, z = 7 }
    local box = { x = 47, y = 55, z = 7 }
    drop(orb, ORB)
    drop(box, BOX)
    W:run(8000)
    assert.equal("Tank", pickedBy(orb))
    assert.is_truthy(pickedBy(box), "Box alinmadi")
    assert.are.same({}, W.failures)
  end)

  it("lider elle yuruyorsa (tus) en yakin takipci alir", function()
    setup()
    local orb = { x = 54, y = 55, z = 7 } -- Pala'ya en yakin
    W:fire(tank, "onKeyDown", "Up") -- kullanici zaten tusla yuruyor
    W:run(100)
    drop(orb, ORB)
    W:run(5000, function()
      if W.now % 400 == 0 then
        W:fire(tank, "onKeyDown", "Up") -- kullanici tusa basiyor (yurumese de)
      end
    end)
    local by = pickedBy(orb)
    assert.is_truthy(by == "Pala" or by == "Support", "alan: " .. tostring(by))
    assert.are.same({}, W.failures)
  end)

  it("lider ulasamiyorsa (duvarin arkasi) ulasabilen en yakin takipci alir, tek kisi gider", function()
    -- lider x<=51 bolgesinde kapali: x=52 duvari y=40..60 boyunca, takipciler disarida
    for y = 30, 70 do
      W.blocked[fake.pk({ x = 47, y = y, z = 7 })] = true
    end
    for x = 1, 199 do
      if x ~= 47 then
        W.blocked[fake.pk({ x = x, y = 30, z = 7 })] = true
        W.blocked[fake.pk({ x = x, y = 70, z = 7 })] = true
      end
    end
    setup({ x = 45, y = 50, z = 7 }) -- duvarin solunda, 30 adimda donemez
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
  end)

  it("iki esya: ikisi de alinir, takipci sonra takibe doner", function()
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

  it("kapaliysa ya da STOP modunda kimse gitmez", function()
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
