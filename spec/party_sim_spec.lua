-- 4 client simulation (fake clock, real file sync): follow, floors, target, heal, modes
local fake = require("spec.support.fake_otc")
local dist = fake.dist

describe("Party Controller 4 client simulation", function()
  local W, tank, druid, pala, mage, followers

  local function maxFollowDist()
    local m = 0
    for _, f in ipairs(followers) do
      local d = (f.player.pos.z == tank.player.pos.z) and dist(f.player.pos, tank.player.pos) or 99
      m = math.max(m, d)
    end
    return m
  end

  -- the leader walks like a human: if blocked it turns and tries again
  local blocked = 0
  local function leaderWalk(dir, steps)
    for _ = 1, steps do
      local tries = 0
      while tries <= 30 do
        if W.now >= tank.player.stepEnd then
          if W:step(tank.player, dir) then
            break
          end
          W:fireAll("onTurn", tank.player, tank.player.dir)
          blocked, tries = blocked + 1, tries + 1
        end
        W:run(10)
      end
      W:run(220)
    end
  end

  setup(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    druid = W:client("Support", { x = 48, y = 52, z = 7 })
    pala = W:client("Pala", { x = 52, y = 52, z = 7 })
    mage = W:client("Mage", { x = 50, y = 53, z = 7 })
    followers = { druid, pala, mage }
    W:bootAll()
    W:run(2000)
  end)
  teardown(function()
    W:cleanup()
  end)
  after_each(function()
    assert.are.same({}, W.failures)
  end)

  it("pairs up via file sync", function()
    assert.equal("file", druid.ctx.Party.Sync.transport)
    assert.is_true(druid.ctx.Party.peerOnline("tank"))
    assert.is_true(mage.ctx.Party.peerOnline("support"))
  end)

  it("forms the party and enables shared exp", function()
    W:run(5000)
    for _, f in ipairs(followers) do
      assert.equal(3, f.player.shield)
    end
    assert.equal(6, tank.player.shield)
  end)

  -- user: the leader died, leadership passed on, the others stayed in that party. Not led by the configured
  -- leader -> leave; the leader invites again
  it("party led by someone else (leader died): followers leave, then rejoin the leader's party", function()
    W:run(8000)
    assert.is_true(druid.player.shield ~= 0)
    -- leadership passed to Support, Tank is out of the party
    druid.player.shield, tank.player.shield = 4, 0
    W:run(1000)
    assert.equal(0, druid.partyLeaves or 0) -- not at once (shields arrive one by one)
    W:run(4000)
    assert.equal(1, druid.partyLeaves)
    W:run(6000)
    assert.is_true(druid.player.shield == 3 or druid.player.shield == 5, "rejoined " .. druid.player.shield)
    -- member of a party whose leader is not Tank (Tank in view without a leader shield)
    druid.player.shield, tank.player.shield = 3, 0
    W:run(5000)
    assert.equal(2, druid.partyLeaves)
    assert.are.same({}, W.failures)
  end)

  it("follows within 1 tile in the open, does not block the leader", function()
    blocked = 0
    leaderWalk(1, 12)
    W:run(1500)
    assert.is_true(maxFollowDist() <= 2)
    leaderWalk(0, 10)
    W:run(1500)
    assert.is_true(maxFollowDist() <= 2)
    leaderWalk(4, 6)
    W:run(1500)
    assert.is_true(maxFollowDist() <= 2)
    assert.is_true(blocked <= 3, "leader blocked: " .. blocked)
  end)

  it("forms a queue in a one-tile corridor", function()
    local lp = tank.player.pos
    for x = lp.x + 2, lp.x + 22 do
      W.blocked[fake.pk({ x = x, y = lp.y - 1, z = 7 })] = true
      W.blocked[fake.pk({ x = x, y = lp.y + 1, z = 7 })] = true
    end
    blocked = 0
    leaderWalk(1, 20)
    W:run(2000)
    assert.is_true(maxFollowDist() <= 4)
    assert.is_true(blocked <= 2)
  end)

  it("goes upstairs using the leader's stairs", function()
    local lp = tank.player.pos
    local stair = { x = lp.x + 3, y = lp.y, z = 7 }
    W.stairs[fake.pk(stair)] = { x = stair.x, y = stair.y - 1, z = 6 }
    leaderWalk(1, 3)
    assert.equal(6, tank.player.pos.z)
    leaderWalk(0, 3)
    W:run(6000)
    for _, f in ipairs(followers) do
      assert.equal(6, f.player.pos.z)
    end
    W:run(2000)
    assert.is_true(maxFollowDist() <= 3)
  end)

  it("attacks the leader's target, chase=stand", function()
    local mon = W:creature("Rat", { x = tank.player.pos.x + 2, y = tank.player.pos.y + 2, z = 6 })
    tank.attacked = mon
    W:run(1000)
    for _, f in ipairs(followers) do
      assert.equal(mon, f.attacked)
      assert.equal(0, f.chase)
    end
  end)

  it("druid casts sio on the leader", function()
    druid.said = {}
    tank.player.hp = 50
    W:fireAll("onCreatureHealthPercentChange", tank.player, 50)
    W:run(500)
    local found = false
    for _, s in ipairs(druid.said) do
      found = found or s.text == 'exura sio "Tank"'
    end
    assert.is_true(found)
    tank.player.hp = 100
  end)

  it("SPREAD spreads out, STOP stops, AUTO gathers", function()
    tank.ctx.Party.setCtl("mode", "spread")
    W:run(3000)
    local minD = 99
    for _, f in ipairs(followers) do
      minD = math.min(minD, dist(f.player.pos, tank.player.pos))
    end
    assert.is_true(minD >= 2)
    tank.ctx.Party.setCtl("mode", "stop")
    W:run(500)
    local before = druid.player:getPosition()
    leaderWalk(2, 3)
    W:run(1000)
    assert.are.same(before, druid.player:getPosition())
    tank.ctx.Party.setCtl("mode", "auto")
    W:run(4000)
    assert.is_true(maxFollowDist() <= 2)
  end)
end)
