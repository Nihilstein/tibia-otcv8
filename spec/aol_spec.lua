-- AOL (58_aol): empty neck -> "!aol"
local fake = require("spec.support.fake_otc")

local function count(cl, text)
  local n = 0
  for _, s in ipairs(cl.said) do
    if s.text == text then
      n = n + 1
    end
  end
  return n
end

describe("AOL", function()
  local W
  after_each(function()
    W:cleanup()
  end)

  it("empty neck after login: buys one with !aol once, not again while it is worn", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    W.aolGive = true
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local sup = W:client("Support", { x = 48, y = 50, z = 7 })
    sup.neckId = nil
    W:bootAll()
    W:run(1500)
    assert.equal(0, count(sup, "!aol")) -- inventory may arrive late: waits a little
    W:run(5000)
    assert.equal(1, count(sup, "!aol"))
    assert.equal(2173, sup.neckId)
    assert.equal(0, count(tank, "!aol"))
    -- death: the amulet is used up -> buys again
    sup.neckId = nil
    W:run(6000)
    assert.equal(2, count(sup, "!aol"))
    assert.are.same({}, W.failures)
  end)

  it("no money (neck stays empty): tries twice, then waits 10 minutes", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    local sup = W:client("Support", { x = 48, y = 50, z = 7 })
    W:client("Tank", { x = 50, y = 50, z = 7 })
    sup.neckId = nil
    W:bootAll()
    W:run(120000)
    assert.equal(2, count(sup, "!aol"))
    W:run(600000)
    assert.equal(4, count(sup, "!aol"))
    assert.are.same({}, W.failures)
  end)

  it("another amulet on the neck: does not buy", function()
    W = fake.new({ config = fake.PARTY_CONFIG })
    W.aolGive = true
    local sup = W:client("Support", { x = 48, y = 50, z = 7 })
    W:client("Tank", { x = 50, y = 50, z = 7 })
    sup.neckId = 3081
    W:bootAll()
    W:run(20000)
    assert.equal(0, count(sup, "!aol"))
    assert.are.same({}, W.failures)
  end)
end)
