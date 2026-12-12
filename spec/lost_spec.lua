-- Lost / dead follower: searches for the leader via a long path, relogs after death and comes back
local fake = require("spec.support.fake_otc")
local dist = fake.dist

describe("lost follower", function()
  local W
  after_each(function()
    W:cleanup()
  end)

  it("leader off screen very far away (60+ steps): walks the long path and arrives next to it", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    local tank = W:client("Tank", { x = 20, y = 50, z = 7 })
    local sup = W:client("Support", { x = 140, y = 50, z = 7 })
    W:bootAll()
    W:run(60000)
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 4, "distance " .. dist(sup.player.pos, tank.player.pos))
    assert.is_true(sup.longWalks >= 1)
    assert.are.same({}, W.failures)
  end)

  it("relogs after death, returns from the temple to the upper floor via the leader's stairs", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    W.temple = { x = 150, y = 50, z = 7 }
    W.deathDisconnect = true -- 8.6: the connection drops on death, the bot is cleaned up (macros do not run)
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local sup = W:client("Support", { x = 48, y = 50, z = 7 })
    W:bootAll()
    W:run(2000)
    -- the leader goes upstairs, the follower too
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
    -- the follower dies
    assert.is_true(sup.player.shield ~= 0, "in the party before dying")
    sup.player.hp, sup.player.shield = 0, 0 -- death: the server removes it from the party
    W:fireAll("onCreatureHealthPercentChange", sup.player, 0) -- death packet (before the connection drops)
    W:run(5000)
    assert.equal(1, sup.disconnects)
    assert.equal(1, sup.relogs)
    assert.equal(1, sup.deathWindowClosed)
    assert.equal(7, sup.player.pos.z) -- temple
    W:run(90000)
    assert.equal(6, sup.player.pos.z)
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 4, "distance " .. dist(sup.player.pos, tank.player.pos))
    W:run(5000)
    assert.is_true(sup.player.shield ~= 0, "did not rejoin the party")
    assert.are.same({}, W.failures)
  end)

  it(
    "respawns in town after death, hunt area only reachable by portal: walks to the portal via the saved route and returns to the leader",
    function()
      -- hunt area x 10..60, town x 100..140 (same floor, wall in between); portal in town 135,50 -> 20,50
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
      walkTank(1, 5) -- enter the portal
      assert.equal(20, tank.player.pos.x)
      W:run(15000)
      assert.is_true(sup.player.pos.x < 61, "follower did not pass the portal " .. fake.pk(sup.player.pos))
      walkTank(1, 15) -- move on in the hunt area
      W:run(5000)
      -- the leader's recent transition records no longer contain this portal (leader relogged / records full)
      tank.ctx.Party.state.tr = {}
      W:run(2000)
      sup.player.hp = 0
      W:fireAll("onCreatureHealthPercentChange", sup.player, 0)
      W:run(5000)
      assert.equal(1, sup.relogs)
      assert.is_true(sup.player.pos.x >= 100, "not in the temple")
      W:run(90000)
      assert.is_true(
        dist(sup.player.pos, tank.player.pos) <= 4,
        "did not return to the leader: " .. fake.pk(sup.player.pos) .. " " .. tostring(sup.ctx.Party.Follow.status)
      )
      assert.are.same({}, W.failures)
    end
  )
  -- in game: a follower left behind stood AFK on the map and never found the group (the client's long path search
  -- fails: unseen tiles / node limit). It follows the leader's footprints instead.
  it("left behind far away and the long path search fails: follows the leader's footprints back", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    W.longWalkFails = true
    -- bounded field x 20..140, y 46..74 (keeps the fake path search small); a wall strip y 46..66 at x 90
    for x = 19, 141 do
      for y = 45, 75 do
        if x == 19 or x == 141 or y == 45 or y == 75 or (x == 90 and y <= 66) then
          W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
        end
      end
    end
    local tank = W:client("Tank", { x = 30, y = 50, z = 7 })
    local sup = W:client("Support", { x = 28, y = 50, z = 7 })
    W:bootAll()
    W:run(2000)
    -- the follower is stuck (blocked all around) while the leader walks far away
    local cage = {}
    for dx = -1, 1 do
      for dy = -1, 1 do
        if dx ~= 0 or dy ~= 0 then
          local k = fake.pk({ x = sup.player.pos.x + dx, y = sup.player.pos.y + dy, z = 7 })
          cage[#cage + 1] = k
          W.blocked[k] = true
        end
      end
    end
    -- leader walks east 30, south 20, east 70 (the footprints bend)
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
    walkTank(1, 30)
    walkTank(2, 20)
    walkTank(1, 70)
    for _, k in ipairs(cage) do
      W.blocked[k] = nil
    end
    assert.is_true(dist(sup.player.pos, tank.player.pos) > 60)
    W:run(90000)
    assert.is_true(
      dist(sup.player.pos, tank.player.pos) <= 4,
      "did not find the group: " .. fake.pk(sup.player.pos) .. " " .. tostring(sup.ctx.Party.Follow.status)
    )
    assert.are.same({}, W.failures)
  end)

  -- in game: followers went to other spawns instead of the leader (a nearby portal in the route memory)
  it("far leader on the same floor: does not enter a nearby portal to another spawn, walks there", function()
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
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 3, "distance " .. dist(sup.player.pos, tank.player.pos))
    assert.are.same({}, W.failures)
  end)
end)
