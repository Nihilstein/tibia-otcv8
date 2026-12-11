-- Oto profil: buyu defteri (55_book) + oto kullanim (65_auto)
local fake = require("spec.support.fake_otc")

local SPELLS = {
  ["exori vis"] = { id = 88, grp = 1, cd = 2000, gcd = 2000, mana = 20, kind = "tek", dmg = 1 },
  ["exevo gran mas vis"] = { id = 24, grp = 1, cd = 40000, gcd = 4000, mana = 600, kind = "alan", dmg = 1, lvl = 55 },
  ["exori max vis"] = { id = 155, grp = 1, cd = 30000, gcd = 4000, mana = 100, kind = "tek", dmg = 1, lvl = 200 },
  ["exori magia"] = { id = 300, grp = 1, cd = 4000, gcd = 2000, mana = 50, kind = "tek", dmg = 1 }, -- custom
  ["exura vita"] = { id = 3, grp = 2, cd = 1000, gcd = 1000, mana = 160, kind = "heal", heal = 50, lvl = 30 },
  ["exura"] = { id = 1, grp = 2, cd = 1000, gcd = 1000, mana = 20, kind = "heal", heal = 10 },
}
local LIST = table.concat({
  "Spells for Level 8",
  "  exura - Light Healing : 20",
  "",
  "Spells for Level 12",
  "  exori vis - Energy Strike : 20",
  "  exori magia - Magia Strike : 50",
  "",

  "Spells for Level 30",
  "  exura vita - Ultimate Healing : 160",
  "",
  "Spells for Level 55",
  "  exevo gran mas vis - Rage of the Skies : 600",
  "",
  "Spells for Level 90",
  "  exori max vis - Ultimate Energy Strike : 100",
}, "\n")

local function said(cl, text)
  local n = 0
  for _, s in ipairs(cl.said) do
    if s.text == text then
      n = n + 1
    end
  end
  return n
end
local function castsBy(W, name, w)
  local n = 0
  for _, c in ipairs(W.casts) do
    if c.by == name and (not w or c.w == w) then
      n = n + 1
    end
  end
  return n
end

describe("Oto profil", function()
  local W, tank, mage
  local function world(o)
    o = o or {}
    local cfg = {}
    for k, v in pairs(fake.PARTY_CONFIG) do
      cfg[k] = v
    end
    -- ogrenme testleri: gomulu liste kapali, sunucu listesi "!spells" ile
    cfg.profile = o.profile or { builtin = false, askSpells = "!spells" }
    W = fake.new({ config = cfg })
    W.spellDb = o.spells or SPELLS
    W.spellList = LIST
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    mage = W:client("Mage", { x = 50, y = 52, z = 7 })
    mage.player.voc, mage.player.level = 1, 100
    mage.player.mana, mage.player.maxMana = 5000, 5000
    if o.prep then
      o.prep()
    end
    W:bootAll()
    W:run(6000) -- !spells 4 sn sonra
  end
  -- canavar: takipcinin (Mage) konumuna gore (formasyonda liderin arkasinda durur)
  local function monster(dx, dy)
    local p = mage.player.pos
    local m = W:creature("Rat", { x = p.x + dx, y = p.y + dy, z = 7 }, "monster")
    m.hp = 1e9
    return m
  end
  local function book()
    return mage.ctx.Party.Book.book
  end
  after_each(function()
    W:cleanup()
  end)

  it("!spells listesini okur; custom buyunun bekleme ms, grup, tek hedef ve manasini oyundan ogrenir", function()
    world()
    assert.equal(1, said(mage, "!spells"))
    assert.equal("liste", book()["exori magia"].src)
    local m = monster(0, -3)
    tank.ctx.g_game.attack(m)
    W:run(15000)
    local e = book()["exori magia"]
    assert.equal(4000, e.cd)
    assert.equal(1, e.grp)
    assert.equal("tek", e.kind)
    assert.equal(50, e.mana)
    assert.is_true(castsBy(W, "Mage", "exori magia") >= 2)
    -- 4 sn bekleme: 15 sn'de en fazla 4 kez
    assert.is_true(castsBy(W, "Mage", "exori magia") <= 4)
    assert.are.same({}, W.failures)
  end)

  it("alan buyusu: tek canavarda atilmaz, 3+ canavarda atilir (baska oyuncu olsa da)", function()
    world()
    W:creature("Yabanci", { x = 53, y = 53, z = 7 }, "player")
    local m = monster(0, -3)
    tank.ctx.g_game.attack(m)
    W:run(8000)
    assert.equal(0, castsBy(W, "Mage", "exevo gran mas vis"))
    monster(-1, -2)
    monster(1, -2)
    monster(1, -1)
    W:run(8000)
    assert.is_true(castsBy(W, "Mage", "exevo gran mas vis") >= 1)
    assert.are.same({}, W.failures)
  end)

  it("seviye yetmiyor -> kapanir, tekrar denemez; seviye atlayinca yeniden dener", function()
    world()
    local m = monster(0, -3)
    tank.ctx.g_game.attack(m)
    W:run(20000)
    assert.equal(1, said(mage, "exori max vis"))
    assert.equal("seviye", book()["exori max vis"].off)
    mage.player.level = 101
    W:run(5000)
    assert.equal(2, said(mage, "exori max vis"))
    assert.are.same({}, W.failures)
  end)

  it("istemci tablosundaki ama sunucuda olmayan kelime 2-3 denemede 'etkisiz' olur; listedeki hic kapanmaz", function()
    world()
    -- listede degil, istemci tablosundan (standart buyu sanildi), sunucu tanimiyor
    mage.ctx.Party.Book.importClient(
      "    ['Yalan'] = {id = 999, words = 'exori yalan', exhaustion = 2000, premium = true, type = 'Instant', "
        .. "icon = 'x', mana = 10, level = 20, soul = 0, group = {[1] = 2000}, vocations = {1, 5}},"
    )
    local m = monster(0, -3)
    tank.ctx.g_game.attack(m)
    W:run(30000)
    -- ilk deneme sunucunun bekleme bildirimi gonderdigi bilinmeden olabilir (sayilmaz)
    local n = said(mage, "exori yalan")
    local ye = book()["exori yalan"]
    assert.is_true(
      n >= 2 and n <= 5, -- bekleme bildirimi yoksa: 5 sessiz denemede birakir
      "deneme "
        .. n
        .. " src "
        .. tostring(ye.src)
        .. " miss "
        .. tostring(ye.miss)
        .. " ok "
        .. tostring(ye.ok)
        .. " cd "
        .. tostring(ye.cd)
        .. " grp "
        .. tostring(ye.grp)
    )
    W:run(10000)
    assert.equal(n, said(mage, "exori yalan"))
    assert.equal("etkisiz", book()["exori yalan"].off)
    assert.are.same({}, W.failures)
  end)

  it("kendi cani: dusukte en guclu, ortada en ucuz heal", function()
    world()
    mage.player.hp = 40
    W:run(600)
    assert.equal(1, castsBy(W, "Mage", "exura vita"))
    mage.player.hp = 75
    W:run(1500)
    assert.is_true(castsBy(W, "Mage", "exura") >= 1)
    assert.equal(1, castsBy(W, "Mage", "exura vita"))
    assert.are.same({}, W.failures)
  end)

  it("rune: hedef buyu menzili disinda tek hedef rune, kumede alan rune", function()
    world({
      spells = { ["exura"] = SPELLS["exura"] },
      prep = function()
        W.runeDb[3155] = { grp = 1, gcd = 2000, kind = "tek", dmg = 1 }
        W.runeDb[3191] = { grp = 1, gcd = 2000, kind = "alan", dmg = 1, missile = true, radius = 2 }
        mage.inv[3155], mage.inv[3191] = 50, 50
      end,
    })
    local m = monster(0, -6)
    tank.ctx.g_game.attack(m)
    W:run(6000)
    assert.is_true(castsBy(W, "Mage", "#3155") >= 1)
    assert.equal(0, castsBy(W, "Mage", "#3191"))
    monster(-1, -6)
    monster(1, -6)
    W:run(6000)
    assert.is_true(castsBy(W, "Mage", "#3191") >= 1)
    assert.are.same({}, W.failures)
  end)

  it("Oto saldiri kapaliyken kimse saldirmaz; acinca lider (knight) de takipci de saldirir", function()
    world()
    tank.player.voc, tank.player.level = 4, 100
    local m = monster(0, -3)
    tank.ctx.Party.setCtl("attack", false)
    tank.ctx.g_game.attack(m)
    W:run(10000)
    assert.equal(0, castsBy(W, "Tank", "exori vis"))
    assert.is_truthy(tank.ctx.Party.Book.book["exori vis"])
    assert.equal(0, castsBy(W, "Mage", "exori vis"))
    tank.ctx.Party.setCtl("attack", true)
    W:run(6000)
    assert.is_true(castsBy(W, "Mage", "exori vis") >= 1)
    assert.is_true(castsBy(W, "Tank", "exori vis") >= 1)
    assert.are.same({}, W.failures)
  end)

  it(
    "oyundaki kosullar: mana 0-100 gelir, custom buyu bekleme bildirimi yollamaz, araya 'level' mesaji girer",
    function()
      world({
        spells = {
          ["utani hur"] = { id = 6, grp = 3, cd = 2000, gcd = 2000, mana = 60, kind = "haste", dur = 5000 },
          ["exori san"] = { grp = 1, mana = 16, kind = "tek", dmg = 1, nocd = true }, -- custom: bildirim yok
          ["exori con"] = {
            id = 111,
            grp = 1,
            cd = 6000,
            gcd = 2000,
            mana = 20,
            kind = "tek",
            dmg = 1,
            after = "Nihil advanced from Level 500 to Level 501.",
          },
        },
        prep = function()
          W.spellList = "Spells for Level 14\nutani hur - Haste : 60\n\nSpells for Level 40\n"
            .. "exori san - Divine Missile : 16\n\nSpells for Level 50\nexori con - Strong Spear : 20"
          mage.player.mana, mage.player.maxMana = 40, 100 -- yuksek statli OTX: istemciye yuzde
          mage.player.realMana = 1e6
        end,
      })
      local m = monster(0, -3)
      tank.ctx.g_game.attack(m)
      W:run(30000, function()
        mage.player.mana = 40 -- yuzde sabit kalir (gercek mana cok buyuk)
      end)
      assert.is_true(castsBy(W, "Mage", "utani hur") >= 2, "haste")
      assert.is_true(castsBy(W, "Mage", "exori san") >= 5, "exori san " .. castsBy(W, "Mage", "exori san"))
      assert.is_nil(book()["exori san"].off)
      assert.is_nil(book()["exori con"].off)
      -- level mesajindan sonra da atilir; bosuna "exhausted" denemesi az
      assert.is_true(castsBy(W, "Mage", "exori con") >= 4, "exori con " .. castsBy(W, "Mage", "exori con"))
      assert.is_true(said(mage, "exori con") <= castsBy(W, "Mage", "exori con") + 3, "exhausted spam")
      assert.are.same({}, W.failures)
    end
  )

  local function fixture(name)
    local f = assert(io.open("spec/fixtures/" .. name))
    local txt = f:read("*a")
    f:close()
    return txt
  end

  it("Eldervale !spells (knight + paladin): seviye, mana, yuzde mana, grup ve tur tahmini", function()
    world()
    local B = mage.ctx.Party.Book
    assert.equal(27, B.parseList(fixture("eldervale_spells_knight.txt")))
    local bk = B.book
    assert.equal(100, bk["exori fury"].lvl)
    assert.equal(81, bk["exori fury"].mana)
    assert.equal(1, bk["exori fury"].grp)
    assert.equal(95, bk["utevo mana"].manaPct)
    assert.is_nil(bk["utevo mana"].mana)
    assert.equal(25, bk["exeta taunt"].manaPct)
    assert.equal("alan", bk["exori gran mas hur"].kind)
    assert.equal("alan", bk["exori mas sworda"].kind)
    assert.equal("alan", bk["exevo mas blood"].kind)
    assert.equal(1, bk["utori kor"].grp)
    assert.equal("tek", bk["utori kor"].kind)
    assert.equal(2, bk["exura gran ico"].grp)
    assert.equal(250, bk["exura gran ico"].lvl)
    assert.equal(2500, bk["exori mas sworda"].lvl)
    assert.equal(23, B.parseList(fixture("eldervale_spells_paladin.txt")))
    assert.equal(2000, bk["exevo holyfire"].lvl) -- buyuk harfli satir
    assert.equal(2, bk["exura san"].grp)
    assert.is_nil(bk["exana vis"].grp) -- tedavi: oto kullanilmaz
    assert.is_nil(bk["utevo lux"].grp)
    assert.equal("alan", bk["exori mas royal stars"].kind)
    assert.are.same({}, W.failures)
  end)

  it("yakin dovus: mermisiz tek hedef vurus 'tek', kelimeden tek sanilan alan buyusu 'alan' ogrenilir", function()
    world({
      spells = {
        ["exori ico"] = { id = 61, grp = 1, cd = 6000, gcd = 2000, mana = 24, kind = "tek", dmg = 1, missile = false },
        ["exori fury"] = { id = 400, grp = 1, cd = 8000, gcd = 2000, mana = 81, kind = "alan", dmg = 1, radius = 3 },
      },
      prep = function()
        W.spellList = "Spells for Level 16\nexori ico - Brutal Strike : 24\n\n"
          .. "Spells for Level 100\nexori fury - Ultimate Groundshaker : 81"
      end,
    })
    assert.equal("tek", book()["exori fury"].kind) -- kelimeden tahmin (yanlis)
    local m = monster(0, -1)
    monster(-1, -1)
    monster(1, -1)
    tank.ctx.g_game.attack(m)
    W:run(40000)
    assert.equal("alan", book()["exori fury"].kind)
    assert.is_true(book()["exori fury"].kindLearned)
    assert.equal("tek", book()["exori ico"].kind)
    assert.is_true(book()["exori ico"].kindLearned)
    assert.are.same({}, W.failures)
  end)

  it("istemci buyu tablosundan meslegine uygun buyuleri alir", function()
    world()
    local B = mage.ctx.Party.Book
    local n = B.importClient(table.concat({
      "    ['Energy Strike'] = {id = 88,  words = 'exori vis', exhaustion = 2000, premium = true, type = 'Instant', "
        .. "icon = 'energystrike', mana = 20, level = 12, soul = 0, group = {[1] = 2000}, vocations = {1, 2, 5, 6}},",
      "    ['Berserk'] = {id = 80, words = 'exori', exhaustion = 4000, premium = true, type = 'Instant', "
        .. "icon = 'berserk', mana = 115, level = 35, soul = 0, group = {[1] = 2000}, vocations = {4, 8}},",
    }, "\n"))
    assert.equal(1, n)
    assert.is_nil(B.book["exori"])
    assert.are.same(2000, B.book["exori vis"].gcd)
  end)
  it("Eldervale !spells (druid + sorcerer): destek buyuleri saldiri sanilmaz", function()
    world()
    local B = mage.ctx.Party.Book
    assert.equal(38, B.parseList(fixture("eldervale_spells_druid.txt")))
    local bk = B.book
    assert.are_not.equal(1, bk["exevo grav vita"].grp) -- Wild Growth: yol kapatir
    assert.are_not.equal(1, bk["utura mas sio"].grp)
    assert.equal(2, bk["exura sio"].grp)
    assert.equal("yon", bk["exevo gran frigo hur"].kind)
    assert.equal("alan", bk["exevo gran mas tera"].kind)
    assert.equal("tek", bk["utori pox"].kind)
    assert.equal(2000, bk["exevo max frostquake"].lvl)
    assert.equal(38, B.parseList(fixture("eldervale_spells_sorcerer.txt")))
    assert.are_not.equal(1, bk["utori mas sio"].grp) -- Enchant Party
    assert.equal("yon", bk["exevo vis lux"].kind)
    assert.equal("yon", bk["exevo gran vis lux"].kind)
    assert.equal("tek", bk["exori amp vis"].kind)
    assert.equal("alan", bk["exevo gran mas flam"].kind)
    assert.are.same({}, W.failures)
  end)

  it("sunucu grup 1 dese bile Wild Growth / parti buyusu saldirida atilmaz", function()
    world({
      spells = {
        ["exevo grav vita"] = { id = 105, grp = 1, cd = 2000, gcd = 2000, mana = 220, kind = "alan", dmg = 0 },
        ["utori mas sio"] = { id = 500, grp = 1, cd = 2000, gcd = 2000, mana = 600, kind = "alan", dmg = 0 },
        ["exevo gran mas tera"] = { id = 56, grp = 1, cd = 4000, gcd = 2000, mana = 800, kind = "alan", dmg = 1 },
      },
      prep = function()
        W.spellList = "Spells for Level 27\nexevo grav vita - Wild Growth : 220\n\n"
          .. "Spells for Level 55\nexevo gran mas tera - Wrath of Nature : 800\n\n"
          .. "Spells for Level 600\nutori mas sio - Enchant Party : 600"
      end,
    })
    local bk = book()
    bk["exevo grav vita"].grp, bk["exevo grav vita"].grpLearned = 1, true -- eski defter / sunucu
    bk["utori mas sio"].grp, bk["utori mas sio"].kind = 1, "alan"
    local m = monster(0, -1)
    monster(-1, -1)
    monster(1, -1)
    tank.ctx.g_game.attack(m)
    W:run(20000)
    assert.equal(0, castsBy(W, "Mage", "exevo grav vita"))
    assert.equal(0, castsBy(W, "Mage", "utori mas sio"))
    assert.is_true(castsBy(W, "Mage", "exevo gran mas tera") >= 2)
    assert.are.same({}, W.failures)
  end)

  it("gomulu meslek listesi: !spells yok; seviyeye gore haste, 1 canavar tek hedef, 2+ alan", function()
    world({
      profile = {}, -- varsayilan: gomulu liste, !spells sorulmaz
      spells = {
        ["utani gran hur"] = { id = 39, grp = 3, cd = 2000, gcd = 2000, mana = 100, kind = "haste", dur = 60000 },
        ["utamo vita"] = { id = 44, grp = 3, cd = 2000, gcd = 2000, mana = 50, kind = "shield" },
        ["exori tera"] = { id = 113, grp = 1, cd = 2000, gcd = 2000, mana = 20, kind = "tek", dmg = 1 },
        ["utori pox"] = { id = 142, grp = 1, cd = 2000, gcd = 2000, mana = 30, kind = "tek", dmg = 1 },
        ["exevo tera hur"] = { id = 120, grp = 1, cd = 4000, gcd = 2000, mana = 210, kind = "alan", dmg = 1 },
        ["exevo gran mas tera"] = { id = 56, grp = 1, cd = 4000, gcd = 2000, mana = 800, kind = "alan", dmg = 1 },
        ["exevo grav vita"] = { id = 105, grp = 1, cd = 2000, gcd = 2000, mana = 220, kind = "alan", dmg = 0 },
      },
      prep = function()
        W.spellList = nil
        mage.player.voc, mage.player.level = 2, 50 -- druid (Eldervale 2/6/10/14), Wrath of Nature 55
      end,
    })
    local function attacks(list)
      local n = 0
      for _, w in ipairs(list) do
        n = n + castsBy(W, "Mage", w)
      end
      return n
    end
    assert.equal(0, said(mage, "!spells"))
    local n = 0
    for _ in pairs(book()) do
      n = n + 1
    end
    assert.equal(39, n) -- 38 liste + utamo vita
    W:run(3000)
    assert.is_true(castsBy(W, "Mage", "utani gran hur") >= 1, "haste")
    assert.is_true(castsBy(W, "Mage", "utamo vita") >= 1, "magic shield")
    local m = monster(0, -2)
    tank.ctx.g_game.attack(m)
    W:run(8000)
    -- en guclu tek hedef (utori pox, 50); dusuk seviye strike karistirmaz
    assert.is_true(castsBy(W, "Mage", "utori pox") >= 2, "tek hedef")
    assert.equal(0, castsBy(W, "Mage", "exori tera"))
    assert.equal(0, castsBy(W, "Mage", "exevo tera hur"))
    monster(-1, -2)
    monster(1, -2)
    W:run(8000)
    -- seviye 50'de alan buyusu yok, dalga kullanilmaz (profile.waves)
    assert.equal(0, castsBy(W, "Mage", "exevo tera hur"))
    assert.equal(0, attacks({ "exori tera" }))
    assert.equal(0, castsBy(W, "Mage", "exevo gran mas tera")) -- seviye 50 < 55
    assert.equal(0, castsBy(W, "Mage", "exevo grav vita"))
    mage.player.level = 60
    W:run(15000)
    assert.is_true(castsBy(W, "Mage", "exevo gran mas tera") >= 1, "seviye atlayinca alan")
    assert.are.same({}, W.failures)
  end)

  it("takipci arkada (4-5 kare): lider etrafindaki kumeye UE atar; parti vuruslari tek hedefi 'alan' yapmaz", function()
    world({
      profile = {},
      spells = {
        ["exori vis"] = { id = 88, grp = 1, cd = 2000, gcd = 2000, mana = 20, kind = "tek", dmg = 1 },
        ["exori amp vis"] = { id = 149, grp = 1, cd = 8000, gcd = 2000, kind = "tek", dmg = 1, missile = false },
        ["exevo gran mas vis"] = { id = 24, grp = 1, cd = 4000, gcd = 2000, kind = "alan", dmg = 1, radius = 5 },
        ["exevo gran mas flam"] = { id = 150, grp = 1, cd = 4000, gcd = 2000, kind = "alan", dmg = 1, radius = 5 },
      },
      prep = function()
        W.spellList = nil
        mage.player.voc, mage.player.level = 0, 100 -- config: Mage = sorcerer
      end,
    })
    -- once tek canavar: baska uyeler de baska canavara vuruyor (can dususu karisir)
    local other = monster(-6, -4)
    local m = monster(2, -4)
    tank.ctx.g_game.attack(m)
    local tick = 0
    W:run(20000, function()
      tick = tick + 1
      if tick % 50 == 0 then
        other.hp = other.hp - 1
        W:fireAll("onCreatureHealthPercentChange", other, other.hp)
      end
    end)
    assert.equal("tek", book()["exori amp vis"].kind)
    assert.is_true(castsBy(W, "Mage", "exori amp vis") >= 2)
    -- kume: hepsi takipciden 4-5 kare (3 karelik "yakin" sayimina girmez), UE yaricapi 5
    monster(1, -4)
    monster(3, -4)
    monster(2, -5)
    local before = castsBy(W, "Mage", "exevo gran mas vis") + castsBy(W, "Mage", "exevo gran mas flam")
    W:run(10000)
    local after = castsBy(W, "Mage", "exevo gran mas vis") + castsBy(W, "Mage", "exevo gran mas flam")
    assert.is_true(after - before >= 2, "UE atmadi: " .. (after - before))
    assert.are.same({}, W.failures)
  end)

  it("8.6 istemci meslek gondermez (vocation 0): liste config rolunden yuklenir", function()
    world({
      profile = {},
      spells = { ["utani gran hur"] = { id = 39, grp = 3, cd = 2000, gcd = 2000, mana = 100, kind = "haste" } },
      prep = function()
        W.spellList = nil
        mage.player.voc, mage.player.level = 0, 100 -- config: Mage = sorcerer
      end,
    })
    assert.is_truthy(book()["exevo gran mas flam"])
    assert.is_truthy(book()["utani gran hur"])
    W:run(3000)
    assert.is_true(castsBy(W, "Mage", "utani gran hur") >= 1)
    assert.are.same({}, W.failures)
  end)
end)
