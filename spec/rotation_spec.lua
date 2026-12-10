-- Tam otomatik rotasyon (65_auto): kalkan, potion/rune, ogrenilen esya, knight taunt + buff
local fake = require("spec.support.fake_otc")

local SPELLS = {
  ["utani hur"] = { id = 6, grp = 3, cd = 2000, gcd = 2000, mana = 60, kind = "haste", dur = 60000 },
  ["utani gran hur"] = { id = 39, grp = 3, cd = 2000, gcd = 2000, mana = 100, kind = "haste", dur = 60000 },
  ["utamo vita"] = { id = 44, grp = 3, cd = 2000, gcd = 2000, mana = 50, kind = "shield" },
  ["exori ico"] = { id = 61, grp = 1, cd = 2000, gcd = 2000, mana = 24, kind = "tek", dmg = 1, missile = false },
  ["exeta taunt"] = { id = 93, grp = 3, cd = 2000, gcd = 2000, kind = "buff" },
  ["utito tempo"] = { id = 133, grp = 3, cd = 2000, gcd = 2000, mana = 200, kind = "buff" },
}

local function castsBy(W, name, w)
  local n = 0
  for _, c in ipairs(W.casts) do
    if c.by == name and (not w or c.w == w) then
      n = n + 1
    end
  end
  return n
end

describe("Oto rotasyon", function()
  local W, tank, druid, pala, mage
  local function world()
    W = fake.new({ config = fake.PARTY_CONFIG })
    W.spellDb = SPELLS
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    druid = W:client("Support", { x = 48, y = 52, z = 7 })
    pala = W:client("Pala", { x = 50, y = 52, z = 7 })
    mage = W:client("Mage", { x = 52, y = 52, z = 7 })
    for cl, voc in pairs({ [tank] = 4, [druid] = 2, [pala] = 3, [mage] = 1 }) do
      cl.player.voc, cl.player.level = voc, 300
      cl.player.mana, cl.player.maxMana = 100, 100 -- Eldervale: istemciye yuzde mana
      cl.player.realMana = 1e6
    end
    W:bootAll()
  end
  after_each(function()
    W:cleanup()
  end)

  it("utamo vita: mage hep acik tutar, paladin sadece can %30 altinda", function()
    world()
    W:run(8000)
    assert.equal(1, castsBy(W, "Mage", "utamo vita")) -- acik kaldikca tekrar atmaz
    assert.equal(0, castsBy(W, "Pala", "utamo vita"))
    assert.is_true(castsBy(W, "Pala", "utani hur") >= 1, "paladin haste (ek buyu)")
    assert.is_true(castsBy(W, "Mage", "utani gran hur") >= 1)
    pala.player.hp = 25
    W:run(3000)
    assert.equal(1, castsBy(W, "Pala", "utamo vita"))
    assert.are.same({}, W.failures)
  end)

  it("potion: can dusunce can potu (meslegine uymayani birakir), mana dusunce mana potu", function()
    world()
    W.runeDb[7591] = { kind = "heal", heal = 40, onlyVoc = 4 } -- great health: sadece knight
    W.runeDb[7618] = { kind = "heal", heal = 30 }
    W.runeDb[7620] = { kind = "mana", gain = 50 }
    pala.inv[7591], pala.inv[7618], pala.inv[7620] = 5, 5, 5
    W:run(6000)
    assert.equal(0, castsBy(W, "Pala", "#7618"))
    pala.player.hp = 45
    W:run(4000)
    assert.is_true(castsBy(W, "Pala", "#7618") >= 1)
    assert.equal(0, castsBy(W, "Pala", "#7591"))
    assert.equal("meslek", pala.ctx.Party.Book.book["#7591"].off)
    pala.player.mana = 20
    W:run(3000)
    assert.is_true(castsBy(W, "Pala", "#7620") >= 1)
    assert.is_true(pala.player.mana >= 50)
    assert.are.same({}, W.failures)
  end)

  it("elle kendine kullanilan bilinmeyen esya (mana rune) ogrenilir, sonra kendisi kullanir", function()
    world()
    W.runeDb[9999] = { kind = "mana", gain = 60 }
    mage.inv[9999] = 5
    W:run(3000)
    mage.player.mana = 20
    W:fire(mage, "onUseWith", mage.player.pos, 9999, mage.player, 0) -- oyuncu elle kullandi
    mage.castRune(9999, mage.player)
    W:run(2000)
    local e = mage.ctx.Party.Book.book["#9999"]
    assert.equal("potmana", e.kind)
    local before = castsBy(W, "Mage", "#9999")
    mage.player.mana = 10
    W:run(3000)
    assert.is_true(castsBy(W, "Mage", "#9999") > before)
    assert.are.same({}, W.failures)
  end)

  it("knight (lider) seviyesine gore: yanindaki canavara taunt, tek hedefe exori ico, savasta buff", function()
    world()
    local m = W:creature("Rat", { x = 50, y = 49, z = 7 }, "monster")
    m.hp = 1e9
    tank.ctx.g_game.attack(m)
    W:run(15000)
    assert.is_true(castsBy(W, "Tank", "exeta taunt") >= 2, "taunt")
    assert.is_true(castsBy(W, "Tank", "exori ico") >= 2, "tek hedef")
    local buffs = castsBy(W, "Tank", "utito tempo")
    assert.is_true(buffs >= 1 and buffs <= 2, "buff " .. buffs)
    -- seviye 150: exeta taunt (180) atilmaz
    local tauntsBefore = castsBy(W, "Tank", "exeta taunt")
    tank.player.level = 150
    W:run(6000)
    assert.equal(tauntsBefore, castsBy(W, "Tank", "exeta taunt"))
    assert.are.same({}, W.failures)
  end)
end)
