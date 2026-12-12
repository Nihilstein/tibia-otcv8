-- Auto profile: spell book (55_book) + automatic use (65_auto)
local fake = require("spec.support.fake_otc")

local SPELLS = {
  ["exori vis"] = { id = 88, grp = 1, cd = 2000, gcd = 2000, mana = 20, kind = "single", dmg = 1 },
  ["exevo gran mas vis"] = { id = 24, grp = 1, cd = 40000, gcd = 4000, mana = 600, kind = "area", dmg = 1, lvl = 55 },
  ["exori max vis"] = { id = 155, grp = 1, cd = 30000, gcd = 4000, mana = 100, kind = "single", dmg = 1, lvl = 200 },
  ["exori magia"] = { id = 300, grp = 1, cd = 4000, gcd = 2000, mana = 50, kind = "single", dmg = 1 }, -- custom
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

describe("Auto profile", function()
  local W, tank, mage
  local function world(o)
    o = o or {}
    local cfg = {}
    for k, v in pairs(fake.PARTY_CONFIG) do
      cfg[k] = v
    end
    -- learning tests: built-in list off, server list via "!spells"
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
    W:run(6000) -- !spells after 4 s
  end
  -- monster: relative to the follower (Mage) position (it stands behind the leader in formation)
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

  it("reads the !spells list; learns a custom spell's cooldown ms, group, single target and mana in game", function()
    world()
    assert.equal(1, said(mage, "!spells"))
    assert.equal("list", book()["exori magia"].src)
    local m = monster(0, -3)
    tank.ctx.g_game.attack(m)
    W:run(15000)
    local e = book()["exori magia"]
    assert.equal(4000, e.cd)
    assert.equal(1, e.grp)
    assert.equal("single", e.kind)
    assert.equal(50, e.mana)
    assert.is_true(castsBy(W, "Mage", "exori magia") >= 2)
    -- 4 s cooldown: at most 4 times in 15 s
    assert.is_true(castsBy(W, "Mage", "exori magia") <= 4)
    assert.are.same({}, W.failures)
  end)

  -- user rule: no single/area split, the strongest spell for the level is spammed (on a single monster too)
  it(
    "strongest spell: the strongest (area) is cast on a single monster too, even with another player around",
    function()
      world()
      W:creature("Stranger", { x = 53, y = 53, z = 7 }, "player")
      local m = monster(0, -3)
      tank.ctx.g_game.attack(m)
      W:run(8000)
      assert.is_true(castsBy(W, "Mage", "exevo gran mas vis") >= 1)
      assert.are.same({}, W.failures)
    end
  )

  it("level too low -> turned off, no retries; retries after leveling up", function()
    world()
    local m = monster(0, -3)
    tank.ctx.g_game.attack(m)
    W:run(20000)
    assert.equal(1, said(mage, "exori max vis"))
    assert.equal("level", book()["exori max vis"].off)
    mage.player.level = 101
    W:run(5000)
    assert.equal(2, said(mage, "exori max vis"))
    assert.are.same({}, W.failures)
  end)

  it(
    "words in the client table but unknown to the server become 'noeffect' after 2-3 tries; listed ones never turn off",
    function()
      world()
      -- not in the list, from the client table (assumed a standard spell), unknown to the server
      mage.ctx.Party.Book.importClient(
        "    ['Fake'] = {id = 999, words = 'exori fake', exhaustion = 2000, premium = true, type = 'Instant', "
          .. "icon = 'x', mana = 10, level = 20, soul = 0, group = {[1] = 2000}, vocations = {1, 5}},"
      )
      local m = monster(0, -3)
      tank.ctx.g_game.attack(m)
      W:run(30000)
      -- the first try can happen before we know the server sends cooldown notices (not counted)
      local n = said(mage, "exori fake")
      local ye = book()["exori fake"]
      assert.is_true(
        n >= 2 and n <= 5, -- without cooldown notices: gives up after 5 silent tries
        "tries "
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
      assert.equal(n, said(mage, "exori fake"))
      assert.equal("noeffect", book()["exori fake"].off)
      assert.are.same({}, W.failures)
    end
  )

  -- in game: after a while the characters cast no attack spell at all. Eldervale: mana arrives as a percent (0-100),
  -- monster HP is very high -> the strike's trace (mana drop / hp percent) is invisible; the listed spell was
  -- taken for "noeffect" and turned off
  it("a server-list spell is not turned off even if it leaves no trace (high HP monster, percent mana)", function()
    local spells = {}
    for k, v in pairs(SPELLS) do
      spells[k] = v
    end
    spells["exori magia"] =
      { id = 300, grp = 1, cd = 4000, gcd = 2000, mana = 50, kind = "single", dmg = 0, missile = false }
    spells["exori vis"] =
      { id = 88, grp = 1, cd = 2000, gcd = 2000, mana = 20, kind = "single", dmg = 0, missile = false }
    world({
      spells = spells,
      prep = function()
        mage.player.realMana = 1e6 -- real mana on the server; the client sees no drop
        W.cdPackets = false -- Eldervale: no cooldown packets
      end,
    })
    local m = monster(0, -3)
    tank.ctx.g_game.attack(m)
    W:run(60000)
    local n = castsBy(W, "Mage", "exori magia") + castsBy(W, "Mage", "exori vis")
    -- (the two stronger listed spells have long real cooldowns: probing them costs some casts at first)
    assert.is_true(n >= 6, "cast " .. n)
    assert.is_nil(book()["exori magia"].off)
    assert.is_nil(book()["exori vis"].off)
    assert.are.same({}, W.failures)
  end)

  it("own hp: heal spell only under heavy damage (below 60, strongest); none at 75 (UH is enough)", function()
    world()
    mage.player.hp = 40
    W:run(600)
    assert.equal(1, castsBy(W, "Mage", "exura vita"))
    mage.player.hp = 75
    W:run(1500)
    assert.equal(0, castsBy(W, "Mage", "exura"))
    assert.equal(1, castsBy(W, "Mage", "exura vita"))
    assert.are.same({}, W.failures)
  end)

  -- user rule: UH below 99% hp, MR below 99% mana; if both are needed, the lower percent first
  it("UH and MR at 99%: both are used when both are low", function()
    world({
      spells = { ["exura"] = SPELLS["exura"] },
      prep = function()
        W.runeDb[3160] = { grp = 2, gcd = 1000, kind = "heal", heal = 1 }
        W.runeDb[2001] = { grp = 2, gcd = 1000, kind = "potmana", mana = 1 }
        mage.inv[3160], mage.inv[2001] = 50, 50
      end,
    })
    mage.ctx.Party.Book.RUNES[2001] = { n = "mana rune", k = "potmana", p = 1 }
    mage.ctx.Party.Book.runeScanAt = nil
    mage.player.hp = 90
    mage.player.mana = 4500 -- 90%
    W:run(6000)
    local uh, mr = 0, 0
    for _, c in ipairs(W.casts) do
      if c.by == "Mage" and c.w == "#3160" then
        uh = uh + 1
      elseif c.by == "Mage" and c.w == "#2001" then
        mr = mr + 1
      end
    end
    assert.is_true(uh >= 1, "UH " .. uh)
    assert.is_true(mr >= 1, "MR " .. mr)
    assert.are.same({}, W.failures)
  end)

  -- in game: the tank never used UH. Its mana is always below 99% (spells) and lower than its hp -> MR always won.
  it("UH and MR both needed for long (mana stays low): they alternate, UH is not starved", function()
    world({
      spells = { ["exura"] = SPELLS["exura"] },
      prep = function()
        W.runeDb[3160] = { grp = 2, gcd = 1000, kind = "heal", heal = 1 }
        W.runeDb[2001] = { grp = 2, gcd = 1000, kind = "potmana", mana = 1 }
        mage.inv[3160], mage.inv[2001] = 50, 50
      end,
    })
    mage.ctx.Party.Book.RUNES[2001] = { n = "mana rune", k = "potmana", p = 1 }
    mage.ctx.Party.Book.runeScanAt = nil
    W:run(10000, function()
      mage.player.hp = 90
      mage.player.mana = 2000 -- 40%, below hp
    end)
    local uh, mr = 0, 0
    for _, c in ipairs(W.casts) do
      if c.by == "Mage" and c.w == "#3160" then
        uh = uh + 1
      elseif c.by == "Mage" and c.w == "#2001" then
        mr = mr + 1
      end
    end
    assert.is_true(uh >= 3, "UH " .. uh .. " MR " .. mr)
    assert.is_true(mr >= 3, "UH " .. uh .. " MR " .. mr)
    assert.are.same({}, W.failures)
  end)

  -- in game: the paladin cast exevo mas san (level 50) instead of its strongest exevo judgement (level 100)
  for _, kind in ipairs({ "single", "area" }) do
    it("strongest listed spell is spammed even when its words look like another kind (" .. kind .. ")", function()
      local list = table.concat({
        "Spells for Level 50",
        "  exevo mas san - Divine Caldera : 300",
        "",
        "Spells for Level 100",
        "  exevo judgement - Exevo Judgement : 150",
      }, "\n")
      world({
        spells = {
          ["exevo mas san"] = {
            id = 124,
            grp = 1,
            cd = 2000,
            gcd = 2000,
            mana = 300,
            kind = "area",
            dmg = 1,
            radius = 3,
          },
          ["exevo judgement"] = {
            id = 501,
            grp = 1,
            cd = 2000,
            gcd = 2000,
            mana = 150,
            kind = kind,
            dmg = 1,
            radius = 3,
          },
        },
        prep = function()
          W.spellList = list
          mage.player.realMana = 1e6
        end,
      })
      local m = monster(0, -5) -- in front of the leader, 5 tiles from the follower
      monster(1, -2) -- one close to the follower too
      tank.ctx.g_game.attack(m)
      W:run(30000)
      local j, s = castsBy(W, "Mage", "exevo judgement"), castsBy(W, "Mage", "exevo mas san")
      assert.is_true(j >= 8, "judgement " .. j .. " mas san " .. s)
      assert.is_true(j > s * 3, "judgement " .. j .. " mas san " .. s)
      assert.are.same({}, W.failures)
    end)
  end

  it("rune: single target rune when the target is out of spell range, area rune on a cluster", function()
    world({
      profile = { builtin = false, askSpells = "!spells", singleRange = 3 },
      spells = { ["exura"] = SPELLS["exura"] },
      prep = function()
        W.runeDb[3155] = { grp = 1, gcd = 2000, kind = "single", dmg = 1 }
        W.runeDb[3191] = { grp = 1, gcd = 2000, kind = "area", dmg = 1, missile = true, radius = 2 }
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

  it("nobody attacks while auto attack is off; once on, both the leader (knight) and the follower attack", function()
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
    assert.is_true(castsBy(W, "Mage") >= 1) -- strongest ready spell
    assert.is_true(castsBy(W, "Tank") >= 1)
    assert.are.same({}, W.failures)
  end)

  it(
    "in-game conditions: mana arrives as 0-100, custom spell sends no cooldown notice, a 'level' message interleaves",
    function()
      world({
        spells = {
          ["utani hur"] = { id = 6, grp = 3, cd = 2000, gcd = 2000, mana = 60, kind = "haste", dur = 5000 },
          ["exori san"] = { grp = 1, mana = 16, kind = "single", dmg = 1, nocd = true }, -- custom: no notice
          ["exori con"] = {
            id = 111,
            grp = 1,
            cd = 6000,
            gcd = 2000,
            mana = 20,
            kind = "single",
            dmg = 1,
            after = "Nihil advanced from Level 500 to Level 501.",
          },
        },
        prep = function()
          W.spellList = "Spells for Level 14\nutani hur - Haste : 60\n\nSpells for Level 40\n"
            .. "exori san - Divine Missile : 16\n\nSpells for Level 50\nexori con - Strong Spear : 20"
          mage.player.mana, mage.player.maxMana = 40, 100 -- high-stat OTX: percentage sent to the client
          mage.player.realMana = 1e6
        end,
      })
      local m = monster(0, -3)
      tank.ctx.g_game.attack(m)
      W:run(30000, function()
        mage.player.mana = 40 -- the percentage stays fixed (real mana is huge)
      end)
      assert.is_true(castsBy(W, "Mage", "utani hur") >= 2, "haste")
      assert.is_true(castsBy(W, "Mage", "exori san") >= 5, "exori san " .. castsBy(W, "Mage", "exori san"))
      assert.is_nil(book()["exori san"].off)
      assert.is_nil(book()["exori con"].off)
      -- still cast after the level message; few wasted "exhausted" tries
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

  it("Eldervale !spells (knight + paladin): level, mana, percent mana, group and kind guess", function()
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
    assert.equal("area", bk["exori gran mas hur"].kind)
    assert.equal("area", bk["exori mas sworda"].kind)
    assert.equal("area", bk["exevo mas blood"].kind)
    assert.are_not.equal(1, bk["utori kor"].grp) -- damage over time: not an attack spell (user rule)
    assert.equal("?", bk["utori kor"].kind)
    assert.equal(2, bk["exura gran ico"].grp)
    assert.equal(250, bk["exura gran ico"].lvl)
    assert.equal(2500, bk["exori mas sworda"].lvl)
    assert.equal(23, B.parseList(fixture("eldervale_spells_paladin.txt")))
    assert.equal(2000, bk["exevo holyfire"].lvl) -- line with capital letters
    assert.equal(2, bk["exura san"].grp)
    assert.is_nil(bk["exana vis"].grp) -- cure: not used automatically
    assert.is_nil(bk["utevo lux"].grp)
    assert.equal("area", bk["exori mas royal stars"].kind)
    assert.are.same({}, W.failures)
  end)

  it(
    "melee: a missile-less single target hit is learned as 'single', an area spell guessed single from its words as 'area'",
    function()
      world({
        spells = {
          ["exori ico"] = {
            id = 61,
            grp = 1,
            cd = 6000,
            gcd = 2000,
            mana = 24,
            kind = "single",
            dmg = 1,
            missile = false,
          },
          ["exori fury"] = { id = 400, grp = 1, cd = 8000, gcd = 2000, mana = 81, kind = "area", dmg = 1, radius = 3 },
        },
        prep = function()
          W.spellList = "Spells for Level 16\nexori ico - Brutal Strike : 24\n\n"
            .. "Spells for Level 100\nexori fury - Ultimate Groundshaker : 81"
        end,
      })
      assert.equal("single", book()["exori fury"].kind) -- guessed from the words (wrong)
      local m = monster(0, -1)
      monster(-1, -1)
      monster(1, -1)
      tank.ctx.g_game.attack(m)
      W:run(40000)
      assert.equal("area", book()["exori fury"].kind)
      assert.is_true(book()["exori fury"].kindLearned)
      assert.equal("single", book()["exori ico"].kind)
      assert.is_true(book()["exori ico"].kindLearned)
      assert.are.same({}, W.failures)
    end
  )

  it("takes the spells matching its vocation from the client spell table", function()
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
  it("Eldervale !spells (druid + sorcerer): support spells are not taken for attacks", function()
    world()
    local B = mage.ctx.Party.Book
    assert.equal(38, B.parseList(fixture("eldervale_spells_druid.txt")))
    local bk = B.book
    assert.are_not.equal(1, bk["exevo grav vita"].grp) -- Wild Growth: blocks the way
    assert.are_not.equal(1, bk["utura mas sio"].grp)
    assert.equal(2, bk["exura sio"].grp)
    assert.equal("line", bk["exevo gran frigo hur"].kind)
    assert.equal("area", bk["exevo gran mas tera"].kind)
    assert.equal("?", bk["utori pox"].kind) -- damage over time: not an attack spell
    assert.equal(2000, bk["exevo max frostquake"].lvl)
    assert.equal(38, B.parseList(fixture("eldervale_spells_sorcerer.txt")))
    assert.are_not.equal(1, bk["utori mas sio"].grp) -- Enchant Party
    assert.equal("line", bk["exevo vis lux"].kind)
    assert.equal("line", bk["exevo gran vis lux"].kind)
    assert.equal("single", bk["exori amp vis"].kind)
    assert.equal("area", bk["exevo gran mas flam"].kind)
    assert.are.same({}, W.failures)
  end)

  it("Wild Growth / party spell is not cast in combat even if the server says group 1", function()
    world({
      spells = {
        ["exevo grav vita"] = { id = 105, grp = 1, cd = 2000, gcd = 2000, mana = 220, kind = "area", dmg = 0 },
        ["utori mas sio"] = { id = 500, grp = 1, cd = 2000, gcd = 2000, mana = 600, kind = "area", dmg = 0 },
        ["exevo gran mas tera"] = { id = 56, grp = 1, cd = 4000, gcd = 2000, mana = 800, kind = "area", dmg = 1 },
      },
      prep = function()
        W.spellList = "Spells for Level 27\nexevo grav vita - Wild Growth : 220\n\n"
          .. "Spells for Level 55\nexevo gran mas tera - Wrath of Nature : 800\n\n"
          .. "Spells for Level 600\nutori mas sio - Enchant Party : 600"
      end,
    })
    local bk = book()
    bk["exevo grav vita"].grp, bk["exevo grav vita"].grpLearned = 1, true -- old book / server
    bk["utori mas sio"].grp, bk["utori mas sio"].kind = 1, "area"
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

  it("built-in vocation list: no !spells; haste by level, 1 monster single target, 2+ area", function()
    world({
      profile = {}, -- default: built-in list, !spells is not asked
      spells = {
        ["utani gran hur"] = { id = 39, grp = 3, cd = 2000, gcd = 2000, mana = 100, kind = "haste", dur = 60000 },
        ["utamo vita"] = { id = 44, grp = 3, cd = 2000, gcd = 2000, mana = 50, kind = "shield" },
        ["exori tera"] = { id = 113, grp = 1, cd = 2000, gcd = 2000, mana = 20, kind = "single", dmg = 1 },
        ["utori pox"] = { id = 142, grp = 1, cd = 2000, gcd = 2000, mana = 30, kind = "single", dmg = 1 },
        ["exevo tera hur"] = { id = 120, grp = 1, cd = 4000, gcd = 2000, mana = 210, kind = "area", dmg = 1 },
        ["exevo gran mas tera"] = { id = 56, grp = 1, cd = 4000, gcd = 2000, mana = 800, kind = "area", dmg = 1 },
        ["exevo gran mas frigo"] = { id = 118, grp = 1, cd = 4000, gcd = 2000, mana = 1050, kind = "area", dmg = 1 },
        ["exevo grav vita"] = { id = 105, grp = 1, cd = 2000, gcd = 2000, mana = 220, kind = "area", dmg = 0 },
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
    assert.equal(39, n) -- 38 listed + utamo vita
    W:run(3000)
    assert.is_true(castsBy(W, "Mage", "utani gran hur") >= 1, "haste")
    assert.is_true(castsBy(W, "Mage", "utamo vita") >= 1, "magic shield")
    local m = monster(0, -2)
    tank.ctx.g_game.attack(m)
    W:run(8000)
    -- strongest single target at level 50 (exori mort); "utori pox" (damage over time) is not an attack spell
    assert.is_true(said(mage, "exori mort") >= 2, "single target")
    assert.equal(0, castsBy(W, "Mage", "utori pox"))
    assert.equal(0, castsBy(W, "Mage", "exori tera"))
    assert.equal(0, castsBy(W, "Mage", "exevo tera hur"))
    monster(-1, -2)
    monster(1, -2)
    W:run(8000)
    -- no area spell at level 50, waves are not used (profile.waves)
    assert.equal(0, castsBy(W, "Mage", "exevo tera hur"))
    assert.equal(0, attacks({ "exori tera" }))
    assert.equal(0, castsBy(W, "Mage", "exevo gran mas tera")) -- level 50 < 55
    assert.equal(0, castsBy(W, "Mage", "exevo grav vita"))
    mage.player.level = 60
    W:run(15000)
    -- level 60: the strongest listed area spell (Eternal Winter 60 > Wrath of Nature 55)
    assert.is_true(castsBy(W, "Mage", "exevo gran mas frigo") >= 1, "area after leveling up")
    assert.are.same({}, W.failures)
  end)

  it(
    "follower behind (4-5 tiles): casts UE on the cluster around the leader; party hits do not turn single target into 'area'",
    function()
      world({
        profile = {},
        spells = {
          ["exori vis"] = { id = 88, grp = 1, cd = 2000, gcd = 2000, mana = 20, kind = "single", dmg = 1 },
          ["exori amp vis"] = { id = 149, grp = 1, cd = 8000, gcd = 2000, kind = "single", dmg = 1, missile = false },
          ["exevo gran mas vis"] = { id = 24, grp = 1, cd = 4000, gcd = 2000, kind = "area", dmg = 1, radius = 5 },
          ["exevo gran mas flam"] = { id = 150, grp = 1, cd = 4000, gcd = 2000, kind = "area", dmg = 1, radius = 5 },
        },
        prep = function()
          W.spellList = nil
          mage.player.voc, mage.player.level = 0, 100 -- config: Mage = sorcerer
        end,
      })
      -- a single monster first: other members hit another monster too (hp drops get mixed)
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
      -- built-in list: "exevo surge" (level 100, area guessed from the words) is the strongest at level 100 and the
      -- target is in range -> it is the one spammed (the fake server does not know it: counted by the words said)
      local function aoe()
        return castsBy(W, "Mage", "exevo gran mas vis")
          + castsBy(W, "Mage", "exevo gran mas flam")
          + said(mage, "exevo surge")
      end
      assert.equal("single", book()["exori amp vis"].kind)
      assert.is_true(aoe() >= 2)
      -- cluster: all 4-5 tiles from the follower (outside the 3-tile "near" count), UE radius 5
      monster(1, -4)
      monster(3, -4)
      monster(2, -5)
      local before = aoe()
      W:run(10000)
      local after = aoe()
      assert.is_true(after - before >= 2, "area not cast: " .. (after - before))
      assert.are.same({}, W.failures)
    end
  )

  it("the 8.6 client sends no vocation (vocation 0): the list is loaded from the config role", function()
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
