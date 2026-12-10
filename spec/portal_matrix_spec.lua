-- Portal takibi: 3 takipci, farkli modlar / giris yonleri / hedefler
local fake = require("spec.support.fake_otc")
local dist = fake.dist

local function scenario(mode, dir, dest, walls, river, within)
  local W = fake.new({ config = fake.PARTY_CONFIG })
  if river then -- x=57 boyunca nehir, tek gecit y=80 (yuruyerek ~60 kare)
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
  -- 4 adim yuru, 5. adim portal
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
  assert.equal(dest.x, tank.player.pos.x, "lider isinlanmadi")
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

describe("portal matrisi", function()
  -- tam matris (4 mod x 2 yon x 3 hedef, ~70 sn): PORTAL_FULL=1 busted spec/portal_matrix_spec.lua
  local full = os.getenv("PORTAL_FULL")
  local cases = {
    { "auto", 5, "uzak" },
    { "line", 1, "duvar" },
    { "chain", 5, "kat" },
    { "line", 1, "acik" }, -- gecen takipci liderin eski izine (portalin oteki yani) donmez
    { "auto", 1, "yakin" }, -- hedef ekranda + yuruyerek uzun yol: portal kullanilir
  }
  if full then
    cases = {}
    for _, mode in ipairs({ "auto", "stack", "line", "chain" }) do
      for _, dir in ipairs({ 1, 5 }) do
        for _, name in ipairs({ "uzak", "kat", "duvar", "acik", "yakin" }) do
          table.insert(cases, { mode, dir, name })
        end
      end
    end
  end
  local DEST = {
    uzak = { dest = { x = 120, y = 120, z = 7 } },
    kat = { dest = { x = 55, y = 50, z = 6 } },
    duvar = { dest = { x = 64, y = 50, z = 7 }, walls = true },
    acik = { dest = { x = 70, y = 50, z = 7 } },
    yakin = { dest = { x = 58, y = 50, z = 7 }, river = true, within = 5000 },
  }
  for _, k in ipairs(cases) do
    local mode, dir, name = k[1], k[2], k[3]
    it(mode .. " yon" .. dir .. " " .. name, function()
      local c = DEST[name]
      local worst, st = scenario(mode, dir, c.dest, c.walls, c.river, c.within)
      assert.is_true(worst <= 4, "en uzak " .. worst .. " | " .. st)
    end)
  end
end)
