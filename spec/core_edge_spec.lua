-- Edge cases: player not loaded, broken config, same event twice, cooldown (fake clock)
local fake = require("spec.support.fake_otc")

describe("core edge cases", function()
  it("waits without errors if the player is not loaded yet", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 }, { loggedIn = false, allowWarn = true })
    W:boot(cl)
    W:run(500)
    assert.are.same({}, W.failures)
    assert.is_false(cl.ctx.Party.ready)
    W:cleanup()
  end)

  it("broken config.json -> defaults + warning", function()
    local W = fake.new({ config = "{ broken json" })
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 }, { allowWarn = true })
    W:boot(cl)
    W:run(300)
    assert.are.same({}, W.failures)
    assert.equal("", cl.ctx.Party.cfg.leader) -- default: names are entered in game
    local warned = false
    for _, l in ipairs(W.logs) do
      warned = warned or (l:find("JSON error", 1, true) ~= nil)
    end
    assert.is_true(warned)
    W:cleanup()
  end)

  it("if the same floor change event arrives twice only one transition is recorded", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(200)
    local old, new = { x = 50, y = 50, z = 7 }, { x = 51, y = 49, z = 6 }
    cl.player.pos, cl.player.lastWalkDir = new, 1
    W:fire(cl, "onPlayerPositionChange", new, old)
    W:fire(cl, "onPlayerPositionChange", new, old)
    assert.equal(1, #cl.ctx.Party.state.tr)
    W:cleanup()
  end)
end)

describe("spell rules (fake clock)", function()
  local W, knight, rat
  before_each(function()
    local cfg = {}
    for k, v in pairs(fake.PARTY_CONFIG) do
      cfg[k] = v
    end
    cfg.profile = { builtin = false } -- only 60_spells rules (keep the auto profile list out of the way)
    W = fake.new({ config = cfg })
    knight = W:client("Tank", { x = 50, y = 50, z = 7 })
    rat = W:creature("Rat", { x = 51, y = 50, z = 7 })
    W:boot(knight)
  end)
  after_each(function()
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  local function count(text)
    local n = 0
    for _, s in ipairs(knight.said) do
      if s.text == text then
        n = n + 1
      end
    end
    return n
  end

  it("exeta respects its 1500 ms cooldown", function()
    W:run(250)
    assert.equal(1, count("exeta max res"))
    W:run(1000) -- ~1250 ms total: no repeat yet
    assert.equal(1, count("exeta max res"))
    W:run(400) -- 1500 ms passed
    assert.equal(2, count("exeta max res"))
  end)

  it("does not cast exeta without a monster", function()
    rat.dead = true
    W:run(2000)
    assert.equal(0, count("exeta max res"))
  end)

  it("retries 1 s later after 'You are exhausted'", function()
    W:run(250)
    assert.equal(1, count("exeta max res"))
    W:fire(knight, "onTextMessage", 19, "You are exhausted.")
    W:run(900) -- no repeat before 1 s
    assert.equal(1, count("exeta max res"))
    W:run(350) -- the spell tick runs every 200 ms: repeat between 1000-1200 ms
    assert.equal(2, count("exeta max res"))
  end)
end)
