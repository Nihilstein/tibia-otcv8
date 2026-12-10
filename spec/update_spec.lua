-- Online guncelleme (bot/party/updater.lua): sahte HTTP sunucusu + sahte saat
local fake = require("spec.support.fake_otc")

local LOCAL = "/bot/cfg/"
local function localFile(W, rel)
  return W.readAll(W.tmp .. LOCAL .. rel)
end
local function count(list, suffix)
  local n = 0
  for _, u in ipairs(list) do
    if u:sub(-#suffix) == suffix then
      n = n + 1
    end
  end
  return n
end
local function U(cl)
  return cl.ctx.Party.update
end

describe("online guncelleme", function()
  local W
  before_each(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
  end)
  after_each(function()
    W:cleanup()
  end)

  it("Lua hash'i scripts/manifest.py ile ayni (repo manifest'i)", function()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    local m = cl.ctx.json.decode(localFile(W, "party/manifest.json"))
    local n = 0
    for rel, meta in pairs(m.files) do
      local d = localFile(W, rel)
      assert.equal(meta.h, U(cl).hash(d), rel)
      assert.equal(meta.n, #d, rel)
      n = n + 1
    end
    assert.is_true(n >= 10)
    assert.are.same({}, W.failures)
  end)

  it("uzak surum ayniysa sadece manifest istenir, yeniden yukleme yok", function()
    W:serve()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    assert.equal(1, count(W.httpLog, "party/manifest.json"))
    assert.equal(0, count(W.httpLog, ".lua"))
    assert.equal("guncel", U(cl).state)
    assert.equal(0, cl.reloads)
    assert.are.same({}, W.failures)
  end)

  it("GitHub onbellegi (CDN) eski manifest verse de sha adresinden yeni surum alinir", function()
    W:serve()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    -- CDN dal adresinde eski manifest'i tutuyor; dalda yeni commit var
    W.stale = { ["party/manifest.json"] = localFile(W, "party/manifest.json") }
    W:publish({ ["party/modules/70_deneme.lua"] = "-- yeni\n" }, "v-cdn")
    W.sha = "fedcba9876543210fedcba9876543210fedcba98"
    U(cl).check(true)
    W:run(4000)
    assert.equal("v-cdn", U(cl).localVersion())
    assert.equal("-- yeni\n", localFile(W, "party/modules/70_deneme.lua"))
    assert.are.same({}, W.failures)
  end)

  it("GitHub API kapaliysa (limit) dal adresine duser", function()
    W:serve()
    W.apiDown = true
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:publish({ ["party/modules/70_deneme.lua"] = "-- x\n" }, "v-api")
    U(cl).check(true)
    W:run(4000)
    assert.equal("v-api", U(cl).localVersion())
    assert.are.same({}, W.failures)
  end)

  it("yeni surum: tek client indirir, sadece degisen dosya iner, herkes bir kez yeniden yuklenir", function()
    W:serve()
    W:publish({ ["party/modules/70_deneme.lua"] = "Party.deneme = true\n" }, "v2")
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local sup = W:client("Support", { x = 51, y = 51, z = 7 })
    W:bootAll()
    W:run(8000)
    assert.equal(1, count(W.httpLog, "party/manifest.json"))
    assert.equal(1, count(W.httpLog, "70_deneme.lua"))
    assert.equal(3, #W.httpLog) -- sha (api) + manifest + 1 dosya
    assert.equal(1, tank.reloads)
    assert.equal(1, sup.reloads)
    assert.is_true(tank.ctx.Party.deneme)
    assert.equal("v2", U(sup).booted)
    assert.are.same({}, W.failures)
  end)

  it("bozuk/eksik indirme: hicbir dosya yazilmaz, surum degismez", function()
    W:serve()
    local before = localFile(W, "party/modules/40_target.lua")
    W:publish({ ["party/modules/40_target.lua"] = before .. "\n-- yeni\n" }, "v2")
    W.corrupt = { ["party/modules/40_target.lua"] = "-- yarim" }
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(7000)
    assert.equal(before, localFile(W, "party/modules/40_target.lua"))
    assert.is_truthy(U(cl).state:find("bozuk", 1, true))
    assert.are_not.equal("v2", U(cl).localVersion())
    assert.equal(0, cl.reloads)
    assert.are.same({}, W.failures)
  end)

  it("sunucuya ulasilamazsa yerel dosyalarla calismaya devam eder", function()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    assert.is_truthy(U(cl).state:find("ulasilamadi", 1, true))
    assert.is_true(cl.ctx.Party.ready)
    assert.equal(0, cl.reloads)
    assert.are.same({}, W.failures)
  end)

  it("Guncelle iki kez basilirsa tek istek gider", function()
    W:serve()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(500)
    assert.is_true(U(cl).check(true))
    assert.is_false(U(cl).check(true))
    W:run(300)
    assert.equal(1, count(W.httpLog, "party/manifest.json"))
  end)

  it("savastayken otomatik guncelleme bekler, savas bitince uygulanir", function()
    W:serve()
    W:publish({ ["party/modules/70_deneme.lua"] = "Party.deneme = true\n" }, "v2")
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    cl.inFight = true
    W:boot(cl)
    W:run(8000)
    assert.is_nil(localFile(W, "party/modules/70_deneme.lua"))
    assert.is_truthy(U(cl).state:find("savas bitince", 1, true))
    assert.equal(0, cl.reloads)
    cl.inFight = false
    W:run(4000)
    assert.equal(1, cl.reloads)
    assert.is_true(cl.ctx.Party.deneme)
    assert.are.same({}, W.failures)
  end)

  it("uzakta silinen modul silinir; geri al eski hali getirir ve o surumu tekrar indirmez", function()
    W:serve()
    local orig = localFile(W, "party/modules/40_target.lua")
    W:publish({ ["party/modules/40_target.lua"] = false }, "v2")
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(8000)
    assert.is_nil(localFile(W, "party/modules/40_target.lua"))
    assert.equal(1, cl.reloads)

    assert.is_true(U(cl).rollback())
    assert.equal(orig, localFile(W, "party/modules/40_target.lua"))
    W:run(4000)
    assert.equal(2, cl.reloads)
    assert.are_not.equal("v2", U(cl).booted)

    U(cl).check(false) -- otomatik kontrol: v2 atlanir
    W:run(500)
    assert.equal(orig, localFile(W, "party/modules/40_target.lua"))
    assert.is_truthy(U(cl).state:find("atlaniyor", 1, true))
    assert.are.same({}, W.failures)
  end)

  it("core bozuk olsa bile updater duzeltmeyi indirip yeniden yukler", function()
    W:serve()
    W:publish({}, "v2") -- uzakta saglam core
    local f = assert(io.open(W.tmp .. LOCAL .. "party/core.lua", "w"))
    f:write("local x = nil\nx.y = 1 -- sandbox'ta error() firlatmaz; gercek calisma hatasi\n")
    f:close()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 }, { allowWarn = true })
    W:boot(cl)
    assert.is_false(cl.ctx.Party.ready)
    W:run(8000)
    assert.equal(1, cl.reloads)
    assert.is_true(cl.ctx.Party.ready)
    assert.are.same({}, W.failures)
  end)

  it("depo gizliyse (404) acik mesaj verir, dosyalara dokunmaz", function()
    W:serve()
    os.remove(W.remoteDir .. "/party/manifest.json")
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    assert.is_truthy(U(cl).state:find("404", 1, true))
    assert.equal(0, cl.reloads)
    assert.are.same({}, W.failures)
  end)

  it("istemci 404'u hata olarak verirse de acik mesaj (oyundaki ekran)", function()
    W:serve()
    W.http404AsError = true
    os.remove(W.remoteDir .. "/party/manifest.json")
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    assert.is_truthy(U(cl).state:find("depo gizli", 1, true))
    assert.equal(0, cl.reloads)
  end)

  it("gecersiz dosya yollari reddedilir", function()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    local safe = U(cl).safePath
    assert.is_true(safe("party/core.lua"))
    assert.is_true(safe("party_controller.lua"))
    assert.is_false(safe("../x.lua"))
    assert.is_false(safe("party/../../x.lua"))
    assert.is_false(safe("/etc/x.lua"))
    assert.is_false(safe("party/a.exe"))
    assert.is_false(safe("party/config.json"))
  end)
end)
