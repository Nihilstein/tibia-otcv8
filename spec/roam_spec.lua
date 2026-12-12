-- Roam (80_roam): exploring the map without a route file + going to areas with many monsters
local fake = require("spec.support.fake_otc")
local dist = fake.dist

-- two rooms: A x=36..54, B x=56..74 (y=41..59), wall at x=55 between them, single gap at y=45
local function rooms(W)
  for x = 35, 75 do
    for y = 40, 60 do
      local edge = x == 35 or x == 75 or y == 40 or y == 60
      local mid = x == 55 and y ~= 45
      if edge or mid then
        W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
      end
    end
  end
  W.stairs[fake.pk({ x = 45, y = 55, z = 7 })] = { x = 45, y = 55, z = 8 } -- stairs: must not enter
end
local function config()
  local c = {}
  for k, v in pairs(fake.PARTY_CONFIG) do
    c[k] = v
  end
  c.roam = { radius = 40, maxPath = 60 }
  return c
end
local function world()
  local W = fake.new({ config = config() })
  rooms(W)
  local tank = W:client("Tank", { x = 40, y = 50, z = 7 })
  local sup = W:client("Support", { x = 38, y = 50, z = 7 })
  W:bootAll()
  W:run(2000)
  return W, tank, sup
end
local function coverage(W)
  local open, seen = 0, 0
  for x = 36, 74 do
    for y = 41, 59 do
      local k = fake.pk({ x = x, y = y, z = 7 })
      if not W.blocked[k] then
        open = open + 1
        if W.seen[k] then
          seen = seen + 1
        end
      end
    end
  end
  return seen / open
end

describe("Roam", function()
  it("off by default: does not walk until turned on", function()
    local W, tank = world()
    W:run(5000)
    assert.are.same({ x = 40, y = 50, z = 7 }, tank.player.pos)
    assert.equal("off", tank.ctx.Party.Roam.status)
    W:cleanup()
  end)

  it("explores the map by itself, does not enter stairs, the follower comes along", function()
    local W, tank, sup = world()
    assert.is_true(coverage(W) < 0.5)
    tank.ctx.Party.setCtl("roam", true)
    W:run(90000)
    assert.is_true(coverage(W) >= 0.97, "explored " .. coverage(W))
    assert.equal(7, tank.player.pos.z)
    assert.equal(7, sup.player.pos.z)
    assert.is_true(dist(sup.player.pos, tank.player.pos) <= 4)
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("attacks monsters it sees; returns to the room with monsters after the map is explored", function()
    math.randomseed(tonumber(os.getenv("ROAM_SEED")) or 7)
    local W, tank = world()
    W.killMs = 1500
    local spots = { { x = 70, y = 52 }, { x = 71, y = 55 }, { x = 68, y = 56 } }
    local function spawn()
      for _, s in ipairs(spots) do
        W:creature("Rat", { x = s.x, y = s.y, z = 7 }, "monster")
      end
    end
    spawn()
    tank.ctx.Party.setCtl("roam", true)
    W:run(90000)
    -- all killed, map explored
    local alive = 0
    for _, c in pairs(W.creatures) do
      if c.kind == "monster" then
        alive = alive + 1
      end
    end
    assert.equal(0, alive)
    assert.is_true(coverage(W) >= 0.97)
    -- go to room A, then let them respawn in B: roam returns to B via the heat map
    local inB, total = 0, 0
    W:run(60000, function()
      if W.now % 1000 == 0 then
        total = total + 1
        if tank.player.pos.x > 55 then
          inB = inB + 1
        end
      end
    end)
    -- the tour score visits all areas (A included); thanks to the heat B still gets a clear share
    assert.is_true(inB / total >= 0.35, "time share in room B " .. inB / total)
    spawn()
    local found = false
    W:run(40000, function()
      if tank.attacked then
        found = true
      end
    end)
    assert.is_true(found, "did not attack the respawned monster")
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("no limit tied to the start: explores a long area to the end, does not get stuck on colorless ground", function()
    -- 20..140 x 40..60 long area; pillars in the middle; x=70..85 colorless ground (minimap 255)
    local W = fake.new({ config = config() })
    for x = 19, 141 do
      for y = 39, 61 do
        local k = fake.pk({ x = x, y = y, z = 7 })
        if x == 19 or x == 141 or y == 39 or y == 61 or (x % 12 == 0 and y % 6 == 0) then
          W.blocked[k] = true
        elseif x >= 70 and x <= 85 then
          W.nocolor[k] = true
        end
      end
    end
    math.randomseed(tonumber(os.getenv("ROAM_SEED")) or 7)
    local tank = W:client("Tank", { x = 22, y = 50, z = 7 })
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    local maxX, turns, lastDir = 0, 0, 0
    local lastX = tank.player.pos.x
    W:run(150000, function()
      if W.now % 1000 == 0 then
        local x = tank.player.pos.x
        maxX = math.max(maxX, x)
        local dir = x > lastX + 1 and 1 or (x < lastX - 1 and -1 or 0)
        if dir ~= 0 and lastDir ~= 0 and dir ~= lastDir and maxX < 130 then
          turns = turns + 1
        end
        if dir ~= 0 then
          lastDir = dir
        end
        lastX = x
      end
    end)
    assert.is_true(
      maxX >= 135,
      "max x " .. maxX .. " " .. tank.ctx.Party.Roam.status .. " @" .. fake.pk(tank.player.pos)
    )
    -- the area is taller than the screen: turning back now and then to explore the top/bottom strips is normal
    assert.is_true(turns <= 10, "back-and-forth turns " .. turns)
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("waits while keys are pressed, waits when hp is low", function()
    local W, tank = world()
    tank.ctx.Party.setCtl("roam", true)
    W:run(1000)
    local p0
    W:run(6000, function()
      if W.now % 500 == 0 then
        W:fire(tank, "onKeyDown", "Up")
        p0 = p0 or fake.pk(tank.player.pos)
      end
    end)
    assert.equal("you are walking manually, waiting", tank.ctx.Party.Roam.status)
    tank.player.hp = 20
    W:run(8000)
    assert.equal("low HP, waiting", tank.ctx.Party.Roam.status)
    W:cleanup()
  end)

  it(
    "teleport arrival in a protection zone (PZ) surrounded by monsters: leaves via the free side and attacks",
    function()
      -- screenshot: stone platform (PZ) 46..52 x 47..53, left/top/bottom edges full of rotworms, right side free
      local W = fake.new({ config = config() })
      W.serverChase = true
      for x = 46, 52 do
        for y = 47, 53 do
          W.pzTiles[fake.pk({ x = x, y = y, z = 7 })] = true
        end
      end
      local mobs = {}
      local function mob(x, y)
        local m = W:creature("Rotworm", { x = x, y = y, z = 7 }, "monster")
        m.hp = 1e9
        table.insert(mobs, m)
      end
      for y = 46, 54 do
        mob(45, y)
      end
      for x = 46, 52 do
        mob(x, 46)
        mob(x, 54)
      end
      local tank = W:client("Tank", { x = 49, y = 50, z = 7 })
      W:client("Support", { x = 48, y = 50, z = 7 })
      -- Eldervale vBot: CaveBot.isOn throws (config.lua:230 "attempt to index field 'switch'")
      tank.ctx.CaveBot = {
        isOn = function()
          error("config.lua:230: attempt to index field 'switch' (a nil value)")
        end,
      }
      W:bootAll()
      W:run(1000)
      tank.ctx.Party.setCtl("roam", true)
      W:run(15000)
      assert.is_nil(W.pzTiles[fake.pk(tank.player.pos)], "stayed in PZ: " .. tank.ctx.Party.Roam.status)
      assert.is_truthy(tank.attacked, tank.ctx.Party.Roam.status)
      assert.are.same({}, W.failures)
      W:cleanup()
    end
  )

  it(
    "monster behind a PZ strip: when server chase pulls it into the PZ it does not step back and loop, it crosses and hits",
    function()
      -- west area | x=45 wall (gap y47..53) | PZ strip x46..49 | x=50 wall (gap) | east, monster at 51,50
      local W = fake.new({ config = config() })
      for x = 29, 71 do
        for y = 40, 60 do
          local edge = x == 29 or x == 71 or y == 40 or y == 60
          local wall = (x == 45 or x == 50) and (y < 47 or y > 53)
          if edge or wall then
            W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
          elseif x >= 46 and x <= 49 then
            W.pzTiles[fake.pk({ x = x, y = y, z = 7 })] = true
          end
        end
      end
      W.serverChase, W.killMs = true, 3000
      local m = W:creature("Rotworm", { x = 51, y = 50, z = 7 }, "monster")
      local tank = W:client("Tank", { x = 40, y = 50, z = 7 })
      W:client("Support", { x = 38, y = 50, z = 7 })
      W:bootAll()
      W:run(1000)
      tank.ctx.Party.setCtl("roam", true)
      local entries, wasPz = 0, false
      W:run(40000, function()
        local inPz = W.pzTiles[fake.pk(tank.player.pos)] == true
        if inPz and not wasPz then
          entries = entries + 1
        end
        wasPz = inPz
      end)
      assert.is_true(
        m.dead == true,
        "monster did not die, PZ entries " .. entries .. ": " .. tank.ctx.Party.Roam.status
      )
      assert.is_true(entries <= 4, "PZ enter/leave loop: " .. entries)
      assert.are.same({}, W.failures)
      W:cleanup()
    end
  )

  it(
    "only frontier is 143 steps away (8.6: paths longer than 127 steps are rejected): walks in chunks, gets there",
    function()
      local W = fake.new({ config = config() })
      for x = 10, 210 do
        for y = 47, 53 do
          local k = fake.pk({ x = x, y = y, z = 7 })
          if x == 10 or x == 210 or y ~= 50 then
            W.blocked[k] = true
          end
          if x < 165 then
            W.seen[k] = true -- most of the corridor is already on the minimap (previous session)
          end
        end
      end
      local tank = W:client("Tank", { x = 22, y = 50, z = 7 })
      W:bootAll()
      W:run(1000)
      tank.ctx.Party.setCtl("roam", true)
      local maxX = 0
      W:run(60000, function()
        maxX = math.max(maxX, tank.player.pos.x)
      end)
      assert.is_true(maxX >= 160, "max x " .. maxX .. " " .. tank.ctx.Party.Roam.status)
      assert.is_nil(tank.tooLong, "a 127+ step path was given")
      assert.are.same({}, W.failures)
      W:cleanup()
    end
  )

  it("keeps roaming after a teleport to another floor", function()
    local W, tank = world()
    tank.ctx.Party.setCtl("roam", true)
    W:run(3000)
    local old = tank.player.pos
    tank.player.pos = { x = 40, y = 50, z = 8 }
    W:moved(tank.player, old)
    W:run(10000)
    assert.are_not.equal("floor changed, stopped (toggle off/on: starts here)", tank.ctx.Party.Roam.status)
    assert.are_not.equal("40,50,8", fake.pk(tank.player.pos))
    W:cleanup()
  end)

  -- user: after the tank teleports to town with roam on, it starts roaming the town. Roam only in hunting grounds.
  it("teleport to town (NPC, no monster in view): does not roam there; roams again back in the hunt", function()
    local c = config()
    c.roam.townRadius = 10
    local W = fake.new({ config = c })
    rooms(W)
    local tank = W:client("Tank", { x = 40, y = 50, z = 7 })
    W:bootAll()
    W:run(2000)
    tank.ctx.Party.setCtl("roam", true)
    W:run(3000)
    W:creature("Banker", { x = 66, y = 50, z = 7 }, "npc")
    local old = tank.player.pos
    tank.player.pos = { x = 64, y = 50, z = 7 }
    W:moved(tank.player, old)
    W:run(1000)
    local town = { x = 64, y = 50, z = 7 }
    W:run(8000)
    assert.is_true(dist(tank.player.pos, town) <= 1, "walked in town to " .. fake.pk(tank.player.pos))
    assert.is_truthy(tank.ctx.Party.Roam.status:find("town"), tank.ctx.Party.Roam.status)
    -- back in the hunt: a monster in view -> roams again
    W:creature("Rat", { x = 44, y = 52, z = 7 }, "monster").hp = 1e9
    old = tank.player.pos
    tank.player.pos = { x = 40, y = 50, z = 7 }
    W:moved(tank.player, old)
    W:run(6000)
    assert.equal("fighting", tank.ctx.Party.Roam.status)
    W:cleanup()
  end)

  it("far frontier (path longer than 60 steps): walks without waiting", function()
    local W = fake.new({ config = config() })
    for x = 19, 160 do
      for y = 44, 56 do
        local k = fake.pk({ x = x, y = y, z = 7 })
        if x == 19 or y == 44 or y == 56 or x == 160 then
          W.blocked[k] = true
        end
        if x <= 115 then
          W.seen[k] = true -- this part is already explored (seen on the minimap)
        end
      end
    end
    math.randomseed(tonumber(os.getenv("ROAM_SEED")) or 7)
    local tank = W:client("Tank", { x = 22, y = 50, z = 7 })
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    local maxX = 0
    W:run(40000, function()
      maxX = math.max(maxX, tank.player.pos.x) -- switches to hunting once the map is done (may come back)
    end)
    assert.is_true(maxX >= 150, "max x " .. maxX .. " " .. tank.ctx.Party.Roam.status)
    W:cleanup()
  end)

  it("does not get stuck on an unreachable target: gives up after 8 s without progress, keeps roaming", function()
    local W, tank = world()
    W.blocked[fake.pk({ x = 54, y = 45, z = 7 })] = nil
    -- monster in room B, visible from A but with the gap closed (wall at y=45)
    W.blocked[fake.pk({ x = 55, y = 45, z = 7 })] = true
    local m = W:creature("Rat", { x = 57, y = 50, z = 7 }, "monster")
    m.hp = 1e9
    tank.ctx.Party.setCtl("roam", true)
    W:run(1000)
    tank.ctx.g_game.attack(m)
    local p0 = fake.pk(tank.player.pos)
    W:run(20000)
    assert.is_nil(tank.attacked)
    assert.are_not.equal(p0, fake.pk(tank.player.pos))
    W:cleanup()
  end)

  it("with the map explored it does not ping-pong between two areas of killed monsters, visits all areas", function()
    local W = fake.new({ config = config() })
    rooms(W)
    for x = 35, 75 do
      for y = 40, 60 do
        W.seen[fake.pk({ x = x, y = y, z = 7 })] = true
      end
    end
    W.killMs = 1500
    math.randomseed(tonumber(os.getenv("ROAM_SEED")) or 7)
    local tank = W:client("Tank", { x = 40, y = 50, z = 7 })
    W:creature("Rat", { x = 40, y = 44, z = 7 }, "monster")
    W:creature("Rat", { x = 70, y = 56, z = 7 }, "monster")
    W:bootAll()
    W:run(1000)
    tank.ctx.Party.setCtl("roam", true)
    local last, prev, alt, picks, cells, waits = nil, nil, 0, 0, {}, 0
    W:run(180000, function()
      local R = tank.ctx.Party.Roam
      local k = R.target and (R.target.x .. "," .. R.target.y)
      if k and k ~= last then
        if k == prev then
          alt = alt + 1 -- A -> B -> A (ping-pong)
        end
        prev, last, picks = last, k, picks + 1
      end
      cells[math.floor(tank.player.pos.x / 8) .. "," .. math.floor(tank.player.pos.y / 8)] = true
      if W.now % 300 == 0 and R.status:find("searching") then
        waits = waits + 1
      end
    end)
    local n = 0
    for _ in pairs(cells) do
      n = n + 1
    end
    assert.is_true(alt <= picks / 5, "ping-pong " .. alt .. "/" .. picks) -- before: almost always A-B-A
    assert.is_true(n >= 12, "visited areas " .. n)
    assert.is_true(waits <= 10, "frontier search waits " .. waits)
    W:cleanup()
  end)

  it("if the server always cancels the attack it does not wait in place, keeps roaming", function()
    local W, tank = world()
    local m = W:creature("Rat", { x = 44, y = 50, z = 7 }, "monster")
    m.hp = 1e9
    W.refuseAttack[m] = true
    tank.ctx.Party.setCtl("roam", true)
    W:run(4000)
    local p0 = fake.pk(tank.player.pos)
    local moved = false
    W:run(15000, function()
      moved = moved or fake.pk(tank.player.pos) ~= p0
    end)
    assert.is_true(moved, tank.ctx.Party.Roam.status)
    assert.is_true(coverage(W) > 0.5, "explored " .. coverage(W))
    W:cleanup()
  end)
end)
