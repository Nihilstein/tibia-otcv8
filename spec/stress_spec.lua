-- Stress: roaming leader + 3 followers on a big map with rooms, narrow doors, pillars and chasing monsters.
-- Measures how long a follower stays lost (far from the leader). Run: STRESS=1 busted spec/stress_spec.lua
local fake = require("spec.support.fake_otc")
local dist = fake.dist

local STRESS = os.getenv("STRESS")
local MINUTES = tonumber(os.getenv("STRESS_MIN") or "8")
local SEED = tonumber(os.getenv("STRESS_SEED") or "3")

local function build(W)
  math.randomseed(SEED)
  local function wall(x, y)
    W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
  end
  for x = 19, 141 do
    for y = 29, 91 do
      if x == 19 or x == 141 or y == 29 or y == 91 then
        wall(x, y)
      end
    end
  end
  -- vertical walls with 1-tile doors
  for _, wx in ipairs({ 50, 80, 110 }) do
    local doors = { [35 + math.random(0, 10)] = true, [70 + math.random(0, 10)] = true }
    for y = 30, 90 do
      if not doors[y] then
        wall(wx, y)
      end
    end
  end
  -- horizontal wall with 2 doors per section
  for x = 20, 140 do
    if x % 30 ~= 5 and x % 30 ~= 20 then
      wall(x, 60)
    end
  end
  -- pillars
  for _ = 1, 120 do
    local x, y = math.random(21, 139), math.random(31, 89)
    if x ~= 50 and x ~= 80 and x ~= 110 and y ~= 60 then
      wall(x, y)
    end
  end
end

local function monsterAI(W, players)
  W.monsterStepAt = W.monsterStepAt or 0
  if W.now < W.monsterStepAt then
    return
  end
  W.monsterStepAt = W.now + 600
  for _, c in pairs(W.creatures) do
    if c.kind == "monster" and not c.dead and #c.queue == 0 and W.now >= (c.stepEnd or 0) then
      local best, bd
      for _, p in ipairs(players) do
        local d = dist(p.pos, c.pos)
        if p.pos.z == c.pos.z and d <= 7 and (not bd or d < bd) then
          best, bd = p, d
        end
      end
      if best and bd > 1 then
        local dx = best.pos.x > c.pos.x and 1 or (best.pos.x < c.pos.x and -1 or 0)
        local dy = best.pos.y > c.pos.y and 1 or (best.pos.y < c.pos.y and -1 or 0)
        local dirs = {
          ["0,-1"] = 0,
          ["1,0"] = 1,
          ["0,1"] = 2,
          ["-1,0"] = 3,
          ["1,-1"] = 4,
          ["1,1"] = 5,
          ["-1,1"] = 6,
          ["-1,-1"] = 7,
        }
        local d = dirs[dx .. "," .. dy]
        if d and not W:step(c, d) then
          -- try the straight components
          local d2 = dirs[dx .. ",0"] or dirs["0," .. dy]
          if d2 then
            W:step(c, d2)
          end
        end
      elseif not best and math.random() < 0.3 then
        W:step(c, math.random(0, 3))
      end
    end
  end
end

describe("stress", function()
  if not STRESS then
    it("skipped (set STRESS=1)", function() end)
    return
  end
  it("roaming party: followers do not get lost", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    build(W)
    W.killMs = tonumber(os.getenv("STRESS_KILL") or "6000")
    W.serverChase = os.getenv("STRESS_CHASE") ~= "0"
    W.autoWalkLatency = tonumber(os.getenv("STRESS_LAT") or "150")
    W.longWalkFails = os.getenv("STRESS_LONGFAIL") == "1"
    local tank = W:client("Tank", { x = 30, y = 40, z = 7 })
    local fs = {
      W:client("Support", { x = 28, y = 40, z = 7 }),
      W:client("Pala", { x = 28, y = 41, z = 7 }),
      W:client("Mage", { x = 29, y = 42, z = 7 }),
    }
    local players = { tank.player }
    for _, f in ipairs(fs) do
      players[#players + 1] = f.player
    end
    local spawns = {}
    for i = 1, 30 do
      local x, y = math.random(22, 138), math.random(32, 88)
      if not W.blocked[fake.pk({ x = x, y = y, z = 7 })] then
        spawns[#spawns + 1] = { x = x, y = y, at = 0 }
      end
      local _ = i
    end
    W:bootAll()
    W:run(2000)
    tank.ctx.Party.setCtl("roam", true)
    local lostSince, worst, notes = {}, {}, {}
    local tick = 0
    W:run(MINUTES * 60000, function()
      monsterAI(W, players)
      tick = tick + 1
      if tick % 100 ~= 0 then
        return
      end
      -- respawn
      for _, s in ipairs(spawns) do
        if not s.c or s.c.dead then
          if s.c and s.c.dead and s.at == 0 then
            s.at = W.now + 60000
          end
          if not s.c or (s.at > 0 and W.now >= s.at) then
            s.c, s.at = W:creature("Rat", { x = s.x, y = s.y, z = 7 }, "monster"), 0
            s.c.hp = 100
          end
        end
      end
      for _, f in ipairs(fs) do
        local d = dist(f.player.pos, tank.player.pos) + (f.player.pos.z ~= tank.player.pos.z and 100 or 0)
        if d > 12 then
          lostSince[f.name] = lostSince[f.name] or W.now
          local dur = W.now - lostSince[f.name]
          if dur > (worst[f.name] or 0) then
            worst[f.name] = dur
          end
          if dur > 20000 and dur % 10000 < 1000 then
            notes[#notes + 1] = string.format(
              "%6.1fs %s lost %ds at %s (tank %s): %s",
              W.now / 1000,
              f.name,
              math.floor(dur / 1000),
              fake.pk(f.player.pos),
              fake.pk(tank.player.pos),
              tostring(f.ctx.Party.Follow.status)
            )
          end
        else
          lostSince[f.name] = nil
        end
      end
    end)
    for _, n in ipairs(notes) do
      print(n)
    end
    for _, f in ipairs(fs) do
      print(f.name, "worst lost ms", worst[f.name] or 0, "now", fake.pk(f.player.pos), f.ctx.Party.Follow.status)
    end
    print("tank", fake.pk(tank.player.pos), tank.ctx.Party.Roam.status)
    for _, f in ipairs(fs) do
      assert.is_true((worst[f.name] or 0) < 30000, f.name .. " lost " .. (worst[f.name] or 0) .. " ms")
    end
    assert.are.same({}, W.failures)
    W:cleanup()
  end)
end)
