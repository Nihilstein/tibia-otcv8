-- Uc durumlar: oyuncu yuklenmemis, bozuk config, ayni olay iki kez, bekleme suresi (sahte saat)
local fake = require("spec.support.fake_otc")

describe("core uc durumlar", function()
  it("oyuncu henuz yuklenmemisse hata vermeden bekler", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 }, { loggedIn = false, allowWarn = true })
    W:boot(cl)
    W:run(500)
    assert.are.same({}, W.failures)
    assert.is_false(cl.ctx.Party.ready)
    W:cleanup()
  end)

  it("bozuk config.json -> varsayilanlar + uyari", function()
    local W = fake.new({ config = "{ bozuk json" })
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 }, { allowWarn = true })
    W:boot(cl)
    W:run(300)
    assert.are.same({}, W.failures)
    assert.equal("", cl.ctx.Party.cfg.leader) -- varsayilan: isimler oyun icinden girilir
    local warned = false
    for _, l in ipairs(W.logs) do
      warned = warned or (l:find("JSON hatasi", 1, true) ~= nil)
    end
    assert.is_true(warned)
    W:cleanup()
  end)

  it("ayni kat degisimi olayi iki kez gelirse tek gecis kaydedilir", function()
    local W = fake.new({ config = fake.PARTY_CONFIG })
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(200)
    local old, new = { x = 50, y = 50, z = 7 }, { x = 51, y = 49, z = 6 }
    cl.player.pos, cl.player.lastWalkDir = new, 1
    W:fire(cl, "onPlayerPositionChange", new, old)
    W:fire(cl, "onPlayerPositionChange", new, old)
    assert.equal(1, #cl.ctx.Party.state.tr)
    W:cleanup()
  end)
end)

describe("buyu kurallari (sahte saat)", function()
  local W, knight, rat
  before_each(function()
    local cfg = {}
    for k, v in pairs(fake.PARTY_CONFIG) do
      cfg[k] = v
    end
    cfg.profile = { builtin = false } -- sadece 60_spells kurallari (oto profil listesi araya girmesin)
    W = fake.new({ config = cfg })
    knight = W:client("Tank", { x = 50, y = 50, z = 7 })
    rat = W:creature("Rat", { x = 51, y = 50, z = 7 })
    W:boot(knight)
  end)
  after_each(function()
    assert.are.same({}, W.failures)
    W:cleanup()
  end)

  local function count(text)
    local n = 0
    for _, s in ipairs(knight.said) do
      if s.text == text then
        n = n + 1
      end
    end
    return n
  end

  it("exeta 1500 ms bekleme suresine uyar", function()
    W:run(250)
    assert.equal(1, count("exeta max res"))
    W:run(1000) -- toplam ~1250 ms: henuz tekrar yok
    assert.equal(1, count("exeta max res"))
    W:run(400) -- 1500 ms gecti
    assert.equal(2, count("exeta max res"))
  end)

  it("canavar yoksa exeta atmaz", function()
    rat.dead = true
    W:run(2000)
    assert.equal(0, count("exeta max res"))
  end)

  it("'You are exhausted' gelirse 1 sn sonra tekrar dener", function()
    W:run(250)
    assert.equal(1, count("exeta max res"))
    W:fire(knight, "onTextMessage", 19, "You are exhausted.")
    W:run(900) -- 1 sn dolmadan tekrar yok
    assert.equal(1, count("exeta max res"))
    W:run(350) -- buyu turu 200 ms aralikli: 1000-1200 ms arasi tekrar
    assert.equal(2, count("exeta max res"))
  end)
end)
