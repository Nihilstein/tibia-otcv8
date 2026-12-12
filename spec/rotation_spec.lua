-- Fully automatic rotation (65_auto): shield, potion/rune, learned items, knight taunt + buff
local fake = require("spec.support.fake_otc")

local SPELLS = {
  ["utani hur"] = { id = 6, grp = 3, cd = 2000, gcd = 2000, mana = 60, kind = "haste", dur = 60000 },
  ["utani gran hur"] = { id = 39, grp = 3, cd = 2000, gcd = 2000, mana = 100, kind = "haste", dur = 60000 },
  ["utamo vita"] = { id = 44, grp = 3, cd = 2000, gcd = 2000, mana = 50, kind = "shield" },
  ["exori ico"] = { id = 61, grp = 1, cd = 2000, gcd = 2000, mana = 24, kind = "single", dmg = 1, missile = false },
  ["exori gran ico"] = { id = 62, grp = 1, cd = 2000, gcd = 2000, kind = "single", dmg = 1, missile = false },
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

describe("Auto rotation", function()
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
      cl.player.mana, cl.player.maxMana = 100, 100 -- Eldervale: percentage mana sent to the client
      cl.player.realMana = 1e6
    end
    W:bootAll()
  end
  after_each(function()
    W:cleanup()
  end)

  it("utamo vita: mage keeps it always on, paladin only below 30% hp", function()
    world()
    W:run(8000)
    assert.equal(1, castsBy(W, "Mage", "utamo vita")) -- does not recast while it stays on
    assert.equal(0, castsBy(W, "Pala", "utamo vita"))
    assert.is_true(castsBy(W, "Pala", "utani hur") >= 1, "paladin haste (extra spell)")
    assert.is_true(castsBy(W, "Mage", "utani gran hur") >= 1)
    pala.player.hp = 25
    W:run(3000)
    assert.equal(1, castsBy(W, "Pala", "utamo vita"))
    assert.are.same({}, W.failures)
  end)

  it("potion: health potion when hp drops (drops the one not for its vocation), mana potion when mana drops", function()
    world()
    W.runeDb[7591] = { kind = "heal", heal = 40, onlyVoc = 4 } -- great health: knight only
    W.runeDb[7618] = { kind = "heal", heal = 30 }
    W.runeDb[7620] = { kind = "mana", gain = 50 }
    pala.inv[7591], pala.inv[7618], pala.inv[7620] = 5, 5, 5
    W:run(6000)
    assert.equal(0, castsBy(W, "Pala", "#7618"))
    pala.player.hp = 45
    W:run(4000)
    assert.is_true(castsBy(W, "Pala", "#7618") >= 1)
    assert.equal(0, castsBy(W, "Pala", "#7591"))
    assert.equal("vocation", pala.ctx.Party.Book.book["#7591"].off)
    pala.player.mana = 20
    W:run(3000)
    assert.is_true(castsBy(W, "Pala", "#7620") >= 1)
    assert.is_true(pala.player.mana >= 50)
    assert.are.same({}, W.failures)
  end)

  it("an unknown item (mana rune) used manually on self is learned, then used automatically", function()
    world()
    W.runeDb[9999] = { kind = "mana", gain = 60 }
    mage.inv[9999] = 5
    W:run(3000)
    mage.player.mana = 20
    W:fire(mage, "onUseWith", mage.player.pos, 9999, mage.player, 0) -- the player used it manually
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

  it("identifies an unknown mana/heal rune in the bag via look, uses it without manual use", function()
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
    assert.is_true((mage.looks or 0) <= 3, "look count " .. tostring(mage.looks))
    mage.player.mana = 15
    W:run(3000)
    assert.is_true(castsBy(W, "Mage", "#8888") >= 1, "mana rune not used")
    assert.is_true(mage.player.mana >= 50)
    mage.player.hp = 30
    W:run(3000)
    assert.is_true(castsBy(W, "Mage", "#8890") >= 1, "heal rune not used")
    assert.equal(0, castsBy(W, "Mage", "#7777"))
    -- no new look on the second load (character memory)
    assert.are.same({}, W.failures)
  end)

  it(
    "bag closed: opens it at game start, identifies the mana rune, keeps the rune bag open; closed by hand: hotkey use",
    function()
      world()
      W.runeDb[2273] = { kind = "heal", heal = 50 }
      W.runeDb[8888] = { kind = "mana", gain = 60 }
      W.itemNames[8888] = "a mana rune"
      druid.inv[2273], druid.inv[8888] = 5, 5
      druid.bagClosed = true -- bag closed at login
      W:run(12000)
      assert.equal(1, druid.bagOpens or 0, "bag not opened")
      assert.is_false(druid.bagClosed, "rune bag closed")
      druid.bagClosed = true -- the user closes it
      assert.equal("potmana", druid.ctx.Party.Book.book["#8888"].kind)
      druid.player.hp = 30
      W:run(2000)
      assert.is_true(castsBy(W, "Support", "#2273") >= 1, "UH (bag closed)")
      druid.player.mana = 20
      W:run(2000)
      assert.is_true(castsBy(W, "Support", "#8888") >= 1, "mana rune (bag closed)")
      -- ran out: server says "Sorry, not possible." -> does not retry every second
      druid.inv[8888] = 0
      druid.player.mana = 20
      local before = druid.hotkeyUses or 0
      W:run(10000)
      assert.is_true((druid.hotkeyUses or 0) - before <= 2, "wasted tries " .. ((druid.hotkeyUses or 0) - before))
      assert.are.same({}, W.failures)
    end
  )

  -- in game: with the bag closed the characters used no runes (the server refuses hotkey use)
  it("server refuses hotkey use and the bag was closed by hand: opens it again and uses the rune from it", function()
    world()
    W.noHotkey = true
    W.runeDb[2273] = { kind = "heal", heal = 50 }
    druid.inv[2273] = 5
    W:run(12000) -- login scan: the rune bag stays open
    druid.bagClosed = true -- closed by hand
    druid.player.hp = 30
    W:run(8000)
    assert.is_false(druid.bagClosed, "bag not opened again")
    assert.is_true(castsBy(W, "Support", "#2273") >= 1, "UH not used")
    assert.are.same({}, W.failures)
  end)

  -- Eldervale conditions (no proof of casts, no cooldown packets, stray "exhausted" answers) with the built-in
  -- lists: each vocation keeps casting the strongest spell of its level
  it("knight level 150 spams exori fury (not exori gran), paladin exevo judgement (not exevo mas san)", function()
    world()
    W.cdPackets = false
    for w, id in pairs({
      ["exori fury"] = 601,
      ["exori gran"] = 602,
      ["exevo judgement"] = 603,
      ["exevo mas san"] = 604,
    }) do
      W.spellDb[w] = { id = id, grp = 1, cd = 2000, gcd = 2000, kind = "area", dmg = 1, radius = 3 }
    end
    tank.player.level, pala.player.level = 150, 150
    tank.ctx.Party.Book.loadBuiltin()
    pala.ctx.Party.Book.loadBuiltin()
    local m = W:creature("Rat", { x = 50, y = 49, z = 7 }, "monster")
    m.hp = 1e9
    tank.ctx.g_game.attack(m)
    W:run(8000) -- a few casts with visible damage first, then none (hp percent does not move)
    for _, w in ipairs({ "exori fury", "exori gran", "exevo judgement", "exevo mas san" }) do
      W.spellDb[w].dmg = 0
    end
    local f0, g0 = castsBy(W, "Tank", "exori fury"), castsBy(W, "Tank", "exori gran")
    local j0, s0 = castsBy(W, "Pala", "exevo judgement"), castsBy(W, "Pala", "exevo mas san")
    local n = 0
    W:run(90000, function()
      n = n + 1
      if n % 700 == 0 then -- a stray answer every 7 s
        W:fire(tank, "onTextMessage", 17, "You are exhausted.")
        W:fire(pala, "onTextMessage", 17, "You are exhausted.")
      end
    end)
    local fury, gran = castsBy(W, "Tank", "exori fury") - f0, castsBy(W, "Tank", "exori gran") - g0
    local judg, san = castsBy(W, "Pala", "exevo judgement") - j0, castsBy(W, "Pala", "exevo mas san") - s0
    assert.is_true(fury >= 30 and gran <= fury / 6, "fury " .. fury .. " gran " .. gran)
    assert.is_true(judg >= 30 and san <= judg / 6, "judgement " .. judg .. " mas san " .. san)
    assert.are.same({}, W.failures)
  end)

  -- in game: knight exori gran / utori kor instead of exori fury, mage exevo gran mas flam instead of exevo surge.
  -- 8.6 server: ONE exhaustion shared by all attack spells (here 4 s), no cooldown packets -> each "exhausted" was
  -- booked as that spell's own cooldown and the bot walked down the list. Rule: only the strongest is ever said.
  it("shared 4 s exhaustion, 4 vocations at level 150: each one says only its strongest attack spell", function()
    world()
    W.cdPackets = false
    local all = { tank, druid, pala, mage }
    local id = 700
    local db = {}
    for k, v in pairs(SPELLS) do
      db[k] = v
    end
    W.spellDb = db
    for _, cl in ipairs(all) do
      cl.player.level = 150
      cl.ctx.Party.Book.loadBuiltin()
      for w in pairs(cl.ctx.Party.Book.book) do
        if not db[w] and (w:find("^exori") or w:find("^exevo") or w:find("^utori")) then
          id = id + 1
          db[w] = { id = id, grp = 1, cd = 4000, gcd = 4000, kind = "area", dmg = 0, radius = 7 }
        end
      end
    end
    local m = W:creature("Rat", { x = 50, y = 49, z = 7 }, "monster")
    m.hp = 1e9
    tank.ctx.g_game.attack(m)
    W:run(120000)
    for _, cl in ipairs(all) do
      local words, n, top = {}, 0, 0
      for _, x in ipairs(cl.said) do
        local w = x.text:lower()
        if w:find("^exori") or w:find("^exevo") or w:find("^utori") then
          if not words[w] then
            n = n + 1
          end
          words[w] = (words[w] or 0) + 1
          top = math.max(top, words[w])
        end
      end
      local list = {}
      for w, c in pairs(words) do
        list[#list + 1] = w .. " x" .. c
      end
      table.sort(list)
      assert.is_true(n == 1 and top >= 20, cl.name .. ": " .. table.concat(list, ", "))
    end
    -- "utori ..." (damage over time) is not an attack spell: never cast, also when it is the only one
    for w, e in pairs(tank.ctx.Party.Book.book) do
      if not w:find("^utori") and not e.rune then
        e.off, e.offAt = "unlearned", os.time()
      end
    end
    local before = #tank.said
    W:run(10000)
    for i = before + 1, #tank.said do
      assert.is_nil(tank.said[i].text:lower():find("^utori"), tank.said[i].text)
    end
    assert.are.same({}, W.failures)
  end)

  -- in game (all 4 characters): the knight has exori fury (level 100) but mostly casts exori gran (level 90).
  -- Eldervale: casts leave no proof (percent mana, huge monster HP, no cooldown packets); a late "You are
  -- exhausted." (answer to a rune/another spell) was booked on the strongest spell and its cooldown was "learned"
  -- from the last PROVEN cast (minutes ago) -> up to 2 min, so the next spell was cast instead.
  it("late 'exhausted' answers do not inflate the strongest spell's cooldown: it stays the one being cast", function()
    world()
    W.cdPackets = false
    mage.player.realMana = 1e9
    W.spellDb["exori vis holy"] =
      { id = 500, grp = 1, cd = 2000, gcd = 2000, kind = "single", dmg = 1, missile = false }
    W.spellDb["exori amp vis"] = { id = 149, grp = 1, cd = 2000, gcd = 2000, kind = "single", dmg = 1, missile = false }
    local m = W:creature("Rat", { x = 52, y = 50, z = 7 }, "monster")
    m.hp = 1e9
    tank.ctx.g_game.attack(m)
    W:run(8000) -- a few proven casts first
    -- from now on no proof (hp percent does not move)
    W.spellDb["exori vis holy"].dmg, W.spellDb["exori amp vis"].dmg = 0, 0
    local before = castsBy(W, "Mage", "exori vis holy")
    local beforeAmp = castsBy(W, "Mage", "exori amp vis")
    local seen, tick = before, 0
    W:run(120000, function()
      local n = castsBy(W, "Mage", "exori vis holy")
      tick = tick + 1
      -- every ~6th holy cast: a stray "exhausted" arrives right after it
      if n > seen then
        seen = n
        if n % 6 == 0 then
          W:fire(mage, "onTextMessage", 17, "You are exhausted.")
        end
      end
    end)
    local holy = castsBy(W, "Mage", "exori vis holy") - before
    local amp = castsBy(W, "Mage", "exori amp vis") - beforeAmp
    assert.is_true(holy >= 40, "strongest " .. holy .. " next " .. amp)
    assert.is_true(amp <= holy / 4, "strongest " .. holy .. " next " .. amp)
    assert.is_true((mage.ctx.Party.Book.book["exori vis holy"].cd or 0) <= 5000)
    assert.are.same({}, W.failures)
  end)

  it(
    "strongest: learns its long cooldown from 'exhausted', spams the next ready spell in between, no strike",
    function()
      world()
      W.spellDb["exori vis holy"] = { id = 500, grp = 1, cd = 20000, gcd = 2000, kind = "single", dmg = 1 }
      W.spellDb["exori amp vis"] =
        { id = 149, grp = 1, cd = 2000, gcd = 2000, kind = "single", dmg = 1, missile = false }
      W.spellDb["exori vis"] = { id = 88, grp = 1, cd = 2000, gcd = 2000, kind = "single", dmg = 1 }
      local m = W:creature("Rat", { x = 52, y = 50, z = 7 }, "monster")
      m.hp = 1e9
      tank.ctx.g_game.attack(m)
      W:run(45000)
      local holy, amp = castsBy(W, "Mage", "exori vis holy"), castsBy(W, "Mage", "exori amp vis")
      assert.is_true(holy >= 2, "strongest " .. holy)
      -- while holy is on cooldown the next strongest ready attack spell is spammed (server-list spells leave
      -- no trace in the fake world, so the spoken words are counted)
      local others = 0
      for _, x in ipairs(mage.said) do
        if not x.failed and x.text ~= "exori vis holy" and (x.text:find("^exori") or x.text:find("^exevo")) then
          others = others + 1
        end
      end
      assert.is_true(others >= 5, "others in between " .. amp .. "/" .. others)
      assert.equal(0, castsBy(W, "Mage", "exori vis"))
      local fails = 0
      for _, s in ipairs(mage.said) do
        if s.text == "exori vis holy" and s.failed then
          fails = fails + 1
        end
      end
      assert.is_true(fails <= 4, "exhausted tries " .. fails)
      assert.is_true((mage.ctx.Party.Book.book["exori vis holy"].cd or 0) >= 15000)
      assert.are.same({}, W.failures)
    end
  )

  it(
    "knight (leader) by level: taunt on the adjacent monster, strongest single target (exori gran ico), buff in combat",
    function()
      world()
      local m = W:creature("Rat", { x = 50, y = 49, z = 7 }, "monster")
      m.hp = 1e9
      tank.ctx.g_game.attack(m)
      W:run(15000)
      assert.is_true(castsBy(W, "Tank", "exeta taunt") >= 2, "taunt")
      -- level 300: strongest single target (exori gran ico); low level exori ico is not cast
      assert.is_true(castsBy(W, "Tank", "exori gran ico") >= 2, "single target")
      assert.equal(0, castsBy(W, "Tank", "exori ico"))
      local buffs = castsBy(W, "Tank", "utito tempo")
      assert.is_true(buffs >= 1 and buffs <= 2, "buff " .. buffs)
      -- level 150: exeta taunt (180) is not cast
      local tauntsBefore = castsBy(W, "Tank", "exeta taunt")
      tank.player.level = 150
      W:run(6000)
      assert.equal(tauntsBefore, castsBy(W, "Tank", "exeta taunt"))
      assert.are.same({}, W.failures)
    end
  )
end)
