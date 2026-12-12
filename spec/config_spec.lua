-- Per-character settings (chars.<name>) + automatic reload when the config changes
local fake = require("spec.support.fake_otc")

local function cfgWith(chars)
  local c = {}
  for k, v in pairs(fake.PARTY_CONFIG) do
    c[k] = v
  end
  c.chars = chars
  return c
end

local function writeCfg(W, text)
  local f = assert(io.open(W.tmp .. "/bot/cfg/party/config.json", "w"))
  f:write(text)
  f:close()
end

describe("config", function()
  it("chars.<name> overrides only that character's settings; the party structure does not change", function()
    local W = fake.new({
      config = cfgWith({
        support = { heal = { sio = 'exura sio "{name}" custom' }, leader = "Support" },
        Pala = { spells = { paladin = { { spell = "utamo vita", every = 1000 } } } },
      }),
    })
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local druid = W:client("Support", { x = 50, y = 51, z = 7 })
    local pala = W:client("Pala", { x = 51, y = 51, z = 7 })
    W:bootAll()
    W:run(2000)
    tank.player.hp = 50
    W:fireAll("onCreatureHealthPercentChange", tank.player, 50)
    W:run(500)
    local said = {}
    for _, s in ipairs(druid.said) do
      said[s.text] = true
    end
    assert.is_true(said['exura sio "Tank" custom'])
    assert.equal('exura sio "{name}"', tank.ctx.Party.cfg.heal.sio) -- the others keep the default
    assert.equal("tank", druid.ctx.Party.leaderKey) -- chars does not change the leader
    local paSaid = {}
    for _, s in ipairs(pala.said) do
      paSaid[s.text] = true
    end
    assert.is_true(paSaid["utamo vita"])
    assert.is_nil(paSaid["holy bless"]) -- the list was fully replaced
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("when config.json changes all clients reload once; writing the same content again does not reload", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local druid = W:client("Support", { x = 50, y = 51, z = 7 })
    W:bootAll()
    W:run(1000)
    local text = tank.ctx.json.encode(cfgWith({ tank = { follow = { spreadDistance = 6 } } }))
    writeCfg(W, text)
    W:run(2500)
    assert.equal(1, tank.reloads)
    assert.equal(1, druid.reloads)
    assert.equal(6, tank.ctx.Party.cfg.follow.spreadDistance)
    assert.equal(4, druid.ctx.Party.cfg.follow.spreadDistance)
    writeCfg(W, text) -- same content (same event twice)
    W:run(4500)
    assert.equal(1, tank.reloads)
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  it("if a broken config.json is saved it does not reload, it warns", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 }, { allowWarn = true })
    W:bootAll()
    W:run(1000)
    writeCfg(W, "{ broken")
    W:run(2500)
    assert.equal(0, tank.reloads)
    local warned = false
    for _, l in ipairs(W.logs) do
      warned = warned or l:find("config.json is broken", 1, true) ~= nil
    end
    assert.is_true(warned)
    assert.is_true(tank.ctx.Party.ready)
    W:cleanup()
  end)
end)
