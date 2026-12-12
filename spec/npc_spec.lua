-- NPC sync (70_npc): when the leader talks to an NPC the followers say the same lines in turn
local fake = require("spec.support.fake_otc")

local NPC = { x = 55, y = 50, z = 7 }

describe("NPC sync", function()
  local W, tank, sup, pala
  before_each(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
  end)
  after_each(function()
    W:cleanup()
  end)

  local function setup()
    W:creature("Questgiver", NPC, "npc")
    tank = W:client("Tank", { x = 53, y = 50, z = 7 })
    sup = W:client("Support", { x = 49, y = 52, z = 7 })
    pala = W:client("Pala", { x = 50, y = 53, z = 7 })
    W:bootAll()
    W:run(3000)
  end
  -- lines said to the NPC, excluding spells (druid/paladin cast their own buffs)
  local NPCWORDS = { hi = true, mission = true, yes = true, trade = true, bless = true }
  local function npcLines(cl)
    local r = {}
    for _, s in ipairs(cl.said) do
      if s.mode == 11 or NPCWORDS[s.text] then
        table.insert(r, s.mode .. ":" .. s.text)
      end
    end
    return r
  end
  local function first(cl, text)
    for _, s in ipairs(cl.said) do
      if s.text == text then
        return s.t
      end
    end
  end
  -- the user types in the console: first line in the default tab, the rest in the NPC tab (not echoed)
  local function leaderTalks(lines)
    for i, t in ipairs(lines) do
      tank.type(t, i > 1)
      W:run(1200)
    end
  end

  it(
    "followers come to the NPC, say the same lines in the same order and channel, the reply shows on the leader",
    function()
      setup()
      leaderTalks({ "hi", "mission", "yes" })
      W:run(15000)
      local want = { "1:hi", "11:mission", "11:yes" }
      assert.are.same(want, npcLines(sup))
      assert.are.same(want, npcLines(pala))
      for _, cl in ipairs({ sup, pala }) do
        assert.is_true(
          fake.dist(cl.player.pos, NPC) <= 3,
          cl.name .. " did not come to the NPC " .. fake.pk(cl.player.pos)
        )
      end
      -- in turn: Pala does not start before Support is done
      assert.is_true(first(pala, "hi") > first(sup, "hi"))
      -- every line after the NPC reply
      assert.is_true(first(sup, "mission") - first(sup, "hi") >= 300)
      W:run(500)
      assert.equal("Re: yes", tank.ctx.Party.peers.support.s.npcr)
      assert.is_false(sup.ctx.Party.Npc.busy) -- back to following
      assert.are.same({}, W.failures)
    end
  )

  it(
    "lines typed in the NPC tab (not echoed by the server) are captured; the filter does not multiply on reload",
    function()
      setup()
      assert.equal(1, #tank.consoleFilters)
      tank.ctx.reload()
      W:run(2000)
      assert.equal(1, #tank.consoleFilters)
      leaderTalks({ "hi", "mission", "yes", "trade" })
      W:run(20000)
      assert.are.same({ "1:hi", "11:mission", "11:yes", "11:trade" }, npcLines(sup))
      assert.are.same({}, W.failures)
    end
  )

  it("a greeting without an NPC, a spell next to the NPC and chat are not copied", function()
    setup()
    tank.ctx.say("utani hur") -- next to the NPC but no greeting
    W:run(3000)
    W:step(tank.player, 3)
    W:run(300)
    W:step(tank.player, 3)
    W:run(300)
    W:step(tank.player, 3) -- 5 tiles from the NPC
    W:run(300)
    tank.ctx.say("hi") -- greeting a player
    W:run(6000)
    assert.are.same({}, npcLines(sup))
    assert.are.same({}, npcLines(pala))
    assert.are.same({}, W.failures)
  end)

  it("a spell in the default channel during the conversation is not copied", function()
    setup()
    tank.ctx.say("hi")
    W:run(1000)
    tank.ctx.say("exura vita")
    W:run(1000)
    tank.type("bless", true) -- NPC tab
    W:run(12000)
    assert.are.same({ "1:hi", "11:bless" }, npcLines(sup))
  end)

  it("nothing is said when NPC sync is off", function()
    setup()
    tank.ctx.Party.setCtl("npcSync", false)
    W:run(600)
    leaderTalks({ "hi", "trade" })
    W:run(8000)
    assert.are.same({}, npcLines(sup))
    assert.are.same({}, W.failures)
  end)

  it("a client opened later does not repeat an old NPC session", function()
    W:creature("Questgiver", NPC, "npc")
    tank = W:client("Tank", { x = 53, y = 50, z = 7 })
    W:boot(tank)
    W:run(2000)
    tank.ctx.say("hi")
    W:run(40000) -- staleSec (30) passed
    sup = W:client("Support", { x = 49, y = 52, z = 7 })
    W:boot(sup)
    W:run(6000)
    assert.are.same({}, npcLines(sup))
    assert.are.same({}, W.failures)
  end)
end)
