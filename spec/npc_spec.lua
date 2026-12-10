-- NPC senkronu (70_npc): lider NPC ile konusunca takipciler ayni cumleleri sirayla soyler
local fake = require("spec.support.fake_otc")

local NPC = { x = 55, y = 50, z = 7 }

describe("NPC senkronu", function()
  local W, tank, sup, pala
  before_each(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
  end)
  after_each(function()
    W:cleanup()
  end)

  local function setup()
    W:creature("Gorevci", NPC, "npc")
    tank = W:client("Tank", { x = 53, y = 50, z = 7 })
    sup = W:client("Support", { x = 49, y = 52, z = 7 })
    pala = W:client("Pala", { x = 50, y = 53, z = 7 })
    W:bootAll()
    W:run(3000)
  end
  -- buyuler (druid/paladin kendi buffunu atar) haric NPC'ye soylenenler
  local NPCWORDS = { hi = true, mission = true, yes = true, trade = true, bless = true }
  local function npcLines(cl)
    local r = {}
    for _, s in ipairs(cl.said) do
      if s.mode == 11 or NPCWORDS[s.text] then
        table.insert(r, s.mode .. ":" .. s.text)
      end
    end
    return r
  end
  local function first(cl, text)
    for _, s in ipairs(cl.said) do
      if s.text == text then
        return s.t
      end
    end
  end
  -- kullanici konsoldan yazar: ilk satir varsayilan sekme, sonrakiler NPC sekmesi (geri yansimaz)
  local function leaderTalks(lines)
    for i, t in ipairs(lines) do
      tank.type(t, i > 1)
      W:run(1200)
    end
  end

  it("takipciler NPC'ye gelir, ayni cumleleri ayni sirayla ve kanalla soyler, cevap liderde gorunur", function()
    setup()
    leaderTalks({ "hi", "mission", "yes" })
    W:run(15000)
    local want = { "1:hi", "11:mission", "11:yes" }
    assert.are.same(want, npcLines(sup))
    assert.are.same(want, npcLines(pala))
    for _, cl in ipairs({ sup, pala }) do
      assert.is_true(fake.dist(cl.player.pos, NPC) <= 3, cl.name .. " NPC'ye gelmedi " .. fake.pk(cl.player.pos))
    end
    -- sirayla: Pala, Support bitmeden baslamaz
    assert.is_true(first(pala, "hi") > first(sup, "hi"))
    -- her satir NPC cevabindan sonra
    assert.is_true(first(sup, "mission") - first(sup, "hi") >= 300)
    W:run(500)
    assert.equal("Re: yes", tank.ctx.Party.peers.support.s.npcr)
    assert.is_false(sup.ctx.Party.Npc.busy) -- takibe dondu
    assert.are.same({}, W.failures)
  end)

  it("NPC sekmesine yazilanlar (sunucu geri yollamaz) yakalanir; yeniden yuklemede filtre cogalmaz", function()
    setup()
    assert.equal(1, #tank.consoleFilters)
    tank.ctx.reload()
    W:run(2000)
    assert.equal(1, #tank.consoleFilters)
    leaderTalks({ "hi", "mission", "yes", "trade" })
    W:run(20000)
    assert.are.same({ "1:hi", "11:mission", "11:yes", "11:trade" }, npcLines(sup))
    assert.are.same({}, W.failures)
  end)

  it("NPC yokken selam, NPC yanindaki buyu ve sohbet kopyalanmaz", function()
    setup()
    tank.ctx.say("utani hur") -- NPC yaninda ama selam yok
    W:run(3000)
    W:step(tank.player, 3)
    W:run(300)
    W:step(tank.player, 3)
    W:run(300)
    W:step(tank.player, 3) -- NPC'den 5 kare uzak
    W:run(300)
    tank.ctx.say("hi") -- oyuncuya selam
    W:run(6000)
    assert.are.same({}, npcLines(sup))
    assert.are.same({}, npcLines(pala))
    assert.are.same({}, W.failures)
  end)

  it("konusma sirasinda varsayilan kanaldaki buyu kopyalanmaz", function()
    setup()
    tank.ctx.say("hi")
    W:run(1000)
    tank.ctx.say("exura vita")
    W:run(1000)
    tank.type("bless", true) -- NPC sekmesi
    W:run(12000)
    assert.are.same({ "1:hi", "11:bless" }, npcLines(sup))
  end)

  it("NPC senk kapaliysa hicbir sey soylenmez", function()
    setup()
    tank.ctx.Party.setCtl("npcSync", false)
    W:run(600)
    leaderTalks({ "hi", "trade" })
    W:run(8000)
    assert.are.same({}, npcLines(sup))
    assert.are.same({}, W.failures)
  end)

  it("sonradan acilan client eski NPC oturumunu tekrar etmez", function()
    W:creature("Gorevci", NPC, "npc")
    tank = W:client("Tank", { x = 53, y = 50, z = 7 })
    W:boot(tank)
    W:run(2000)
    tank.ctx.say("hi")
    W:run(40000) -- staleSec (30) gecti
    sup = W:client("Support", { x = 49, y = 52, z = 7 })
    W:boot(sup)
    W:run(6000)
    assert.are.same({}, npcLines(sup))
    assert.are.same({}, W.failures)
  end)
end)
