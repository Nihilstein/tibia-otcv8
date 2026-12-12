-- Online update (bot/party/updater.lua): fake HTTP server + fake clock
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

describe("online update", function()
  local W
  before_each(function()
    W = fake.new({ config = fake.PARTY_CONFIG })
  end)
  after_each(function()
    W:cleanup()
  end)

  it("the Lua hash matches scripts/manifest.py (repo manifest)", function()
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

  it("if the remote version is the same only the manifest is requested, no reload", function()
    W:serve()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    assert.equal(1, count(W.httpLog, "party/manifest.json"))
    assert.equal(0, count(W.httpLog, ".lua"))
    assert.equal("up to date", U(cl).state)
    assert.equal(0, cl.reloads)
    assert.are.same({}, W.failures)
  end)

  it("even if the GitHub cache (CDN) serves a stale manifest the new version is fetched via the sha URL", function()
    W:serve()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    -- the CDN keeps the stale manifest at the branch URL; the branch has a new commit
    W.stale = { ["party/manifest.json"] = localFile(W, "party/manifest.json") }
    W:publish({ ["party/modules/70_test.lua"] = "-- new\n" }, "v-cdn")
    W.sha = "fedcba9876543210fedcba9876543210fedcba98"
    U(cl).check(true)
    W:run(4000)
    assert.equal("v-cdn", U(cl).localVersion())
    assert.equal("-- new\n", localFile(W, "party/modules/70_test.lua"))
    assert.are.same({}, W.failures)
  end)

  it("falls back to the branch URL if the GitHub API is down (rate limit)", function()
    W:serve()
    W.apiDown = true
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:publish({ ["party/modules/70_test.lua"] = "-- x\n" }, "v-api")
    U(cl).check(true)
    W:run(4000)
    assert.equal("v-api", U(cl).localVersion())
    assert.are.same({}, W.failures)
  end)

  it("new version: one client downloads, only the changed file is fetched, everyone reloads once", function()
    W:serve()
    W:publish({ ["party/modules/70_test.lua"] = "Party.testFlag = true\n" }, "v2")
    local tank = W:client("Tank", { x = 50, y = 50, z = 7 })
    local sup = W:client("Support", { x = 51, y = 51, z = 7 })
    W:bootAll()
    W:run(8000)
    assert.equal(1, count(W.httpLog, "party/manifest.json"))
    assert.equal(1, count(W.httpLog, "70_test.lua"))
    assert.equal(3, #W.httpLog) -- sha (api) + manifest + 1 file
    assert.equal(1, tank.reloads)
    assert.equal(1, sup.reloads)
    assert.is_true(tank.ctx.Party.testFlag)
    assert.equal("v2", U(sup).booted)
    assert.are.same({}, W.failures)
  end)

  it("corrupt/incomplete download: no file is written, the version does not change", function()
    W:serve()
    local before = localFile(W, "party/modules/40_target.lua")
    W:publish({ ["party/modules/40_target.lua"] = before .. "\n-- new\n" }, "v2")
    W.corrupt = { ["party/modules/40_target.lua"] = "-- partial" }
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(7000)
    assert.equal(before, localFile(W, "party/modules/40_target.lua"))
    assert.is_truthy(U(cl).state:find("corrupt", 1, true))
    assert.are_not.equal("v2", U(cl).localVersion())
    assert.equal(0, cl.reloads)
    assert.are.same({}, W.failures)
  end)

  it("keeps running with the local files if the server is unreachable", function()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    assert.is_truthy(U(cl).state:find("unreachable", 1, true))
    assert.is_true(cl.ctx.Party.ready)
    assert.equal(0, cl.reloads)
    assert.are.same({}, W.failures)
  end)

  it("pressing Update twice sends a single request", function()
    W:serve()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(500)
    assert.is_true(U(cl).check(true))
    assert.is_false(U(cl).check(true))
    W:run(300)
    assert.equal(1, count(W.httpLog, "party/manifest.json"))
  end)

  it("the automatic update waits during combat and is applied after combat", function()
    W:serve()
    W:publish({ ["party/modules/70_test.lua"] = "Party.testFlag = true\n" }, "v2")
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    cl.inFight = true
    W:boot(cl)
    W:run(8000)
    assert.is_nil(localFile(W, "party/modules/70_test.lua"))
    assert.is_truthy(U(cl).state:find("after combat", 1, true))
    assert.equal(0, cl.reloads)
    cl.inFight = false
    W:run(4000)
    assert.equal(1, cl.reloads)
    assert.is_true(cl.ctx.Party.testFlag)
    assert.are.same({}, W.failures)
  end)

  it(
    "a module deleted remotely is deleted; roll back restores the old state and does not download that version again",
    function()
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

      U(cl).check(false) -- automatic check: v2 is skipped
      W:run(500)
      assert.equal(orig, localFile(W, "party/modules/40_target.lua"))
      assert.is_truthy(U(cl).state:find("skipping", 1, true))
      assert.are.same({}, W.failures)
    end
  )

  it("even with a broken core the updater downloads the fix and reloads", function()
    W:serve()
    W:publish({}, "v2") -- intact core on the remote
    local f = assert(io.open(W.tmp .. LOCAL .. "party/core.lua", "w"))
    f:write("local x = nil\nx.y = 1 -- does not throw error() in the sandbox; a real runtime error\n")
    f:close()
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 }, { allowWarn = true })
    W:boot(cl)
    assert.is_false(cl.ctx.Party.ready)
    W:run(8000)
    assert.equal(1, cl.reloads)
    assert.is_true(cl.ctx.Party.ready)
    assert.are.same({}, W.failures)
  end)

  it("if the repository is private (404) it gives a clear message and does not touch the files", function()
    W:serve()
    os.remove(W.remoteDir .. "/party/manifest.json")
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    assert.is_truthy(U(cl).state:find("404", 1, true))
    assert.equal(0, cl.reloads)
    assert.are.same({}, W.failures)
  end)

  it("clear message also when the client reports 404 as an error (in-game screen)", function()
    W:serve()
    W.http404AsError = true
    os.remove(W.remoteDir .. "/party/manifest.json")
    local cl = W:client("Tank", { x = 50, y = 50, z = 7 })
    W:boot(cl)
    W:run(6000)
    assert.is_truthy(U(cl).state:find("repository is private", 1, true))
    assert.equal(0, cl.reloads)
  end)

  it("invalid file paths are rejected", function()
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
