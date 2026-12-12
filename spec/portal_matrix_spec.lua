-- Portal following: 3 followers, different modes / entry directions / destinations
local fake = require("spec.support.fake_otc")
local dist = fake.dist

local function scenario(mode, dir, dest, walls, river, within)
  local W = fake.new({ config = fake.PARTY_CONFIG })
  if river then -- river along x=57, single crossing at y=80 (~60 tiles on foot)
    for y = 1, 199 do
      if y ~= 80 then
        W.blocked[fake.pk({ x = 57, y = y, z = 7 })] = true
      end
    end
  end
  if walls then
    for y = 1, 199 do
      W.blocked[fake.pk({ x = 60, y = y, z = 7 })] = true
    end
  end
  local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
  local fs = {
    W:client("Support", { x = 48, y = 52, z = 7 }),
    W:client("Pala", { x = 52, y = 52, z = 7 }),
    W:client("Mage", { x = 50, y = 53, z = 7 }),
  }
  W:bootAll()
  W:run(3000)
  tank.ctx.Party.setCtl("mode", mode)
  W:run(1500)
  -- walk 4 steps, the 5th step is the portal
  local off = ({ [1] = { 1, 0 }, [5] = { 1, 1 }, [4] = { 1, -1 } })[dir]
  local p = { x = 50 + off[1] * 5, y = 50 + off[2] * 5, z = 7 }
  W.portals[fake.pk(p)] = dest
  for _ = 1, 5 do
    local tries = 0
    while tries < 40 and not W:step(tank.player, dir) do
      W:run(50)
      tries = tries + 1
    end
    W:run(260)
  end
  W:run(100)
  assert.equal(dest.x, tank.player.pos.x, "leader was not teleported")
  W:run(within or 15000)
  local worst = 0
  for _, f in ipairs(fs) do
    local d = dist(f.player.pos, tank.player.pos) + (f.player.pos.z == tank.player.pos.z and 0 or 100)
    worst = math.max(worst, d)
  end
  local st = {}
  for _, f in ipairs(fs) do
    table.insert(st, f.ctx.Party.Follow.status .. "@" .. fake.pk(f.player.pos))
  end
  W:cleanup()
  return worst, table.concat(st, " ; ")
end

describe("portal matrix", function()
  -- full matrix (4 modes x 2 directions x 3 destinations, ~70 s): PORTAL_FULL=1 busted spec/portal_matrix_spec.lua
  local full = os.getenv("PORTAL_FULL")
  local cases = {
    { "auto", 5, "far" },
    { "line", 1, "wall" },
    { "chain", 5, "floor" },
    { "line", 1, "open" }, -- a follower that got through does not go back to the leader's old trail (the other side of the portal)
    { "auto", 1, "near" }, -- destination on screen + long way on foot: the portal is used
  }
  if full then
    cases = {}
    for _, mode in ipairs({ "auto", "stack", "line", "chain" }) do
      for _, dir in ipairs({ 1, 5 }) do
        for _, name in ipairs({ "far", "floor", "wall", "open", "near" }) do
          table.insert(cases, { mode, dir, name })
        end
      end
    end
  end
  local DEST = {
    far = { dest = { x = 120, y = 120, z = 7 } },
    floor = { dest = { x = 55, y = 50, z = 6 } },
    wall = { dest = { x = 64, y = 50, z = 7 }, walls = true },
    open = { dest = { x = 70, y = 50, z = 7 } },
    near = { dest = { x = 58, y = 50, z = 7 }, river = true, within = 5000 },
  }
  for _, k in ipairs(cases) do
    local mode, dir, name = k[1], k[2], k[3]
    it(mode .. " dir" .. dir .. " " .. name, function()
      local c = DEST[name]
      local worst, st = scenario(mode, dir, c.dest, c.walls, c.river, c.within)
      assert.is_true(worst <= 4, "worst distance " .. worst .. " | " .. st)
    end)
  end
end)
