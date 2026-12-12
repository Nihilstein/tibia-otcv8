-- Return from the temple to the leader with several portals in town (each to another spawn)
local fake = require("spec.support.fake_otc")
local dist = fake.dist

-- area A x 10..45 (leader), area B x 50..94, town x 100..140; walls between them (same floor)
-- town portals: 135,50 -> A (15,50); 110,45 -> B (52,50). B's arrival is closer to the leader as the crow flies.
local function world(clearTr)
  local W = fake.new({ config = fake.PARTY_CONFIG })
  for x = 9, 141 do
    for y = 39, 61 do
      local wall = x == 9 or x == 141 or y == 39 or y == 61 or (x >= 46 and x <= 49) or (x >= 95 and x <= 99)
      if wall then
        W.blocked[fake.pk({ x = x, y = y, z = 7 })] = true
      end
    end
  end
  W.portals[fake.pk({ x = 135, y = 50, z = 7 })] = { x = 15, y = 50, z = 7 }
  W.portals[fake.pk({ x = 110, y = 45, z = 7 })] = { x = 52, y = 50, z = 7 }
  W.temple = { x = 105, y = 50, z = 7 }
  W.deathDisconnect = true
  local tank = W:client("Tank", { x = 130, y = 50, z = 7 })
  local sup = W:client("Support", { x = 128, y = 50, z = 7 })
  W:bootAll()
  W:run(3000)
  -- the party knows both portals (hunted in B before)
  for _, c in ipairs({ tank, sup }) do
    c.ctx.Party.Follow.addRoute({
      kind = "portal",
      from = { x = 110, y = 46, z = 7 },
      enter = { x = 110, y = 45, z = 7 },
      to = { x = 52, y = 50, z = 7 },
    })
  end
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
  walkTank(1, 5) -- portal -> A
  assert.equal(15, tank.player.pos.x)
  W:run(15000)
  assert.is_true(sup.player.pos.x < 46, "follower did not pass the portal " .. fake.pk(sup.player.pos))
  walkTank(1, 25) -- deep into A, x = 40
  W:run(5000)
  if clearTr then
    tank.ctx.Party.state.tr = {}
    W:run(2000)
  end
  sup.player.hp = 0
  W:fireAll("onCreatureHealthPercentChange", sup.player, 0)
  W:run(5000)
  assert.equal(1, sup.relogs)
  assert.is_true(sup.player.pos.x >= 100, "not in the temple")
  return W, tank, sup
end

local function watch(W, sup, ms)
  local inB = false
  local t = 0
  while t < ms do
    W:run(500)
    t = t + 500
    local p = sup.player.pos
    if p.x >= 50 and p.x <= 94 then
      inB = true
    end
  end
  return inB
end

describe("return from town", function()
  local W
  after_each(function()
    W:cleanup()
  end)

  for _, clearTr in ipairs({ false, true }) do
    it(
      "several town portals: takes the portal to the leader's spawn, not the one closer as the crow flies"
        .. (clearTr and " (leader's records lost)" or ""),
      function()
        local tank, sup
        W, tank, sup = world(clearTr)
        local inB = watch(W, sup, 90000)
        assert.is_false(inB, "went to the wrong spawn (B)")
        assert.is_true(
          dist(sup.player.pos, tank.player.pos) <= 4,
          "did not return: " .. fake.pk(sup.player.pos) .. " " .. tostring(sup.ctx.Party.Follow.status)
        )
        assert.are.same({}, W.failures)
      end
    )
  end
end)
