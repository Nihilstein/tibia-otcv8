-- Tam otomatik rotasyon (65_auto): kalkan, potion/rune, ogrenilen esya, knight taunt + buff
local fake = require("spec.support.fake_otc")

local SPELLS = {
  ["utani hur"] = { id = 6, grp = 3, cd = 2000, gcd = 2000, mana = 60, kind = "haste", dur = 60000 },
  ["utani gran hur"] = { id = 39, grp = 3, cd = 2000, gcd = 2000, mana = 100, kind = "haste", dur = 60000 },
  ["utamo vita"] = { id = 44, grp = 3, cd = 2000, gcd = 2000, mana = 50, kind = "shield" },
  ["exori ico"] = { id = 61, grp = 1, cd = 2000, gcd = 2000, mana = 24, kind = "tek", dmg = 1, missile = false },
  ["exori gran ico"] = { id = 62, grp = 1, cd = 2000, gcd = 2000, kind = "tek", dmg = 1, missile = false },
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

  it("cantadaki bilinmeyen mana/heal rune'u look ile tanir, elle kullanmadan kendisi basar", function()
    world()
    W.runeDb[8888] = { kind = "mana", gain = 60 }
    W.itemNames[8888] = "12 mana runes"
    W.runeDb[8890] = { kind = "heal", heal = 50 }
    W.itemNames[8890] = "a healing rune (5 charges)"
    W.multiUse[7777] = true
    W.itemNames[7777] = "a rope"
    mage.inv[8888], mage.inv[8890], mage.inv[7777], mage.inv[3031] = 12, 5, 1, 100
    W:run(8000)
    local book = mage.ctx.Party.Book.book
    assert.equal("potmana", book["#8888"] and book["#8888"].kind)
    assert.is_nil(book["#7777"])
    assert.is_true((mage.looks or 0) <= 3, "look sayisi " .. tostring(mage.looks))
    mage.player.mana = 15
    W:run(3000)
    assert.is_true(castsBy(W, "Mage", "#8888") >= 1, "mana rune basmadi")
    assert.is_true(mage.player.mana >= 50)
    mage.player.hp = 30
    W:run(3000)
    assert.is_true(castsBy(W, "Mage", "#8890") >= 1, "heal rune basmadi")
    assert.equal(0, castsBy(W, "Mage", "#7777"))
    -- ikinci yuklemede yeniden look atmaz (karakter hafizasi)
    assert.are.same({}, W.failures)
  end)

  it("canta kapali: oyun basinda acip id'lere bakar, mana rune'u tanir, kapatir; sonra hotkey gibi basar", function()
    world()
    W.runeDb[2273] = { kind = "heal", heal = 50 }
    W.runeDb[8888] = { kind = "mana", gain = 60 }
    W.itemNames[8888] = "a mana rune"
    druid.inv[2273], druid.inv[8888] = 5, 5
    druid.bagClosed = true -- girisde canta kapali
    W:run(12000)
    assert.equal(1, druid.bagOpens or 0, "canta acilmadi")
    assert.is_true(druid.bagClosed, "canta kapatilmadi")
    assert.equal("potmana", druid.ctx.Party.Book.book["#8888"].kind)
    druid.player.hp = 30
    W:run(2000)
    assert.is_true(castsBy(W, "Support", "#2273") >= 1, "UH (canta kapali)")
    druid.player.mana = 20
    W:run(2000)
    assert.is_true(castsBy(W, "Support", "#8888") >= 1, "mana rune (canta kapali)")
    -- bitti: sunucu "Sorry, not possible." -> her saniye denemez
    druid.inv[8888] = 0
    druid.player.mana = 20
    local before = druid.hotkeyUses or 0
    W:run(10000)
    assert.is_true((druid.hotkeyUses or 0) - before <= 2, "bos deneme " .. ((druid.hotkeyUses or 0) - before))
    assert.are.same({}, W.failures)
  end)

  it(
    "en guclu tek hedef: uzun beklemesini 'exhausted'tan ogrenir, arada bir alt kademeyi atar, strike atmaz",
    function()
      world()
      W.spellDb["exori vis holy"] = { id = 500, grp = 1, cd = 20000, gcd = 2000, kind = "tek", dmg = 1 }
      W.spellDb["exori amp vis"] = { id = 149, grp = 1, cd = 2000, gcd = 2000, kind = "tek", dmg = 1, missile = false }
      W.spellDb["exori vis"] = { id = 88, grp = 1, cd = 2000, gcd = 2000, kind = "tek", dmg = 1 }
      local m = W:creature("Rat", { x = 52, y = 50, z = 7 }, "monster")
      m.hp = 1e9
      tank.ctx.g_game.attack(m)
      W:run(45000)
      local holy, amp = castsBy(W, "Mage", "exori vis holy"), castsBy(W, "Mage", "exori amp vis")
      assert.is_true(holy >= 2, "en guclu " .. holy)
      assert.is_true(amp >= 5, "arada alt kademe " .. amp)
      assert.equal(0, castsBy(W, "Mage", "exori vis"))
      local fails = 0
      for _, s in ipairs(mage.said) do
        if s.text == "exori vis holy" and s.failed then
          fails = fails + 1
        end
      end
      assert.is_true(fails <= 4, "exhausted denemesi " .. fails)
      assert.is_true((mage.ctx.Party.Book.book["exori vis holy"].cd or 0) >= 15000)
      assert.are.same({}, W.failures)
    end
  )

  it(
    "knight (lider) seviyesine gore: yanindaki canavara taunt, en guclu tek hedef (exori gran ico), savasta buff",
    function()
      world()
      local m = W:creature("Rat", { x = 50, y = 49, z = 7 }, "monster")
      m.hp = 1e9
      tank.ctx.g_game.attack(m)
      W:run(15000)
      assert.is_true(castsBy(W, "Tank", "exeta taunt") >= 2, "taunt")
      -- seviye 300: en guclu tek hedef (exori gran ico); dusuk seviye exori ico atilmaz
      assert.is_true(castsBy(W, "Tank", "exori gran ico") >= 2, "tek hedef")
      assert.equal(0, castsBy(W, "Tank", "exori ico"))
      local buffs = castsBy(W, "Tank", "utito tempo")
      assert.is_true(buffs >= 1 and buffs <= 2, "buff " .. buffs)
      -- seviye 150: exeta taunt (180) atilmaz
      local tauntsBefore = castsBy(W, "Tank", "exeta taunt")
      tank.player.level = 150
      W:run(6000)
      assert.equal(tauntsBefore, castsBy(W, "Tank", "exeta taunt"))
      assert.are.same({}, W.failures)
    end
  )
end)
