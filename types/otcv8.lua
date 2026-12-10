---@meta
-- OTOMATIK URETILDI: scripts/gen-types.py (elle duzenleme). Kaynak surumleri: docs/API_NOTES.md

---@class g_things
g_things = {}
---@return any
function g_things.loadDat(...) end
---@return any
function g_things.saveDat(...) end
---@return any
function g_things.dumpTextures(...) end
---@return any
function g_things.replaceTextures(...) end
---@return any
function g_things.loadOtb(...) end
---@return any
function g_things.loadXml(...) end
---@return any
function g_things.loadOtml(...) end
---@return any
function g_things.isDatLoaded(...) end
---@return any
function g_things.isOtbLoaded(...) end
---@return any
function g_things.getDatSignature(...) end
---@return any
function g_things.getContentRevision(...) end
---@return any
function g_things.getThingType(...) end
---@return any
function g_things.getItemType(...) end
---@return any
function g_things.getThingTypes(...) end
---@return any
function g_things.findItemTypeByClientId(...) end
---@return any
function g_things.findItemTypeByName(...) end
---@return any
function g_things.findItemTypesByName(...) end
---@return any
function g_things.findItemTypesByString(...) end
---@return any
function g_things.findItemTypeByCategory(...) end
---@return any
function g_things.findThingTypeByAttr(...) end
---@return any
function g_things.getMarketCategories(...) end

---@class g_houses
g_houses = {}
---@return any
function g_houses.clear(...) end
---@return any
function g_houses.load(...) end
---@return any
function g_houses.save(...) end
---@return any
function g_houses.getHouse(...) end
---@return any
function g_houses.getHouseByName(...) end
---@return any
function g_houses.addHouse(...) end
---@return any
function g_houses.removeHouse(...) end
---@return any
function g_houses.getHouseList(...) end
---@return any
function g_houses.filterHouses(...) end
---@return any
function g_houses.sort(...) end

---@class g_towns
g_towns = {}
---@return any
function g_towns.getTown(...) end
---@return any
function g_towns.getTownByName(...) end
---@return any
function g_towns.addTown(...) end
---@return any
function g_towns.removeTown(...) end
---@return any
function g_towns.getTowns(...) end
---@return any
function g_towns.sort(...) end

---@class g_sprites
g_sprites = {}
---@return any
function g_sprites.loadSpr(...) end
---@return any
function g_sprites.saveSpr(...) end
---@return any
function g_sprites.saveSpr64(...) end
---@return any
function g_sprites.dumpSprites(...) end
---@return any
function g_sprites.encryptSprites(...) end
---@return any
function g_sprites.unload(...) end
---@return any
function g_sprites.isLoaded(...) end
---@return any
function g_sprites.getSprSignature(...) end
---@return any
function g_sprites.getSpritesCount(...) end

---@class g_map
g_map = {}
---@return any
function g_map.isLookPossible(...) end
---@return any
function g_map.isCovered(...) end
---@return any
function g_map.isCompletelyCovered(...) end
---@return any
function g_map.addThing(...) end
---@return any
function g_map.getThing(...) end
---@return any
function g_map.removeThingByPos(...) end
---@return any
function g_map.removeThing(...) end
---@return any
function g_map.colorizeThing(...) end
---@return any
function g_map.removeThingColor(...) end
---@return any
function g_map.clean(...) end
---@return any
function g_map.cleanTile(...) end
---@return any
function g_map.cleanTexts(...) end
---@return any
function g_map.getTile(...) end
---@return any
function g_map.getOrCreateTile(...) end
---@return any
function g_map.getTiles(...) end
---@return any
function g_map.setCentralPosition(...) end
---@return any
function g_map.getCentralPosition(...) end
---@return any
function g_map.getCreatureById(...) end
---@return any
function g_map.removeCreatureById(...) end
---@return any
function g_map.getSpectators(...) end
---@return any
function g_map.getSpectatorsInRange(...) end
---@return any
function g_map.getSpectatorsInRangeEx(...) end
---@return any
function g_map.getSpectatorsByPattern(...) end
---@return any
function g_map.findPath(...) end
---@return any
function g_map.loadOtbm(...) end
---@return any
function g_map.saveOtbm(...) end
---@return any
function g_map.loadOtcm(...) end
---@return any
function g_map.saveOtcm(...) end
---@return any
function g_map.getHouseFile(...) end
---@return any
function g_map.setHouseFile(...) end
---@return any
function g_map.getSpawnFile(...) end
---@return any
function g_map.setSpawnFile(...) end
---@return any
function g_map.createTile(...) end
---@return any
function g_map.setWidth(...) end
---@return any
function g_map.setHeight(...) end
---@return any
function g_map.getSize(...) end
---@return any
function g_map.setDescription(...) end
---@return any
function g_map.getDescriptions(...) end
---@return any
function g_map.clearDescriptions(...) end
---@return any
function g_map.setShowZone(...) end
---@return any
function g_map.setShowZones(...) end
---@return any
function g_map.setZoneColor(...) end
---@return any
function g_map.setZoneOpacity(...) end
---@return any
function g_map.getZoneOpacity(...) end
---@return any
function g_map.getZoneColor(...) end
---@return any
function g_map.showZones(...) end
---@return any
function g_map.showZone(...) end
---@return any
function g_map.setForceShowAnimations(...) end
---@return any
function g_map.isForcingAnimations(...) end
---@return any
function g_map.isShowingAnimations(...) end
---@return any
function g_map.setShowAnimations(...) end
---@return any
function g_map.findItemsById(...) end
---@return any
function g_map.getAwareRange(...) end
---@return any
function g_map.findEveryPath(...) end
---@return any
function g_map.getMinimapColor(...) end
---@return any
function g_map.isPatchable(...) end
---@return any
function g_map.isWalkable(...) end
---@return any
function g_map.checkSightLine(...) end
---@return any
function g_map.isSightClear(...) end

---@class g_minimap
g_minimap = {}
---@return any
function g_minimap.clean(...) end
---@return any
function g_minimap.loadImage(...) end
---@return any
function g_minimap.saveImage(...) end
---@return any
function g_minimap.loadOtmm(...) end
---@return any
function g_minimap.saveOtmm(...) end

---@class g_creatures
g_creatures = {}
---@return any
function g_creatures.getCreatures(...) end
---@return any
function g_creatures.getCreatureByName(...) end
---@return any
function g_creatures.getCreatureByLook(...) end
---@return any
function g_creatures.getSpawn(...) end
---@return any
function g_creatures.getSpawnForPlacePos(...) end
---@return any
function g_creatures.addSpawn(...) end
---@return any
function g_creatures.loadMonsters(...) end
---@return any
function g_creatures.loadNpcs(...) end
---@return any
function g_creatures.loadSingleCreature(...) end
---@return any
function g_creatures.loadSpawns(...) end
---@return any
function g_creatures.saveSpawns(...) end
---@return any
function g_creatures.isLoaded(...) end
---@return any
function g_creatures.isSpawnLoaded(...) end
---@return any
function g_creatures.clear(...) end
---@return any
function g_creatures.clearSpawns(...) end
---@return any
function g_creatures.getSpawns(...) end
---@return any
function g_creatures.deleteSpawn(...) end

---@class g_game
g_game = {}
---@return any
function g_game.loginWorld(...) end
---@return any
function g_game.playRecord(...) end
---@return any
function g_game.cancelLogin(...) end
---@return any
function g_game.forceLogout(...) end
---@return any
function g_game.safeLogout(...) end
---@return any
function g_game.walk(...) end
---@return any
function g_game.autoWalk(...) end
---@return any
function g_game.turn(...) end
---@return any
function g_game.stop(...) end
---@return any
function g_game.look(...) end
---@return any
function g_game.move(...) end
---@return any
function g_game.moveRaw(...) end
---@return any
function g_game.moveToParentContainer(...) end
---@return any
function g_game.rotate(...) end
---@return any
function g_game.wrap(...) end
---@return any
function g_game.use(...) end
---@return any
function g_game.useWith(...) end
---@return any
function g_game.useInventoryItem(...) end
---@return any
function g_game.useInventoryItemWith(...) end
---@return any
function g_game.findItemInContainers(...) end
---@return any
function g_game.open(...) end
---@return any
function g_game.openParent(...) end
---@return any
function g_game.close(...) end
---@return any
function g_game.refreshContainer(...) end
---@return any
function g_game.attack(...) end
---@return any
function g_game.cancelAttack(...) end
---@return any
function g_game.follow(...) end
---@return any
function g_game.cancelFollow(...) end
---@return any
function g_game.cancelAttackAndFollow(...) end
---@return any
function g_game.talk(...) end
---@return any
function g_game.talkChannel(...) end
---@return any
function g_game.talkPrivate(...) end
---@return any
function g_game.openPrivateChannel(...) end
---@return any
function g_game.requestChannels(...) end
---@return any
function g_game.joinChannel(...) end
---@return any
function g_game.leaveChannel(...) end
---@return any
function g_game.closeNpcChannel(...) end
---@return any
function g_game.openOwnChannel(...) end
---@return any
function g_game.inviteToOwnChannel(...) end
---@return any
function g_game.excludeFromOwnChannel(...) end
---@return any
function g_game.partyInvite(...) end
---@return any
function g_game.partyJoin(...) end
---@return any
function g_game.partyRevokeInvitation(...) end
---@return any
function g_game.partyPassLeadership(...) end
---@return any
function g_game.partyLeave(...) end
---@return any
function g_game.partyShareExperience(...) end
---@return any
function g_game.requestOutfit(...) end
---@return any
function g_game.changeOutfit(...) end
---@return any
function g_game.addVip(...) end
---@return any
function g_game.removeVip(...) end
---@return any
function g_game.editVip(...) end
---@return any
function g_game.setChaseMode(...) end
---@return any
function g_game.setFightMode(...) end
---@return any
function g_game.setPVPMode(...) end
---@return any
function g_game.setSafeFight(...) end
---@return any
function g_game.getChaseMode(...) end
---@return any
function g_game.getFightMode(...) end
---@return any
function g_game.getPVPMode(...) end
---@return any
function g_game.getUnjustifiedPoints(...) end
---@return any
function g_game.getOpenPvpSituations(...) end
---@return any
function g_game.isSafeFight(...) end
---@return any
function g_game.inspectNpcTrade(...) end
---@return any
function g_game.buyItem(...) end
---@return any
function g_game.sellItem(...) end
---@return any
function g_game.closeNpcTrade(...) end
---@return any
function g_game.requestTrade(...) end
---@return any
function g_game.inspectTrade(...) end
---@return any
function g_game.acceptTrade(...) end
---@return any
function g_game.rejectTrade(...) end
---@return any
function g_game.openRuleViolation(...) end
---@return any
function g_game.closeRuleViolation(...) end
---@return any
function g_game.cancelRuleViolation(...) end
---@return any
function g_game.reportBug(...) end
---@return any
function g_game.reportRuleViolation(...) end
---@return any
function g_game.debugReport(...) end
---@return any
function g_game.editText(...) end
---@return any
function g_game.editList(...) end
---@return any
function g_game.requestQuestLog(...) end
---@return any
function g_game.requestQuestLine(...) end
---@return any
function g_game.equipItem(...) end
---@return any
function g_game.equipItemId(...) end
---@return any
function g_game.mount(...) end
---@return any
function g_game.setOutfitExtensions(...) end
---@return any
function g_game.requestItemInfo(...) end
---@return any
function g_game.ping(...) end
---@return any
function g_game.setPingDelay(...) end
---@return any
function g_game.changeMapAwareRange(...) end
---@return any
function g_game.canPerformGameAction(...) end
---@return any
function g_game.canReportBugs(...) end
---@return any
function g_game.checkBotProtection(...) end
---@return any
function g_game.isOnline(...) end
---@return any
function g_game.isLogging(...) end
---@return any
function g_game.isDead(...) end
---@return any
function g_game.isAttacking(...) end
---@return any
function g_game.isFollowing(...) end
---@return any
function g_game.isConnectionOk(...) end
---@return any
function g_game.getPing(...) end
---@return any
function g_game.getContainer(...) end
---@return any
function g_game.getContainers(...) end
---@return any
function g_game.getVips(...) end
---@return any
function g_game.getAttackingCreature(...) end
---@return any
function g_game.getFollowingCreature(...) end
---@return any
function g_game.getServerBeat(...) end
---@return any
function g_game.getLocalPlayer(...) end
---@return any
function g_game.getProtocolGame(...) end
---@return any
function g_game.getProtocolVersion(...) end
---@return any
function g_game.setProtocolVersion(...) end
---@return any
function g_game.getCustomProtocolVersion(...) end
---@return any
function g_game.setCustomProtocolVersion(...) end
---@return any
function g_game.getClientVersion(...) end
---@return any
function g_game.setClientVersion(...) end
---@return any
function g_game.setCustomOs(...) end
---@return any
function g_game.getOs(...) end
---@return any
function g_game.getCharacterName(...) end
---@return any
function g_game.getWorldName(...) end
---@return any
function g_game.getGMActions(...) end
---@return any
function g_game.getFeature(...) end
---@return any
function g_game.setFeature(...) end
---@return any
function g_game.enableFeature(...) end
---@return any
function g_game.disableFeature(...) end
---@return any
function g_game.resetFeatures(...) end
---@return any
function g_game.isGM(...) end
---@return any
function g_game.answerModalDialog(...) end
---@return any
function g_game.browseField(...) end
---@return any
function g_game.seekInContainer(...) end
---@return any
function g_game.getLastWalkDir(...) end
---@return any
function g_game.buyStoreOffer(...) end
---@return any
function g_game.requestTransactionHistory(...) end
---@return any
function g_game.requestStoreOffers(...) end
---@return any
function g_game.openStore(...) end
---@return any
function g_game.transferCoins(...) end
---@return any
function g_game.openTransactionHistory(...) end
---@return any
function g_game.preyAction(...) end
---@return any
function g_game.preyRequest(...) end
---@return any
function g_game.applyImbuement(...) end
---@return any
function g_game.clearImbuement(...) end
---@return any
function g_game.closeImbuingWindow(...) end
---@return any
function g_game.setTibiaCoins(...) end
---@return any
function g_game.getTibiaCoins(...) end
---@return any
function g_game.getTransferableTibiaCoins(...) end
---@return any
function g_game.getMaxPreWalkingSteps(...) end
---@return any
function g_game.setMaxPreWalkingSteps(...) end
---@return any
function g_game.ignoreServerDirection(...) end
---@return any
function g_game.showRealDirection(...) end
---@return any
function g_game.enableTileThingLuaCallback(...) end
---@return any
function g_game.isTileThingLuaCallbackEnabled(...) end
---@return any
function g_game.getRecivedPacketsCount(...) end
---@return any
function g_game.getRecivedPacketsSize(...) end

---@class g_healthBars
g_healthBars = {}
---@return any
function g_healthBars.addHealthBackground(...) end
---@return any
function g_healthBars.addManaBackground(...) end
---@return any
function g_healthBars.getHealthBarPath(...) end
---@return any
function g_healthBars.getManaBarPath(...) end
---@return any
function g_healthBars.getHealthBarOffset(...) end
---@return any
function g_healthBars.getManaBarOffset(...) end
---@return any
function g_healthBars.getHealthBarOffsetBar(...) end
---@return any
function g_healthBars.getManaBarOffsetBar(...) end
---@return any
function g_healthBars.getHealthBarHeight(...) end
---@return any
function g_healthBars.getManaBarHeight(...) end

---@class g_platform
g_platform = {}
---@return any
function g_platform.spawnProcess(...) end
---@return any
function g_platform.copyFile(...) end
---@return any
function g_platform.fileExists(...) end
---@return any
function g_platform.removeFile(...) end
---@return any
function g_platform.killProcess(...) end
---@return any
function g_platform.getProcessId(...) end
---@return any
function g_platform.isProcessRunning(...) end
---@return any
function g_platform.getTempPath(...) end
---@return any
function g_platform.openUrl(...) end
---@return any
function g_platform.openDir(...) end
---@return any
function g_platform.getCPUName(...) end
---@return any
function g_platform.getTotalSystemMemory(...) end
---@return any
function g_platform.getMemoryUsage(...) end
---@return any
function g_platform.getOSName(...) end
---@return any
function g_platform.getFileModificationTime(...) end
---@return any
function g_platform.getMacAddresses(...) end
---@return any
function g_platform.getUserName(...) end
---@return any
function g_platform.getDlls(...) end
---@return any
function g_platform.getProcesses(...) end
---@return any
function g_platform.getWindows(...) end

---@class g_app
g_app = {}
---@return any
function g_app.setName(...) end
---@return any
function g_app.setCompactName(...) end
---@return any
function g_app.setVersion(...) end
---@return any
function g_app.isRunning(...) end
---@return any
function g_app.isStopping(...) end
---@return any
function g_app.getName(...) end
---@return any
function g_app.getCompactName(...) end
---@return any
function g_app.getVersion(...) end
---@return any
function g_app.getBuildCompiler(...) end
---@return any
function g_app.getBuildDate(...) end
---@return any
function g_app.getBuildRevision(...) end
---@return any
function g_app.getBuildCommit(...) end
---@return any
function g_app.getBuildType(...) end
---@return any
function g_app.getBuildArch(...) end
---@return any
function g_app.getAuthor(...) end
---@return any
function g_app.getOs(...) end
---@return any
function g_app.getStartupOptions(...) end
---@return any
function g_app.exit(...) end
---@return any
function g_app.quick_exit(...) end
---@return any
function g_app.isMobile(...) end
---@return any
function g_app.restart(...) end
---@return any
function g_app.restartArgs(...) end
---@return any
function g_app.setMaxFps(...) end
---@return any
function g_app.getMaxFps(...) end
---@return any
function g_app.getFps(...) end
---@return any
function g_app.getGraphicsFps(...) end
---@return any
function g_app.getProcessingFps(...) end
---@return any
function g_app.isOnInputEvent(...) end
---@return any
function g_app.doScreenshot(...) end
---@return any
function g_app.scaleDown(...) end
---@return any
function g_app.scaleUp(...) end
---@return any
function g_app.scale(...) end
---@return any
function g_app.setSmooth(...) end
---@return any
function g_app.doMapScreenshot(...) end

---@class g_crypt
g_crypt = {}
---@return any
function g_crypt.genUUID(...) end
---@return any
function g_crypt.setMachineUUID(...) end
---@return any
function g_crypt.getMachineUUID(...) end
---@return any
function g_crypt.encrypt(...) end
---@return any
function g_crypt.decrypt(...) end
---@return any
function g_crypt.sha1Encode(...) end
---@return any
function g_crypt.md5Encode(...) end
---@return any
function g_crypt.crc32(...) end
---@return any
function g_crypt.rsaGenerateKey(...) end
---@return any
function g_crypt.rsaSetPublicKey(...) end
---@return any
function g_crypt.rsaSetPrivateKey(...) end
---@return any
function g_crypt.rsaCheckKey(...) end
---@return any
function g_crypt.rsaGetSize(...) end

---@class g_clock
g_clock = {}
---@return any
function g_clock.micros(...) end
---@return any
function g_clock.millis(...) end
---@return any
function g_clock.seconds(...) end
---@return any
function g_clock.realMillis(...) end
---@return any
function g_clock.realMicros(...) end

---@class g_configs
g_configs = {}
---@return any
function g_configs.getSettings(...) end
---@return any
function g_configs.get(...) end
---@return any
function g_configs.loadSettings(...) end
---@return any
function g_configs.load(...) end
---@return any
function g_configs.unload(...) end
---@return any
function g_configs.create(...) end

---@class g_logger
g_logger = {}
---@return any
function g_logger.log(...) end
---@return any
function g_logger.fireOldMessages(...) end
---@return any
function g_logger.setLogFile(...) end
---@return any
function g_logger.setOnLog(...) end
---@return any
function g_logger.debug(...) end
---@return any
function g_logger.info(...) end
---@return any
function g_logger.warning(...) end
---@return any
function g_logger.error(...) end
---@return any
function g_logger.fatal(...) end
---@return any
function g_logger.getLastLog(...) end

---@class g_stats
g_stats = {}
---@return any
function g_stats.types(...) end
---@return any
function g_stats.get(...) end
---@return any
function g_stats.clear(...) end
---@return any
function g_stats.clearAll(...) end
---@return any
function g_stats.getSlow(...) end
---@return any
function g_stats.clearSlow(...) end
---@return any
function g_stats.getSleepTime(...) end
---@return any
function g_stats.resetSleepTime(...) end
---@return any
function g_stats.getWidgetsInfo(...) end

---@class g_extras
g_extras = {}
---@return any
function g_extras.set(...) end
---@return any
function g_extras.get(...) end
---@return any
function g_extras.getDescription(...) end
---@return any
function g_extras.getAll(...) end

---@class g_atlas
g_atlas = {}
---@return any
function g_atlas.getStats(...) end

---@class g_modules
g_modules = {}
---@return any
function g_modules.discoverModules(...) end
---@return any
function g_modules.autoLoadModules(...) end
---@return any
function g_modules.discoverModule(...) end
---@return any
function g_modules.ensureModuleLoaded(...) end
---@return any
function g_modules.unloadModules(...) end
---@return any
function g_modules.reloadModules(...) end
---@return any
function g_modules.getModule(...) end
---@return any
function g_modules.getModules(...) end

---@class g_dispatcher
g_dispatcher = {}
---@return any
function g_dispatcher.addEvent(...) end
---@return any
function g_dispatcher.scheduleEvent(...) end
---@return any
function g_dispatcher.cycleEvent(...) end

---@class g_resources
g_resources = {}
---@return any
function g_resources.fileExists(...) end
---@return any
function g_resources.directoryExists(...) end
---@return any
function g_resources.getWorkDir(...) end
---@return any
function g_resources.getWriteDir(...) end
---@return any
function g_resources.getBinaryName(...) end
---@return any
function g_resources.listDirectoryFiles(...) end
---@return any
function g_resources.isFileType(...) end
---@return any
function g_resources.readFileContents(...) end
---@return any
function g_resources.writeFileContents(...) end
---@return any
function g_resources.guessFilePath(...) end
---@return any
function g_resources.makeDir(...) end
---@return any
function g_resources.deleteFile(...) end
---@return any
function g_resources.readCrashLog(...) end
---@return any
function g_resources.deleteCrashLog(...) end
---@return any
function g_resources.resolvePath(...) end
---@return any
function g_resources.isLoadedFromMemory(...) end
---@return any
function g_resources.isLoadedFromArchive(...) end
---@return any
function g_resources.listUpdateableFiles(...) end
---@return any
function g_resources.fileChecksum(...) end
---@return any
function g_resources.filesChecksums(...) end
---@return any
function g_resources.selfChecksum(...) end
---@return any
function g_resources.updateData(...) end
---@return any
function g_resources.updateExecutable(...) end
---@return any
function g_resources.createArchive(...) end
---@return any
function g_resources.decompressArchive(...) end
---@return any
function g_resources.setLayout(...) end
---@return any
function g_resources.getLayout(...) end

---@class g_adaptiveRenderer
g_adaptiveRenderer = {}
---@return any
function g_adaptiveRenderer.getLevel(...) end
---@return any
function g_adaptiveRenderer.setLevel(...) end
---@return any
function g_adaptiveRenderer.getDebugInfo(...) end

---@class g_window
g_window = {}
---@return any
function g_window.move(...) end
---@return any
function g_window.resize(...) end
---@return any
function g_window.show(...) end
---@return any
function g_window.hide(...) end
---@return any
function g_window.poll(...) end
---@return any
function g_window.maximize(...) end
---@return any
function g_window.minimize(...) end
---@return any
function g_window.restoreMouseCursor(...) end
---@return any
function g_window.showMouse(...) end
---@return any
function g_window.hideMouse(...) end
---@return any
function g_window.setTitle(...) end
---@return any
function g_window.setMouseCursor(...) end
---@return any
function g_window.setMinimumSize(...) end
---@return any
function g_window.setFullscreen(...) end
---@return any
function g_window.setVerticalSync(...) end
---@return any
function g_window.setIcon(...) end
---@return any
function g_window.setClipboardText(...) end
---@return any
function g_window.getDisplaySize(...) end
---@return any
function g_window.getClipboardText(...) end
---@return any
function g_window.getPlatformType(...) end
---@return any
function g_window.getDisplayWidth(...) end
---@return any
function g_window.getDisplayHeight(...) end
---@return any
function g_window.getUnmaximizedSize(...) end
---@return any
function g_window.getSize(...) end
---@return any
function g_window.getWidth(...) end
---@return any
function g_window.getHeight(...) end
---@return any
function g_window.getUnmaximizedPos(...) end
---@return any
function g_window.getPosition(...) end
---@return any
function g_window.getX(...) end
---@return any
function g_window.getY(...) end
---@return any
function g_window.getMousePosition(...) end
---@return any
function g_window.getKeyboardModifiers(...) end
---@return any
function g_window.isKeyPressed(...) end
---@return any
function g_window.isMouseButtonPressed(...) end
---@return any
function g_window.isVisible(...) end
---@return any
function g_window.isFullscreen(...) end
---@return any
function g_window.isMaximized(...) end
---@return any
function g_window.hasFocus(...) end
---@return any
function g_window.showTextEditor(...) end
---@return any
function g_window.flash(...) end

---@class g_mouse
g_mouse = {}
---@return any
function g_mouse.loadCursors(...) end
---@return any
function g_mouse.addCursor(...) end
---@return any
function g_mouse.pushCursor(...) end
---@return any
function g_mouse.popCursor(...) end
---@return any
function g_mouse.isCursorChanged(...) end
---@return any
function g_mouse.isPressed(...) end

---@class g_graphics
g_graphics = {}
---@return any
function g_graphics.getVendor(...) end
---@return any
function g_graphics.getRenderer(...) end
---@return any
function g_graphics.getVersion(...) end
---@return any
function g_graphics.getExtensions(...) end

---@class g_textures
g_textures = {}
---@return any
function g_textures.preload(...) end
---@return any
function g_textures.clearCache(...) end
---@return any
function g_textures.reload(...) end

---@class g_shaders
g_shaders = {}
---@return any
function g_shaders.createShader(...) end
---@return any
function g_shaders.createOutfitShader(...) end
---@return any
function g_shaders.addTexture(...) end

---@class g_ui
g_ui = {}
---@return any
function g_ui.clearStyles(...) end
---@return any
function g_ui.importStyle(...) end
---@return any
function g_ui.importStyleFromString(...) end
---@return any
function g_ui.getStyle(...) end
---@return any
function g_ui.getStyleClass(...) end
---@return any
function g_ui.loadUI(...) end
---@return any
function g_ui.loadUIFromString(...) end
---@return any
function g_ui.displayUI(...) end
---@return any
function g_ui.createWidget(...) end
---@return any
function g_ui.createWidgetFromOTML(...) end
---@return any
function g_ui.getRootWidget(...) end
---@return any
function g_ui.getDraggingWidget(...) end
---@return any
function g_ui.getPressedWidget(...) end
---@return any
function g_ui.setDebugBoxesDrawing(...) end
---@return any
function g_ui.isDrawingDebugBoxes(...) end
---@return any
function g_ui.isMouseGrabbed(...) end
---@return any
function g_ui.isKeyboardGrabbed(...) end

---@class g_fonts
g_fonts = {}
---@return any
function g_fonts.clearFonts(...) end
---@return any
function g_fonts.importFont(...) end
---@return any
function g_fonts.fontExists(...) end
---@return any
function g_fonts.setDefaultFont(...) end

---@class g_particles
g_particles = {}
---@return any
function g_particles.importParticle(...) end

---@class g_proxy
g_proxy = {}
---@return any
function g_proxy.addProxy(...) end
---@return any
function g_proxy.removeProxy(...) end
---@return any
function g_proxy.clear(...) end
---@return any
function g_proxy.setMaxActiveProxies(...) end
---@return any
function g_proxy.getProxies(...) end
---@return any
function g_proxy.getProxiesDebugInfo(...) end
---@return any
function g_proxy.getPing(...) end

---@class g_http
g_http = {}
---@return any
function g_http.get(...) end
---@return any
function g_http.post(...) end
---@return any
function g_http.download(...) end
---@return any
function g_http.ws(...) end
---@return any
function g_http.wsSend(...) end
---@return any
function g_http.wsClose(...) end
---@return any
function g_http.cancel(...) end
---@return any
function g_http.setUserAgent(...) end

---@class g_sounds
g_sounds = {}
---@return any
function g_sounds.preload(...) end
---@return any
function g_sounds.play(...) end
---@return any
function g_sounds.getChannel(...) end
---@return any
function g_sounds.stopAll(...) end
---@return any
function g_sounds.enableAudio(...) end
---@return any
function g_sounds.disableAudio(...) end
---@return any
function g_sounds.setAudioEnabled(...) end
---@return any
function g_sounds.isAudioEnabled(...) end

---@class ProtocolGame
ProtocolGame = {}
---@return any
function ProtocolGame:create(...) end
---@return any
function ProtocolGame:login(...) end
---@return any
function ProtocolGame:sendExtendedOpcode(...) end
---@return any
function ProtocolGame:addPosition(...) end
---@return any
function ProtocolGame:setMapDescription(...) end
---@return any
function ProtocolGame:setFloorDescription(...) end
---@return any
function ProtocolGame:setTileDescription(...) end
---@return any
function ProtocolGame:getOutfit(...) end
---@return any
function ProtocolGame:getThing(...) end
---@return any
function ProtocolGame:getCreature(...) end
---@return any
function ProtocolGame:getItem(...) end
---@return any
function ProtocolGame:getPosition(...) end

---@class Container
Container = {}
---@return any
function Container:getItem(...) end
---@return any
function Container:getItems(...) end
---@return any
function Container:getItemsCount(...) end
---@return any
function Container:getSlotPosition(...) end
---@return any
function Container:getName(...) end
---@return any
function Container:getId(...) end
---@return any
function Container:getCapacity(...) end
---@return any
function Container:getContainerItem(...) end
---@return any
function Container:hasParent(...) end
---@return any
function Container:isClosed(...) end
---@return any
function Container:isUnlocked(...) end
---@return any
function Container:hasPages(...) end
---@return any
function Container:getSize(...) end
---@return any
function Container:getFirstIndex(...) end

---@class Thing
Thing = {}
---@return any
function Thing:setId(...) end
---@return any
function Thing:setPosition(...) end
---@return any
function Thing:getId(...) end
---@return any
function Thing:getPosition(...) end
---@return any
function Thing:getStackPriority(...) end
---@return any
function Thing:getStackPos(...) end
---@return any
function Thing:getAnimationPhases(...) end
---@return any
function Thing:getTile(...) end
---@return any
function Thing:setMarked(...) end
---@return any
function Thing:isItem(...) end
---@return any
function Thing:isMonster(...) end
---@return any
function Thing:isNpc(...) end
---@return any
function Thing:isCreature(...) end
---@return any
function Thing:isEffect(...) end
---@return any
function Thing:isMissile(...) end
---@return any
function Thing:isPlayer(...) end
---@return any
function Thing:isLocalPlayer(...) end
---@return any
function Thing:isAnimatedText(...) end
---@return any
function Thing:isStaticText(...) end
---@return any
function Thing:isGround(...) end
---@return any
function Thing:isGroundBorder(...) end
---@return any
function Thing:isOnBottom(...) end
---@return any
function Thing:isOnTop(...) end
---@return any
function Thing:isContainer(...) end
---@return any
function Thing:isForceUse(...) end
---@return any
function Thing:isMultiUse(...) end
---@return any
function Thing:isRotateable(...) end
---@return any
function Thing:isNotMoveable(...) end
---@return any
function Thing:isPickupable(...) end
---@return any
function Thing:isIgnoreLook(...) end
---@return any
function Thing:isStackable(...) end
---@return any
function Thing:isHookSouth(...) end
---@return any
function Thing:isTranslucent(...) end
---@return any
function Thing:isFullGround(...) end
---@return any
function Thing:isMarketable(...) end
---@return any
function Thing:getMarketData(...) end
---@return any
function Thing:isUsable(...) end
---@return any
function Thing:isWrapable(...) end
---@return any
function Thing:isUnwrapable(...) end
---@return any
function Thing:isTopEffect(...) end
---@return any
function Thing:isLyingCorpse(...) end
---@return any
function Thing:getParentContainer(...) end
---@return any
function Thing:hide(...) end
---@return any
function Thing:show(...) end
---@return any
function Thing:setHidden(...) end
---@return any
function Thing:isHidden(...) end

---@class House
House = {}
---@return any
function House:create(...) end
---@return any
function House:setId(...) end
---@return any
function House:getId(...) end
---@return any
function House:setName(...) end
---@return any
function House:getName(...) end
---@return any
function House:setTownId(...) end
---@return any
function House:getTownId(...) end
---@return any
function House:setTile(...) end
---@return any
function House:getTile(...) end
---@return any
function House:setEntry(...) end
---@return any
function House:getEntry(...) end
---@return any
function House:addDoor(...) end
---@return any
function House:removeDoor(...) end
---@return any
function House:removeDoorById(...) end
---@return any
function House:setSize(...) end
---@return any
function House:getSize(...) end
---@return any
function House:setRent(...) end
---@return any
function House:getRent(...) end

---@class Spawn
Spawn = {}
---@return any
function Spawn:create(...) end
---@return any
function Spawn:setRadius(...) end
---@return any
function Spawn:getRadius(...) end
---@return any
function Spawn:setCenterPos(...) end
---@return any
function Spawn:getCenterPos(...) end
---@return any
function Spawn:addCreature(...) end
---@return any
function Spawn:removeCreature(...) end
---@return any
function Spawn:getCreatures(...) end

---@class Town
Town = {}
---@return any
function Town:create(...) end
---@return any
function Town:setId(...) end
---@return any
function Town:setName(...) end
---@return any
function Town:setPos(...) end
---@return any
function Town:setTemplePos(...) end
---@return any
function Town:getId(...) end
---@return any
function Town:getName(...) end
---@return any
function Town:getPos(...) end
---@return any
function Town:getTemplePos(...) end

---@class CreatureType
CreatureType = {}
---@return any
function CreatureType:create(...) end
---@return any
function CreatureType:setName(...) end
---@return any
function CreatureType:setOutfit(...) end
---@return any
function CreatureType:setSpawnTime(...) end
---@return any
function CreatureType:getName(...) end
---@return any
function CreatureType:getOutfit(...) end
---@return any
function CreatureType:getSpawnTime(...) end
---@return any
function CreatureType:cast(...) end

---@class Creature : Thing
Creature = {}
---@return any
function Creature:create(...) end
---@return any
function Creature:getId(...) end
---@return any
function Creature:getName(...) end
---@return any
function Creature:setName(...) end
---@return any
function Creature:setManaPercent(...) end
---@return any
function Creature:getManaPercent(...) end
---@return any
function Creature:setHealthPercent(...) end
---@return any
function Creature:getHealthPercent(...) end
---@return any
function Creature:getSpeed(...) end
---@return any
function Creature:setSpeed(...) end
---@return any
function Creature:getBaseSpeed(...) end
---@return any
function Creature:setBaseSpeed(...) end
---@return any
function Creature:getSkull(...) end
---@return any
function Creature:getShield(...) end
---@return any
function Creature:getEmblem(...) end
---@return any
function Creature:setSkull(...) end
---@return any
function Creature:setShield(...) end
---@return any
function Creature:setEmblem(...) end
---@return any
function Creature:getType(...) end
---@return any
function Creature:getIcon(...) end
---@return any
function Creature:setOutfit(...) end
---@return any
function Creature:getOutfit(...) end
---@return any
function Creature:setOutfitColor(...) end
---@return any
function Creature:getDirection(...) end
---@return any
function Creature:getWalkDirection(...) end
---@return any
function Creature:getStepDuration(...) end
---@return any
function Creature:getStepProgress(...) end
---@return any
function Creature:getWalkTicksElapsed(...) end
---@return any
function Creature:getStepTicksLeft(...) end
---@return any
function Creature:setDirection(...) end
---@return any
function Creature:setSkullTexture(...) end
---@return any
function Creature:setShieldTexture(...) end
---@return any
function Creature:setEmblemTexture(...) end
---@return any
function Creature:setTypeTexture(...) end
---@return any
function Creature:setIconTexture(...) end
---@return any
function Creature:showStaticSquare(...) end
---@return any
function Creature:hideStaticSquare(...) end
---@return any
function Creature:isWalking(...) end
---@return any
function Creature:isInvisible(...) end
---@return any
function Creature:isDead(...) end
---@return any
function Creature:isRemoved(...) end
---@return any
function Creature:canBeSeen(...) end
---@return any
function Creature:canShoot(...) end
---@return any
function Creature:jump(...) end
---@return any
function Creature:getPrewalkingPosition(...) end
---@return any
function Creature:setInformationColor(...) end
---@return any
function Creature:resetInformationColor(...) end
---@return any
function Creature:setInformationOffset(...) end
---@return any
function Creature:getInformationOffset(...) end
---@return any
function Creature:setText(...) end
---@return any
function Creature:getText(...) end
---@return any
function Creature:clearText(...) end
---@return any
function Creature:setTitle(...) end
---@return any
function Creature:clearTitle(...) end
---@return any
function Creature:getTitle(...) end
---@return any
function Creature:isTimedSquareVisible(...) end
---@return any
function Creature:getTimedSquareColor(...) end
---@return any
function Creature:isStaticSquareVisible(...) end
---@return any
function Creature:getStaticSquareColor(...) end
---@return any
function Creature:addTopWidget(...) end
---@return any
function Creature:addBottomWidget(...) end
---@return any
function Creature:addDirectionalWidget(...) end
---@return any
function Creature:removeTopWidget(...) end
---@return any
function Creature:removeBottomWidget(...) end
---@return any
function Creature:removeDirectionalWidget(...) end
---@return any
function Creature:getTopWidgets(...) end
---@return any
function Creature:getBottomWidgets(...) end
---@return any
function Creature:getDirectionalWdigets(...) end
---@return any
function Creature:clearWidgets(...) end
---@return any
function Creature:clearTopWidgets(...) end
---@return any
function Creature:clearBottomWidgets(...) end
---@return any
function Creature:clearDirectionalWidgets(...) end
---@return any
function Creature:setProgressBar(...) end
---@return any
function Creature:getProgressBarPercent(...) end
function Creature.create(...) end

---@class ItemType
ItemType = {}
---@return any
function ItemType:getServerId(...) end
---@return any
function ItemType:getClientId(...) end
---@return any
function ItemType:isWritable(...) end

---@class ThingType
ThingType = {}
---@return any
function ThingType:create(...) end
---@return any
function ThingType:getId(...) end
---@return any
function ThingType:getClothSlot(...) end
---@return any
function ThingType:getCategory(...) end
---@return any
function ThingType:getSize(...) end
---@return any
function ThingType:getWidth(...) end
---@return any
function ThingType:getHeight(...) end
---@return any
function ThingType:getDisplacement(...) end
---@return any
function ThingType:getDisplacementX(...) end
---@return any
function ThingType:getDisplacementY(...) end
---@return any
function ThingType:getExactSize(...) end
---@return any
function ThingType:getRealSize(...) end
---@return any
function ThingType:getLayers(...) end
---@return any
function ThingType:getNumPatternX(...) end
---@return any
function ThingType:getNumPatternY(...) end
---@return any
function ThingType:getNumPatternZ(...) end
---@return any
function ThingType:getAnimationPhases(...) end
---@return any
function ThingType:getGroundSpeed(...) end
---@return any
function ThingType:getMaxTextLength(...) end
---@return any
function ThingType:getLight(...) end
---@return any
function ThingType:getMinimapColor(...) end
---@return any
function ThingType:getLensHelp(...) end
---@return any
function ThingType:getElevation(...) end
---@return any
function ThingType:isGround(...) end
---@return any
function ThingType:isGroundBorder(...) end
---@return any
function ThingType:isOnBottom(...) end
---@return any
function ThingType:isOnTop(...) end
---@return any
function ThingType:isContainer(...) end
---@return any
function ThingType:isStackable(...) end
---@return any
function ThingType:isForceUse(...) end
---@return any
function ThingType:isMultiUse(...) end
---@return any
function ThingType:isWritable(...) end
---@return any
function ThingType:isChargeable(...) end
---@return any
function ThingType:isWritableOnce(...) end
---@return any
function ThingType:isFluidContainer(...) end
---@return any
function ThingType:isSplash(...) end
---@return any
function ThingType:isNotWalkable(...) end
---@return any
function ThingType:isNotMoveable(...) end
---@return any
function ThingType:blockProjectile(...) end
---@return any
function ThingType:isNotPathable(...) end
---@return any
function ThingType:setPathable(...) end
---@return any
function ThingType:isPickupable(...) end
---@return any
function ThingType:isHangable(...) end
---@return any
function ThingType:isHookSouth(...) end
---@return any
function ThingType:isHookEast(...) end
---@return any
function ThingType:isRotateable(...) end
---@return any
function ThingType:hasLight(...) end
---@return any
function ThingType:isDontHide(...) end
---@return any
function ThingType:isTranslucent(...) end
---@return any
function ThingType:hasDisplacement(...) end
---@return any
function ThingType:hasElevation(...) end
---@return any
function ThingType:isLyingCorpse(...) end
---@return any
function ThingType:isAnimateAlways(...) end
---@return any
function ThingType:hasMiniMapColor(...) end
---@return any
function ThingType:hasLensHelp(...) end
---@return any
function ThingType:isFullGround(...) end
---@return any
function ThingType:isIgnoreLook(...) end
---@return any
function ThingType:isCloth(...) end
---@return any
function ThingType:isMarketable(...) end
---@return any
function ThingType:getMarketData(...) end
---@return any
function ThingType:isUsable(...) end
---@return any
function ThingType:isWrapable(...) end
---@return any
function ThingType:isUnwrapable(...) end
---@return any
function ThingType:isTopEffect(...) end
---@return any
function ThingType:getSprites(...) end
---@return any
function ThingType:hasAttribute(...) end
---@return any
function ThingType:exportImage(...) end

---@class Item : Thing
Item = {}
---@return any
function Item:create(...) end
---@return any
function Item:createOtb(...) end
---@return any
function Item:clone(...) end
---@return any
function Item:getContainerItems(...) end
---@return any
function Item:getContainerItem(...) end
---@return any
function Item:addContainerItem(...) end
---@return any
function Item:addContainerItemIndexed(...) end
---@return any
function Item:removeContainerItem(...) end
---@return any
function Item:clearContainerItems(...) end
---@return any
function Item:setCount(...) end
---@return any
function Item:getCount(...) end
---@return any
function Item:getSubType(...) end
---@return any
function Item:getCountOrSubType(...) end
---@return any
function Item:getId(...) end
---@return any
function Item:getServerId(...) end
---@return any
function Item:getName(...) end
---@return any
function Item:getDescription(...) end
---@return any
function Item:getText(...) end
---@return any
function Item:setDescription(...) end
---@return any
function Item:setText(...) end
---@return any
function Item:getUniqueId(...) end
---@return any
function Item:getActionId(...) end
---@return any
function Item:setUniqueId(...) end
---@return any
function Item:setActionId(...) end
---@return any
function Item:getTeleportDestination(...) end
---@return any
function Item:setTeleportDestination(...) end
---@return any
function Item:isStackable(...) end
---@return any
function Item:isMarketable(...) end
---@return any
function Item:isFluidContainer(...) end
---@return any
function Item:getMarketData(...) end
---@return any
function Item:getClothSlot(...) end
---@return any
function Item:getTooltip(...) end
---@return any
function Item:setTooltip(...) end
---@return any
function Item:getQuickLootFlags(...) end
---@return any
function Item:setQuickLootFlags(...) end
---@return any
function Item:setShader(...) end
---@return any
function Item:getShader(...) end
---@return any
function Item:setCustomAttribute(...) end
---@return any
function Item:getCustomAttribute(...) end
function Item.create(...) end

---@class Effect : Thing
Effect = {}
---@return any
function Effect:create(...) end
---@return any
function Effect:setId(...) end

---@class Missile : Thing
Missile = {}
---@return any
function Missile:create(...) end
---@return any
function Missile:setId(...) end
---@return any
function Missile:getId(...) end
---@return any
function Missile:getSource(...) end
---@return any
function Missile:getDestination(...) end
---@return any
function Missile:setPath(...) end

---@class StaticText : Thing
StaticText = {}
---@return any
function StaticText:create(...) end
---@return any
function StaticText:addMessage(...) end
---@return any
function StaticText:addColoredMessage(...) end
---@return any
function StaticText:setText(...) end
---@return any
function StaticText:setFont(...) end
---@return any
function StaticText:setColor(...) end
---@return any
function StaticText:getColor(...) end
---@return any
function StaticText:getText(...) end

---@class AnimatedText : Thing
AnimatedText = {}
---@return any
function AnimatedText:getText(...) end
---@return any
function AnimatedText:getOffset(...) end
---@return any
function AnimatedText:getColor(...) end

---@class LocalPlayer : Player
LocalPlayer = {}
---@return any
function LocalPlayer:unlockWalk(...) end
---@return any
function LocalPlayer:lockWalk(...) end
---@return any
function LocalPlayer:isWalkLocked(...) end
---@return any
function LocalPlayer:canWalk(...) end
---@return any
function LocalPlayer:setStates(...) end
---@return any
function LocalPlayer:setSkill(...) end
---@return any
function LocalPlayer:setBaseSkill(...) end
---@return any
function LocalPlayer:setHealth(...) end
---@return any
function LocalPlayer:setTotalCapacity(...) end
---@return any
function LocalPlayer:setFreeCapacity(...) end
---@return any
function LocalPlayer:setExperience(...) end
---@return any
function LocalPlayer:setLevel(...) end
---@return any
function LocalPlayer:setMana(...) end
---@return any
function LocalPlayer:setMagicLevel(...) end
---@return any
function LocalPlayer:setSoul(...) end
---@return any
function LocalPlayer:setStamina(...) end
---@return any
function LocalPlayer:setKnown(...) end
---@return any
function LocalPlayer:setInventoryItem(...) end
---@return any
function LocalPlayer:getStates(...) end
---@return any
function LocalPlayer:getSkillLevel(...) end
---@return any
function LocalPlayer:getSkillBaseLevel(...) end
---@return any
function LocalPlayer:getSkillLevelPercent(...) end
---@return any
function LocalPlayer:getHealth(...) end
---@return any
function LocalPlayer:getMaxHealth(...) end
---@return any
function LocalPlayer:getFreeCapacity(...) end
---@return any
function LocalPlayer:getExperience(...) end
---@return any
function LocalPlayer:getLevel(...) end
---@return any
function LocalPlayer:getLevelPercent(...) end
---@return any
function LocalPlayer:getMana(...) end
---@return any
function LocalPlayer:getMaxMana(...) end
---@return any
function LocalPlayer:getMagicLevel(...) end
---@return any
function LocalPlayer:getMagicLevelPercent(...) end
---@return any
function LocalPlayer:getSoul(...) end
---@return any
function LocalPlayer:getStamina(...) end
---@return any
function LocalPlayer:getOfflineTrainingTime(...) end
---@return any
function LocalPlayer:getRegenerationTime(...) end
---@return any
function LocalPlayer:getBaseMagicLevel(...) end
---@return any
function LocalPlayer:getTotalCapacity(...) end
---@return any
function LocalPlayer:getInventoryItem(...) end
---@return any
function LocalPlayer:getVocation(...) end
---@return any
function LocalPlayer:getBlessings(...) end
---@return any
function LocalPlayer:isPremium(...) end
---@return any
function LocalPlayer:isKnown(...) end
---@return any
function LocalPlayer:isPreWalking(...) end
---@return any
function LocalPlayer:hasSight(...) end
---@return any
function LocalPlayer:isAutoWalking(...) end
---@return any
function LocalPlayer:isServerWalking(...) end
---@return any
function LocalPlayer:stopAutoWalk(...) end
---@return any
function LocalPlayer:autoWalk(...) end
---@return any
function LocalPlayer:preWalk(...) end
---@return any
function LocalPlayer:dumpWalkMatrix(...) end
---@return any
function LocalPlayer:startServerWalking(...) end
---@return any
function LocalPlayer:finishServerWalking(...) end

---@class Tile
Tile = {}
---@return any
function Tile:clean(...) end
---@return any
function Tile:addThing(...) end
---@return any
function Tile:getThing(...) end
---@return any
function Tile:getThings(...) end
---@return any
function Tile:getEffect(...) end
---@return any
function Tile:getEffects(...) end
---@return any
function Tile:getItems(...) end
---@return any
function Tile:getThingStackPos(...) end
---@return any
function Tile:getThingCount(...) end
---@return any
function Tile:getTopThing(...) end
---@return any
function Tile:removeThing(...) end
---@return any
function Tile:getTopLookThing(...) end
---@return any
function Tile:getTopLookThingEx(...) end
---@return any
function Tile:getTopUseThing(...) end
---@return any
function Tile:getTopCreature(...) end
---@return any
function Tile:getTopCreatureEx(...) end
---@return any
function Tile:getTopMoveThing(...) end
---@return any
function Tile:getTopMultiUseThing(...) end
---@return any
function Tile:getTopMultiUseThingEx(...) end
---@return any
function Tile:getPosition(...) end
---@return any
function Tile:getDrawElevation(...) end
---@return any
function Tile:getCreatures(...) end
---@return any
function Tile:getGround(...) end
---@return any
function Tile:isWalkable(...) end
---@return any
function Tile:isHouseTile(...) end
---@return any
function Tile:isFullGround(...) end
---@return any
function Tile:isFullyOpaque(...) end
---@return any
function Tile:isLookPossible(...) end
---@return any
function Tile:isBlockingProjectile(...) end
---@return any
function Tile:hasCreature(...) end
---@return any
function Tile:hasBlockingCreature(...) end
---@return any
function Tile:isEmpty(...) end
---@return any
function Tile:isClickable(...) end
---@return any
function Tile:isPathable(...) end
---@return any
function Tile:overwriteMinimapColor(...) end
---@return any
function Tile:select(...) end
---@return any
function Tile:unselect(...) end
---@return any
function Tile:isSelected(...) end
---@return any
function Tile:remFlag(...) end
---@return any
function Tile:setFlag(...) end
---@return any
function Tile:setFlags(...) end
---@return any
function Tile:getFlags(...) end
---@return any
function Tile:hasFlag(...) end
---@return any
function Tile:getElevation(...) end
---@return any
function Tile:hasElevation(...) end
---@return any
function Tile:isBlocking(...) end
---@return any
function Tile:canShoot(...) end
---@return any
function Tile:setWidget(...) end
---@return any
function Tile:getWidget(...) end
---@return any
function Tile:removeWidget(...) end
---@return any
function Tile:setText(...) end
---@return any
function Tile:getText(...) end
---@return any
function Tile:setTimer(...) end
---@return any
function Tile:getTimer(...) end
---@return any
function Tile:setFill(...) end

---@class UIItem
UIItem = {}
---@return any
function UIItem:create(...) end
---@return any
function UIItem:setItemId(...) end
---@return any
function UIItem:setItemCount(...) end
---@return any
function UIItem:setItemSubType(...) end
---@return any
function UIItem:setItemVisible(...) end
---@return any
function UIItem:setItem(...) end
---@return any
function UIItem:setVirtual(...) end
---@return any
function UIItem:setShowCount(...) end
---@return any
function UIItem:setItemShader(...) end
---@return any
function UIItem:clearItem(...) end
---@return any
function UIItem:getItemId(...) end
---@return any
function UIItem:getItemCount(...) end
---@return any
function UIItem:getItemSubType(...) end
---@return any
function UIItem:getItemCountOrSubType(...) end
---@return any
function UIItem:getItem(...) end
---@return any
function UIItem:isVirtual(...) end
---@return any
function UIItem:isItemVisible(...) end

---@class UISprite
UISprite = {}
---@return any
function UISprite:create(...) end
---@return any
function UISprite:setSpriteId(...) end
---@return any
function UISprite:clearSprite(...) end
---@return any
function UISprite:getSpriteId(...) end
---@return any
function UISprite:setSpriteColor(...) end
---@return any
function UISprite:hasSprite(...) end

---@class UICreature
UICreature = {}
---@return any
function UICreature:create(...) end
---@return any
function UICreature:setCreature(...) end
---@return any
function UICreature:setOutfit(...) end
---@return any
function UICreature:setFixedCreatureSize(...) end
---@return any
function UICreature:getCreature(...) end
---@return any
function UICreature:getOutfit(...) end
---@return any
function UICreature:isFixedCreatureSize(...) end
---@return any
function UICreature:setAutoRotating(...) end
---@return any
function UICreature:setDirection(...) end
---@return any
function UICreature:getDirection(...) end
---@return any
function UICreature:setScale(...) end
---@return any
function UICreature:getScale(...) end
---@return any
function UICreature:setAnimate(...) end
---@return any
function UICreature:isAnimating(...) end
---@return any
function UICreature:setCenter(...) end
---@return any
function UICreature:setOldScaling(...) end

---@class UIMap
UIMap = {}
---@return any
function UIMap:create(...) end
---@return any
function UIMap:drawSelf(...) end
---@return any
function UIMap:movePixels(...) end
---@return any
function UIMap:setZoom(...) end
---@return any
function UIMap:zoomIn(...) end
---@return any
function UIMap:zoomOut(...) end
---@return any
function UIMap:followCreature(...) end
---@return any
function UIMap:setCameraPosition(...) end
---@return any
function UIMap:setMaxZoomIn(...) end
---@return any
function UIMap:setMaxZoomOut(...) end
---@return any
function UIMap:setMultifloor(...) end
---@return any
function UIMap:lockVisibleFloor(...) end
---@return any
function UIMap:unlockVisibleFloor(...) end
---@return any
function UIMap:setVisibleDimension(...) end
---@return any
function UIMap:setDrawFlags(...) end
---@return any
function UIMap:setDrawTexts(...) end
---@return any
function UIMap:setDrawNames(...) end
---@return any
function UIMap:setDrawHealthBars(...) end
---@return any
function UIMap:setDrawHealthBarsOnTop(...) end
---@return any
function UIMap:setDrawLights(...) end
---@return any
function UIMap:setDrawManaBar(...) end
---@return any
function UIMap:setDrawPlayerBars(...) end
---@return any
function UIMap:setAnimated(...) end
---@return any
function UIMap:setKeepAspectRatio(...) end
---@return any
function UIMap:setMinimumAmbientLight(...) end
---@return any
function UIMap:setLimitVisibleRange(...) end
---@return any
function UIMap:setFloorFading(...) end
---@return any
function UIMap:setCrosshair(...) end
---@return any
function UIMap:setShader(...) end
---@return any
function UIMap:isMultifloor(...) end
---@return any
function UIMap:isDrawingTexts(...) end
---@return any
function UIMap:isDrawingNames(...) end
---@return any
function UIMap:isDrawingHealthBars(...) end
---@return any
function UIMap:isDrawingHealthBarsOnTop(...) end
---@return any
function UIMap:isDrawingLights(...) end
---@return any
function UIMap:isDrawingManaBar(...) end
---@return any
function UIMap:isLimitVisibleRangeEnabled(...) end
---@return any
function UIMap:isAnimating(...) end
---@return any
function UIMap:isKeepAspectRatioEnabled(...) end
---@return any
function UIMap:getVisibleDimension(...) end
---@return any
function UIMap:getFollowingCreature(...) end
---@return any
function UIMap:getDrawFlags(...) end
---@return any
function UIMap:getCameraPosition(...) end
---@return any
function UIMap:getPosition(...) end
---@return any
function UIMap:getPositionOffset(...) end
---@return any
function UIMap:getTile(...) end
---@return any
function UIMap:getMaxZoomIn(...) end
---@return any
function UIMap:getMaxZoomOut(...) end
---@return any
function UIMap:getZoom(...) end
---@return any
function UIMap:getMinimumAmbientLight(...) end
---@return any
function UIMap:getShader(...) end

---@class UIMinimap
UIMinimap = {}
---@return any
function UIMinimap:create(...) end
---@return any
function UIMinimap:zoomIn(...) end
---@return any
function UIMinimap:zoomOut(...) end
---@return any
function UIMinimap:setZoom(...) end
---@return any
function UIMinimap:setMixZoom(...) end
---@return any
function UIMinimap:setMaxZoom(...) end
---@return any
function UIMinimap:setCameraPosition(...) end
---@return any
function UIMinimap:floorUp(...) end
---@return any
function UIMinimap:floorDown(...) end
---@return any
function UIMinimap:getTilePoint(...) end
---@return any
function UIMinimap:getTilePosition(...) end
---@return any
function UIMinimap:getTileRect(...) end
---@return any
function UIMinimap:getCameraPosition(...) end
---@return any
function UIMinimap:getMinZoom(...) end
---@return any
function UIMinimap:getMaxZoom(...) end
---@return any
function UIMinimap:getZoom(...) end
---@return any
function UIMinimap:getScale(...) end
---@return any
function UIMinimap:anchorPosition(...) end
---@return any
function UIMinimap:fillPosition(...) end
---@return any
function UIMinimap:centerInPosition(...) end

---@class UIProgressRect
UIProgressRect = {}
---@return any
function UIProgressRect:create(...) end
---@return any
function UIProgressRect:setPercent(...) end
---@return any
function UIProgressRect:getPercent(...) end

---@class UIGraph
UIGraph = {}
---@return any
function UIGraph:create(...) end
---@return any
function UIGraph:addValue(...) end
---@return any
function UIGraph:clear(...) end
---@return any
function UIGraph:setLineWidth(...) end
---@return any
function UIGraph:setCapacity(...) end
---@return any
function UIGraph:setTitle(...) end
---@return any
function UIGraph:setShowLabels(...) end

---@class Config
Config = {}
---@return any
function Config:save(...) end
---@return any
function Config:setValue(...) end
---@return any
function Config:setList(...) end
---@return any
function Config:getValue(...) end
---@return any
function Config:getList(...) end
---@return any
function Config:exists(...) end
---@return any
function Config:remove(...) end
---@return any
function Config:setNode(...) end
---@return any
function Config:getNode(...) end
---@return any
function Config:getNodeSize(...) end
---@return any
function Config:mergeNode(...) end
---@return any
function Config:getFileName(...) end

---@class Module
Module = {}
---@return any
function Module:load(...) end
---@return any
function Module:unload(...) end
---@return any
function Module:reload(...) end
---@return any
function Module:canReload(...) end
---@return any
function Module:canUnload(...) end
---@return any
function Module:isLoaded(...) end
---@return any
function Module:isReloadble(...) end
---@return any
function Module:isSandboxed(...) end
---@return any
function Module:getDescription(...) end
---@return any
function Module:getName(...) end
---@return any
function Module:getAuthor(...) end
---@return any
function Module:getWebsite(...) end
---@return any
function Module:getVersion(...) end
---@return any
function Module:getSandbox(...) end
---@return any
function Module:isAutoLoad(...) end
---@return any
function Module:getAutoLoadPriority(...) end

---@class Event
Event = {}
---@return any
function Event:cancel(...) end
---@return any
function Event:execute(...) end
---@return any
function Event:isCanceled(...) end
---@return any
function Event:isExecuted(...) end

---@class ScheduledEvent
ScheduledEvent = {}
---@return any
function ScheduledEvent:nextCycle(...) end
---@return any
function ScheduledEvent:ticks(...) end
---@return any
function ScheduledEvent:remainingTicks(...) end
---@return any
function ScheduledEvent:delay(...) end
---@return any
function ScheduledEvent:cyclesExecuted(...) end
---@return any
function ScheduledEvent:maxCycles(...) end

---@class UIWidget
UIWidget = {}
---@return any
function UIWidget:create(...) end
---@return any
function UIWidget:addChild(...) end
---@return any
function UIWidget:insertChild(...) end
---@return any
function UIWidget:removeChild(...) end
---@return any
function UIWidget:focusChild(...) end
---@return any
function UIWidget:focusNextChild(...) end
---@return any
function UIWidget:focusPreviousChild(...) end
---@return any
function UIWidget:lowerChild(...) end
---@return any
function UIWidget:raiseChild(...) end
---@return any
function UIWidget:moveChildToIndex(...) end
---@return any
function UIWidget:reorderChildren(...) end
---@return any
function UIWidget:lockChild(...) end
---@return any
function UIWidget:unlockChild(...) end
---@return any
function UIWidget:mergeStyle(...) end
---@return any
function UIWidget:applyStyle(...) end
---@return any
function UIWidget:addAnchor(...) end
---@return any
function UIWidget:removeAnchor(...) end
---@return any
function UIWidget:fill(...) end
---@return any
function UIWidget:centerIn(...) end
---@return any
function UIWidget:breakAnchors(...) end
---@return any
function UIWidget:updateParentLayout(...) end
---@return any
function UIWidget:updateLayout(...) end
---@return any
function UIWidget:lock(...) end
---@return any
function UIWidget:unlock(...) end
---@return any
function UIWidget:focus(...) end
---@return any
function UIWidget:lower(...) end
---@return any
function UIWidget:raise(...) end
---@return any
function UIWidget:grabMouse(...) end
---@return any
function UIWidget:ungrabMouse(...) end
---@return any
function UIWidget:grabKeyboard(...) end
---@return any
function UIWidget:ungrabKeyboard(...) end
---@return any
function UIWidget:bindRectToParent(...) end
---@return any
function UIWidget:destroy(...) end
---@return any
function UIWidget:destroyChildren(...) end
---@return any
function UIWidget:setId(...) end
---@return any
function UIWidget:setParent(...) end
---@return any
function UIWidget:setLayout(...) end
---@return any
function UIWidget:setRect(...) end
---@return any
function UIWidget:setStyle(...) end
---@return any
function UIWidget:setStyleFromNode(...) end
---@return any
function UIWidget:setEnabled(...) end
---@return any
function UIWidget:setVisible(...) end
---@return any
function UIWidget:setOn(...) end
---@return any
function UIWidget:setChecked(...) end
---@return any
function UIWidget:setFocusable(...) end
---@return any
function UIWidget:setPhantom(...) end
---@return any
function UIWidget:setDraggable(...) end
---@return any
function UIWidget:setFixedSize(...) end
---@return any
function UIWidget:setClipping(...) end
---@return any
function UIWidget:setLastFocusReason(...) end
---@return any
function UIWidget:setAutoFocusPolicy(...) end
---@return any
function UIWidget:setAutoRepeatDelay(...) end
---@return any
function UIWidget:setVirtualOffset(...) end
---@return any
function UIWidget:isVisible(...) end
---@return any
function UIWidget:isChildLocked(...) end
---@return any
function UIWidget:hasChild(...) end
---@return any
function UIWidget:getChildIndex(...) end
---@return any
function UIWidget:getMarginRect(...) end
---@return any
function UIWidget:getPaddingRect(...) end
---@return any
function UIWidget:getChildrenRect(...) end
---@return any
function UIWidget:getAnchoredLayout(...) end
---@return any
function UIWidget:getRootParent(...) end
---@return any
function UIWidget:getChildAfter(...) end
---@return any
function UIWidget:getChildBefore(...) end
---@return any
function UIWidget:getChildById(...) end
---@return any
function UIWidget:getChildByPos(...) end
---@return any
function UIWidget:getChildByIndex(...) end
---@return any
function UIWidget:recursiveGetChildById(...) end
---@return any
function UIWidget:recursiveGetChildByPos(...) end
---@return any
function UIWidget:recursiveGetChildren(...) end
---@return any
function UIWidget:recursiveGetChildrenByPos(...) end
---@return any
function UIWidget:recursiveGetChildrenByMarginPos(...) end
---@return any
function UIWidget:backwardsGetWidgetById(...) end
---@return any
function UIWidget:resize(...) end
---@return any
function UIWidget:move(...) end
---@return any
function UIWidget:hide(...) end
---@return any
function UIWidget:show(...) end
---@return any
function UIWidget:disable(...) end
---@return any
function UIWidget:enable(...) end
---@return any
function UIWidget:isActive(...) end
---@return any
function UIWidget:isEnabled(...) end
---@return any
function UIWidget:isDisabled(...) end
---@return any
function UIWidget:isFocused(...) end
---@return any
function UIWidget:isHovered(...) end
---@return any
function UIWidget:isPressed(...) end
---@return any
function UIWidget:isFirst(...) end
---@return any
function UIWidget:isMiddle(...) end
---@return any
function UIWidget:isLast(...) end
---@return any
function UIWidget:isAlternate(...) end
---@return any
function UIWidget:isChecked(...) end
---@return any
function UIWidget:isOn(...) end
---@return any
function UIWidget:isDragging(...) end
---@return any
function UIWidget:isHidden(...) end
---@return any
function UIWidget:isExplicitlyEnabled(...) end
---@return any
function UIWidget:isExplicitlyVisible(...) end
---@return any
function UIWidget:isAutoDraw(...) end
---@return any
function UIWidget:isFocusable(...) end
---@return any
function UIWidget:isPhantom(...) end
---@return any
function UIWidget:isDraggable(...) end
---@return any
function UIWidget:isFixedSize(...) end
---@return any
function UIWidget:isClipping(...) end
---@return any
function UIWidget:isDestroyed(...) end
---@return any
function UIWidget:hasChildren(...) end
---@return any
function UIWidget:containsMarginPoint(...) end
---@return any
function UIWidget:containsPaddingPoint(...) end
---@return any
function UIWidget:containsPoint(...) end
---@return any
function UIWidget:getId(...) end
---@return any
function UIWidget:getSource(...) end
---@return any
function UIWidget:getParent(...) end
---@return any
function UIWidget:getFocusedChild(...) end
---@return any
function UIWidget:getChildren(...) end
---@return any
function UIWidget:getFirstChild(...) end
---@return any
function UIWidget:getLastChild(...) end
---@return any
function UIWidget:getLayout(...) end
---@return any
function UIWidget:getStyle(...) end
---@return any
function UIWidget:getChildCount(...) end
---@return any
function UIWidget:getLastFocusReason(...) end
---@return any
function UIWidget:getAutoFocusPolicy(...) end
---@return any
function UIWidget:getAutoRepeatDelay(...) end
---@return any
function UIWidget:getVirtualOffset(...) end
---@return any
function UIWidget:getStyleName(...) end
---@return any
function UIWidget:getLastClickPosition(...) end
---@return any
function UIWidget:setX(...) end
---@return any
function UIWidget:setY(...) end
---@return any
function UIWidget:setWidth(...) end
---@return any
function UIWidget:setHeight(...) end
---@return any
function UIWidget:setSize(...) end
---@return any
function UIWidget:setPosition(...) end
---@return any
function UIWidget:setColor(...) end
---@return any
function UIWidget:setBackgroundColor(...) end
---@return any
function UIWidget:setBackgroundOffsetX(...) end
---@return any
function UIWidget:setBackgroundOffsetY(...) end
---@return any
function UIWidget:setBackgroundOffset(...) end
---@return any
function UIWidget:setBackgroundWidth(...) end
---@return any
function UIWidget:setBackgroundHeight(...) end
---@return any
function UIWidget:setBackgroundSize(...) end
---@return any
function UIWidget:setBackgroundRect(...) end
---@return any
function UIWidget:setIcon(...) end
---@return any
function UIWidget:setIconColor(...) end
---@return any
function UIWidget:setIconOffsetX(...) end
---@return any
function UIWidget:setIconOffsetY(...) end
---@return any
function UIWidget:setIconOffset(...) end
---@return any
function UIWidget:setIconWidth(...) end
---@return any
function UIWidget:setIconHeight(...) end
---@return any
function UIWidget:setIconSize(...) end
---@return any
function UIWidget:setIconRect(...) end
---@return any
function UIWidget:setIconClip(...) end
---@return any
function UIWidget:setIconAlign(...) end
---@return any
function UIWidget:setBorderWidth(...) end
---@return any
function UIWidget:setBorderWidthTop(...) end
---@return any
function UIWidget:setBorderWidthRight(...) end
---@return any
function UIWidget:setBorderWidthBottom(...) end
---@return any
function UIWidget:setBorderWidthLeft(...) end
---@return any
function UIWidget:setBorderColor(...) end
---@return any
function UIWidget:setBorderColorTop(...) end
---@return any
function UIWidget:setBorderColorRight(...) end
---@return any
function UIWidget:setBorderColorBottom(...) end
---@return any
function UIWidget:setBorderColorLeft(...) end
---@return any
function UIWidget:setMargin(...) end
---@return any
function UIWidget:setMarginHorizontal(...) end
---@return any
function UIWidget:setMarginVertical(...) end
---@return any
function UIWidget:setMarginTop(...) end
---@return any
function UIWidget:setMarginRight(...) end
---@return any
function UIWidget:setMarginBottom(...) end
---@return any
function UIWidget:setMarginLeft(...) end
---@return any
function UIWidget:setPadding(...) end
---@return any
function UIWidget:setPaddingHorizontal(...) end
---@return any
function UIWidget:setPaddingVertical(...) end
---@return any
function UIWidget:setPaddingTop(...) end
---@return any
function UIWidget:setPaddingRight(...) end
---@return any
function UIWidget:setPaddingBottom(...) end
---@return any
function UIWidget:setPaddingLeft(...) end
---@return any
function UIWidget:setOpacity(...) end
---@return any
function UIWidget:setRotation(...) end
---@return any
function UIWidget:getX(...) end
---@return any
function UIWidget:getY(...) end
---@return any
function UIWidget:getPosition(...) end
---@return any
function UIWidget:getWidth(...) end
---@return any
function UIWidget:getHeight(...) end
---@return any
function UIWidget:getSize(...) end
---@return any
function UIWidget:getRect(...) end
---@return any
function UIWidget:getColor(...) end
---@return any
function UIWidget:getBackgroundColor(...) end
---@return any
function UIWidget:getBackgroundOffsetX(...) end
---@return any
function UIWidget:getBackgroundOffsetY(...) end
---@return any
function UIWidget:getBackgroundOffset(...) end
---@return any
function UIWidget:getBackgroundWidth(...) end
---@return any
function UIWidget:getBackgroundHeight(...) end
---@return any
function UIWidget:getBackgroundSize(...) end
---@return any
function UIWidget:getBackgroundRect(...) end
---@return any
function UIWidget:getIconColor(...) end
---@return any
function UIWidget:getIconOffsetX(...) end
---@return any
function UIWidget:getIconOffsetY(...) end
---@return any
function UIWidget:getIconOffset(...) end
---@return any
function UIWidget:getIconWidth(...) end
---@return any
function UIWidget:getIconHeight(...) end
---@return any
function UIWidget:getIconSize(...) end
---@return any
function UIWidget:getIconRect(...) end
---@return any
function UIWidget:getIconClip(...) end
---@return any
function UIWidget:getIconAlign(...) end
---@return any
function UIWidget:getIconPath(...) end
---@return any
function UIWidget:getBorderTopColor(...) end
---@return any
function UIWidget:getBorderRightColor(...) end
---@return any
function UIWidget:getBorderBottomColor(...) end
---@return any
function UIWidget:getBorderLeftColor(...) end
---@return any
function UIWidget:getBorderTopWidth(...) end
---@return any
function UIWidget:getBorderRightWidth(...) end
---@return any
function UIWidget:getBorderBottomWidth(...) end
---@return any
function UIWidget:getBorderLeftWidth(...) end
---@return any
function UIWidget:getMarginTop(...) end
---@return any
function UIWidget:getMarginRight(...) end
---@return any
function UIWidget:getMarginBottom(...) end
---@return any
function UIWidget:getMarginLeft(...) end
---@return any
function UIWidget:getPaddingTop(...) end
---@return any
function UIWidget:getPaddingRight(...) end
---@return any
function UIWidget:getPaddingBottom(...) end
---@return any
function UIWidget:getPaddingLeft(...) end
---@return any
function UIWidget:getOpacity(...) end
---@return any
function UIWidget:getRotation(...) end
---@return any
function UIWidget:setQRCode(...) end
---@return any
function UIWidget:setImageSource(...) end
---@return any
function UIWidget:setImageSourceBase64(...) end
---@return any
function UIWidget:setImageClip(...) end
---@return any
function UIWidget:setImageOffsetX(...) end
---@return any
function UIWidget:setImageOffsetY(...) end
---@return any
function UIWidget:setImageOffset(...) end
---@return any
function UIWidget:setImageWidth(...) end
---@return any
function UIWidget:setImageHeight(...) end
---@return any
function UIWidget:setImageSize(...) end
---@return any
function UIWidget:setImageRect(...) end
---@return any
function UIWidget:setImageColor(...) end
---@return any
function UIWidget:setImageFixedRatio(...) end
---@return any
function UIWidget:setImageRepeated(...) end
---@return any
function UIWidget:setImageSmooth(...) end
---@return any
function UIWidget:setImageAutoResize(...) end
---@return any
function UIWidget:setImageBorderTop(...) end
---@return any
function UIWidget:setImageBorderRight(...) end
---@return any
function UIWidget:setImageBorderBottom(...) end
---@return any
function UIWidget:setImageBorderLeft(...) end
---@return any
function UIWidget:setImageBorder(...) end
---@return any
function UIWidget:getImageClip(...) end
---@return any
function UIWidget:getImageOffsetX(...) end
---@return any
function UIWidget:getImageOffsetY(...) end
---@return any
function UIWidget:getImageOffset(...) end
---@return any
function UIWidget:getImageWidth(...) end
---@return any
function UIWidget:getImageHeight(...) end
---@return any
function UIWidget:getImageSize(...) end
---@return any
function UIWidget:getImageRect(...) end
---@return any
function UIWidget:getImageColor(...) end
---@return any
function UIWidget:isImageFixedRatio(...) end
---@return any
function UIWidget:isImageSmooth(...) end
---@return any
function UIWidget:isImageAutoResize(...) end
---@return any
function UIWidget:getImageBorderTop(...) end
---@return any
function UIWidget:getImageBorderRight(...) end
---@return any
function UIWidget:getImageBorderBottom(...) end
---@return any
function UIWidget:getImageBorderLeft(...) end
---@return any
function UIWidget:getImageTextureWidth(...) end
---@return any
function UIWidget:getImageTextureHeight(...) end
---@return any
function UIWidget:resizeToText(...) end
---@return any
function UIWidget:clearText(...) end
---@return any
function UIWidget:setText(...) end
---@return any
function UIWidget:setColoredText(...) end
---@return any
function UIWidget:setTextAlign(...) end
---@return any
function UIWidget:setTextOffset(...) end
---@return any
function UIWidget:setTextWrap(...) end
---@return any
function UIWidget:setTextAutoResize(...) end
---@return any
function UIWidget:setTextVerticalAutoResize(...) end
---@return any
function UIWidget:setTextHorizontalAutoResize(...) end
---@return any
function UIWidget:setFont(...) end
---@return any
function UIWidget:getText(...) end
---@return any
function UIWidget:getDrawText(...) end
---@return any
function UIWidget:getTextAlign(...) end
---@return any
function UIWidget:getTextOffset(...) end
---@return any
function UIWidget:getTextWrap(...) end
---@return any
function UIWidget:getFont(...) end
---@return any
function UIWidget:getTextSize(...) end
---@return any
function UIWidget:getUseCount(...) end
---@return any
function UIWidget:setShadow(...) end
---@return any
function UIWidget:setCursor(...) end
---@return any
function UIWidget:setChangeCursorImage(...) end

---@class UILayout
UILayout = {}
---@return any
function UILayout:update(...) end
---@return any
function UILayout:updateLater(...) end
---@return any
function UILayout:applyStyle(...) end
---@return any
function UILayout:addWidget(...) end
---@return any
function UILayout:removeWidget(...) end
---@return any
function UILayout:disableUpdates(...) end
---@return any
function UILayout:enableUpdates(...) end
---@return any
function UILayout:setParent(...) end
---@return any
function UILayout:getParentWidget(...) end
---@return any
function UILayout:isUpdateDisabled(...) end
---@return any
function UILayout:isUpdating(...) end
---@return any
function UILayout:isUIAnchorLayout(...) end
---@return any
function UILayout:isUIBoxLayout(...) end
---@return any
function UILayout:isUIHorizontalLayout(...) end
---@return any
function UILayout:isUIVerticalLayout(...) end
---@return any
function UILayout:isUIGridLayout(...) end

---@class UIBoxLayout
UIBoxLayout = {}
---@return any
function UIBoxLayout:setSpacing(...) end
---@return any
function UIBoxLayout:setFitChildren(...) end

---@class UIVerticalLayout
UIVerticalLayout = {}
---@return any
function UIVerticalLayout:create(...) end
---@return any
function UIVerticalLayout:setAlignBottom(...) end
---@return any
function UIVerticalLayout:isAlignBottom(...) end

---@class UIHorizontalLayout
UIHorizontalLayout = {}
---@return any
function UIHorizontalLayout:create(...) end
---@return any
function UIHorizontalLayout:setAlignRight(...) end

---@class UIGridLayout
UIGridLayout = {}
---@return any
function UIGridLayout:create(...) end
---@return any
function UIGridLayout:setCellSize(...) end
---@return any
function UIGridLayout:setCellWidth(...) end
---@return any
function UIGridLayout:setCellHeight(...) end
---@return any
function UIGridLayout:setCellSpacing(...) end
---@return any
function UIGridLayout:setFlow(...) end
---@return any
function UIGridLayout:setNumColumns(...) end
---@return any
function UIGridLayout:setNumLines(...) end
---@return any
function UIGridLayout:getNumColumns(...) end
---@return any
function UIGridLayout:getNumLines(...) end
---@return any
function UIGridLayout:getCellSize(...) end
---@return any
function UIGridLayout:getCellSpacing(...) end
---@return any
function UIGridLayout:isUIGridLayout(...) end

---@class UIAnchorLayout
UIAnchorLayout = {}
---@return any
function UIAnchorLayout:create(...) end
---@return any
function UIAnchorLayout:removeAnchors(...) end
---@return any
function UIAnchorLayout:centerIn(...) end
---@return any
function UIAnchorLayout:fill(...) end

---@class UITextEdit
UITextEdit = {}
---@return any
function UITextEdit:create(...) end
---@return any
function UITextEdit:setCursorPos(...) end
---@return any
function UITextEdit:setSelection(...) end
---@return any
function UITextEdit:setCursorVisible(...) end
---@return any
function UITextEdit:setTextHidden(...) end
---@return any
function UITextEdit:setValidCharacters(...) end
---@return any
function UITextEdit:setShiftNavigation(...) end
---@return any
function UITextEdit:setMultiline(...) end
---@return any
function UITextEdit:setEditable(...) end
---@return any
function UITextEdit:setSelectable(...) end
---@return any
function UITextEdit:setSelectionColor(...) end
---@return any
function UITextEdit:setSelectionBackgroundColor(...) end
---@return any
function UITextEdit:setMaxLength(...) end
---@return any
function UITextEdit:setTextVirtualOffset(...) end
---@return any
function UITextEdit:getTextVirtualOffset(...) end
---@return any
function UITextEdit:getTextVirtualSize(...) end
---@return any
function UITextEdit:getTextTotalSize(...) end
---@return any
function UITextEdit:moveCursorHorizontally(...) end
---@return any
function UITextEdit:moveCursorVertically(...) end
---@return any
function UITextEdit:appendText(...) end
---@return any
function UITextEdit:wrapText(...) end
---@return any
function UITextEdit:removeCharacter(...) end
---@return any
function UITextEdit:blinkCursor(...) end
---@return any
function UITextEdit:del(...) end
---@return any
function UITextEdit:paste(...) end
---@return any
function UITextEdit:copy(...) end
---@return any
function UITextEdit:cut(...) end
---@return any
function UITextEdit:selectAll(...) end
---@return any
function UITextEdit:clearSelection(...) end
---@return any
function UITextEdit:getDisplayedText(...) end
---@return any
function UITextEdit:getSelection(...) end
---@return any
function UITextEdit:getTextPos(...) end
---@return any
function UITextEdit:getCursorPos(...) end
---@return any
function UITextEdit:getMaxLength(...) end
---@return any
function UITextEdit:getSelectionStart(...) end
---@return any
function UITextEdit:getSelectionEnd(...) end
---@return any
function UITextEdit:getSelectionColor(...) end
---@return any
function UITextEdit:getSelectionBackgroundColor(...) end
---@return any
function UITextEdit:hasSelection(...) end
---@return any
function UITextEdit:isEditable(...) end
---@return any
function UITextEdit:isSelectable(...) end
---@return any
function UITextEdit:isCursorVisible(...) end
---@return any
function UITextEdit:isChangingCursorImage(...) end
---@return any
function UITextEdit:isTextHidden(...) end
---@return any
function UITextEdit:isShiftNavigation(...) end
---@return any
function UITextEdit:isMultiline(...) end
---@return any
function UITextEdit:setPlaceholder(...) end
---@return any
function UITextEdit:setPlaceholderColor(...) end
---@return any
function UITextEdit:setPlaceholderAlign(...) end
---@return any
function UITextEdit:setPlaceholderFont(...) end

---@class PainterShaderProgram
PainterShaderProgram = {}
---@return any
function PainterShaderProgram:addMultiTexture(...) end

---@class Server
Server = {}
---@return any
function Server:create(...) end
---@return any
function Server:close(...) end
---@return any
function Server:isOpen(...) end
---@return any
function Server:acceptNext(...) end

---@class Connection
Connection = {}
---@return any
function Connection:getIp(...) end

---@class Protocol
Protocol = {}
---@return any
function Protocol:create(...) end
---@return any
function Protocol:connect(...) end
---@return any
function Protocol:disconnect(...) end
---@return any
function Protocol:isConnected(...) end
---@return any
function Protocol:isConnecting(...) end
---@return any
function Protocol:getConnection(...) end
---@return any
function Protocol:setConnection(...) end
---@return any
function Protocol:send(...) end
---@return any
function Protocol:recv(...) end
---@return any
function Protocol:setXteaKey(...) end
---@return any
function Protocol:getXteaKey(...) end
---@return any
function Protocol:generateXteaKey(...) end
---@return any
function Protocol:enableXteaEncryption(...) end
---@return any
function Protocol:enableChecksum(...) end
---@return any
function Protocol:enableBigPackets(...) end

---@class InputMessage
InputMessage = {}
---@return any
function InputMessage:create(...) end
---@return any
function InputMessage:setBuffer(...) end
---@return any
function InputMessage:getBuffer(...) end
---@return any
function InputMessage:skipBytes(...) end
---@return any
function InputMessage:getU8(...) end
---@return any
function InputMessage:getU16(...) end
---@return any
function InputMessage:getU32(...) end
---@return any
function InputMessage:getU64(...) end
---@return any
function InputMessage:getString(...) end
---@return any
function InputMessage:peekU8(...) end
---@return any
function InputMessage:peekU16(...) end
---@return any
function InputMessage:peekU32(...) end
---@return any
function InputMessage:peekU64(...) end
---@return any
function InputMessage:decryptRsa(...) end
---@return any
function InputMessage:getReadSize(...) end
---@return any
function InputMessage:getUnreadSize(...) end
---@return any
function InputMessage:getMessageSize(...) end
---@return any
function InputMessage:eof(...) end

---@class OutputMessage
OutputMessage = {}
---@return any
function OutputMessage:create(...) end
---@return any
function OutputMessage:setBuffer(...) end
---@return any
function OutputMessage:getBuffer(...) end
---@return any
function OutputMessage:reset(...) end
---@return any
function OutputMessage:addU8(...) end
---@return any
function OutputMessage:addU16(...) end
---@return any
function OutputMessage:addU32(...) end
---@return any
function OutputMessage:addU64(...) end
---@return any
function OutputMessage:addString(...) end
---@return any
function OutputMessage:addPaddingBytes(...) end
---@return any
function OutputMessage:encryptRsa(...) end
---@return any
function OutputMessage:getMessageSize(...) end
---@return any
function OutputMessage:setMessageSize(...) end
---@return any
function OutputMessage:getWritePos(...) end
---@return any
function OutputMessage:setWritePos(...) end

---@class SoundChannel
SoundChannel = {}
---@return any
function SoundChannel:play(...) end
---@return any
function SoundChannel:stop(...) end
---@return any
function SoundChannel:enqueue(...) end
---@return any
function SoundChannel:enable(...) end
---@return any
function SoundChannel:disable(...) end
---@return any
function SoundChannel:setGain(...) end
---@return any
function SoundChannel:getGain(...) end
---@return any
function SoundChannel:setEnabled(...) end
---@return any
function SoundChannel:isEnabled(...) end
---@return any
function SoundChannel:getId(...) end

---@class Player : Creature
Player = {}

---@class Npc : Creature
Npc = {}

---@class Monster : Creature
Monster = {}

-- bot sandbox degerleri
---@type table
UI = {}
---@type table
NPC = {}
---@type table
Config = {}
---@type table
BotServer = {}
---@type table
CaveBot = {}
---@type table
TargetBot = {}
---@type table
vBot = {}
---@type table
storage = {}
---@type table
modules = {}
---@type table
json = {}
---@type table
base64 = {}
---@type table
HTTP = {}
---@type any
North = nil
---@type any
East = nil
---@type any
South = nil
---@type any
West = nil
---@type any
NorthEast = nil
---@type any
SouthEast = nil
---@type any
SouthWest = nil
---@type any
NorthWest = nil
---@type any
InventorySlotOther = nil
---@type any
InventorySlotHead = nil
---@type any
InventorySlotNeck = nil
---@type any
InventorySlotBack = nil
---@type any
InventorySlotBody = nil
---@type any
InventorySlotRight = nil
---@type any
InventorySlotLeft = nil
---@type any
InventorySlotLeg = nil
---@type any
InventorySlotFeet = nil
---@type any
InventorySlotFinger = nil
---@type any
InventorySlotAmmo = nil
---@type any
InventorySlotPurse = nil
---@type any
InventorySlotFirst = nil
---@type any
InventorySlotLast = nil
---@type any
configDir = nil
---@type any
tabs = nil
---@type any
mainTab = nil
---@type any
panel = nil
---@type any
saveConfig = nil
---@type any
reload = nil
---@type any
print = nil
---@type any
bit32 = nil
---@type any
bit = nil
---@type any
pairs = nil
---@type any
ipairs = nil
---@type any
tostring = nil
---@type any
math = nil
---@type any
table = nil
---@type any
setmetatable = nil
---@type any
string = nil
---@type any
tonumber = nil
---@type any
type = nil
---@type any
pcall = nil
---@type any
os = nil
---@type any
loadstring = nil
---@type any
assert = nil
---@type any
gcinfo = nil
---@type any
tr = nil
---@type any
regexMatch = nil
---@type any
isMobile = nil
---@type any
getVersion = nil
---@type any
g_resources = nil
---@type any
g_game = nil
---@type any
g_map = nil
---@type any
g_ui = nil
---@type any
g_sounds = nil
---@type any
g_window = nil
---@type any
g_mouse = nil
---@type any
g_keyboard = nil
---@type any
g_things = nil
---@type any
g_settings = nil
---@type any
g_platform = nil
---@type any
Item = nil
---@type any
Creature = nil
---@type any
ThingType = nil
---@type any
Effect = nil
---@type any
Missile = nil
---@type any
Player = nil
---@type any
Monster = nil
---@type any
StaticText = nil
---@type any
OutputMessage = nil
---@type any
warning = nil
---@type any
now = nil
---@type any
time = nil
---@type any
player = nil
---@type any
Panels = nil
---@type any
getMapPanel = nil
---@type any
findEveryPath = nil
---@type any
translateEveryPathToPath = nil
---@type any
getPath = nil
---@type any
changeOutfit = nil
---@type any
getChannel = nil
---@type any
say = nil
---@type any
talk = nil
---@type any
sayChannel = nil
---@type any
sayPrivate = nil
---@type any
sayNpc = nil
---@type any
sayNPC = nil
---@type any
talkNPC = nil
---@type any
lastSpell = nil
---@type any
useWith = nil
---@type any
lastRuneUse = nil
---@type any
userune = nil
---@type any
attack = nil
---@type any
cancelAttack = nil
---@type any
follow = nil
---@type any
cancelFollow = nil
---@type any
cancelAttackAndFollow = nil
---@type any
logout = nil
---@type any
safeLogout = nil
---@type any
ping = nil
---@type any
SlotOther = nil
---@type any
SlotHead = nil
---@type any
SlotNeck = nil
---@type any
SlotBack = nil
---@type any
SlotBody = nil
---@type any
SlotRight = nil
---@type any
SlotLeft = nil
---@type any
SlotLeg = nil
---@type any
SlotFeet = nil
---@type any
SlotFinger = nil
---@type any
SlotAmmo = nil
---@type any
SlotPurse = nil
---@type any
getSlot = nil
---@type any
screenshot = nil
---@type any
getTab = nil
---@type integer
now = 0
---@type LocalPlayer
player = nil
---@type string
configDir = ''

-- bot sandbox fonksiyonlari (game_bot/functions, vBot vlib)
---@param callbackType? any
---@param callback? any
---@return any
function callback(callbackType, callback) end
---@param callback? any
---@return any
function onKeyDown(callback) end
---@param callback? any
---@return any
function onKeyPress(callback) end
---@param callback? any
---@return any
function onKeyUp(callback) end
---@param callback? any
---@return any
function onTalk(callback) end
---@param callback? any
---@return any
function onTextMessage(callback) end
---@param callback? any
---@return any
function onLoginAdvice(callback) end
---@param callback? any
---@return any
function onAddThing(callback) end
---@param callback? any
---@return any
function onRemoveThing(callback) end
---@param callback? any
---@return any
function onCreatureAppear(callback) end
---@param callback? any
---@return any
function onCreatureDisappear(callback) end
---@param callback? any
---@return any
function onCreaturePositionChange(callback) end
---@param callback? any
---@return any
function onCreatureHealthPercentChange(callback) end
---@param callback? any
---@return any
function onUse(callback) end
---@param callback? any
---@return any
function onUseWith(callback) end
---@param callback? any
---@return any
function onContainerOpen(callback) end
---@param callback? any
---@return any
function onContainerClose(callback) end
---@param callback? any
---@return any
function onContainerUpdateItem(callback) end
---@param callback? any
---@return any
function onMissle(callback) end
---@param callback? any
---@return any
function onAnimatedText(callback) end
---@param callback? any
---@return any
function onStaticText(callback) end
---@param callback? any
---@return any
function onChannelList(callback) end
---@param callback? any
---@return any
function onOpenChannel(callback) end
---@param callback? any
---@return any
function onCloseChannel(callback) end
---@param callback? any
---@return any
function onChannelEvent(callback) end
---@param callback? any
---@return any
function onTurn(callback) end
---@param callback? any
---@return any
function onWalk(callback) end
---@param callback? any
---@return any
function onImbuementWindow(callback) end
---@param callback? any
---@return any
function onModalDialog(callback) end
---@param callback? any
---@return any
function onAttackingCreatureChange(callback) end
---@param callback? any
---@return any
function onManaChange(callback) end
---@param callback? any
---@return any
function onAddItem(callback) end
---@param callback? any
---@return any
function onRemoveItem(callback) end
---@param callback? any
---@return any
function onStatesChange(callback) end
---@param callback? any
---@return any
function onGameEditText(callback) end
---@param callback? any
---@return any
function onSpellCooldown(callback) end
---@param callback? any
---@return any
function onGroupSpellCooldown(callback) end
---@param callback? any
---@return any
function onInventoryChange(callback) end
---@param name? any
---@param callback? any
---@return any
function listen(name, callback) end
---@param callback? any
---@return any
function onPlayerPositionChange(callback) end
---@param callback? any
---@return any
function onPlayerHealthChange(callback) end
---@param callback? any
---@return any
function onPlayerInventoryChange(callback) end
---@param dir? any
---@return any
function Config.exist(dir) end
---@param dir? any
---@return any
function Config.create(dir) end
---@param dir? any
---@return any
function Config.list(dir) end
---@param data? any
---@return any
function Config.parse(data) end
---@param dir? any
---@param name? any
---@return any
function Config.load(dir, name) end
---@param dir? any
---@param name? any
---@return any
function Config.loadRaw(dir, name) end
---@param dir? any
---@param name? any
---@param value? any
---@param forcedExtension? any
---@return any
function Config.save(dir, name, value, forcedExtension) end
---@param dir? any
---@param name? any
---@return any
function Config.remove(dir, name) end
---@param dir? any
---@param widget? any
---@param configExtension? any
---@param callback? any
---@return any
function Config.setup(dir, widget, configExtension, callback) end
---@param str? any
---@return any
function load(str) end
---@param file? any
---@return any
function dofile(file) end
---@param p1? any
---@param p2? any
---@return any
function getDistanceBetween(p1, p2) end
---@param text? any
---@return any
function info(text) end
---@param text? any
---@return any
function warn(text) end
---@param text? any
---@return any
function error(text) end
---@param id? any
---@param options? any
---@param callback? any
---@return any
function addIcon(id, options, callback) end
---@param timeout? any
---@param name? any
---@param hotkey? any
---@param callback? any
---@param parent? any
---@return any
function macro(timeout, name, hotkey, callback, parent) end
---@param keys? any
---@param name? any
---@param callback? any
---@param parent? any
---@param single? any
---@return any
function hotkey(keys, name, callback, parent, single) end
---@param keys? any
---@param name? any
---@param callback? any
---@param parent? any
---@return any
function singlehotkey(keys, name, callback, parent) end
---@param timeout? any
---@param callback? any
---@return any
function schedule(timeout, callback) end
---@param duration? any
---@return any
function delay(duration) end
---@return any
function getMapView() end
---@return any
function zoomIn() end
---@return any
function zoomOut() end
---@param param1? any
---@param param2? any
---@return any
function getSpectators(param1, param2) end
---@param id? any
---@param multifloor? any
---@return any
function getCreatureById(id, multifloor) end
---@param name? any
---@param multifloor? any
---@return any
function getCreatureByName(name, multifloor) end
---@param name? any
---@param multifloor? any
---@return any
function getPlayerByName(name, multifloor) end
---@param start? any
---@param maxDist? any
---@param params? any
---@return any
function findAllPaths(start, maxDist, params) end
---@param paths? any
---@param destPos? any
---@return any
function translateAllPathsToPath(paths, destPos) end
---@param startPos? any
---@param destPos? any
---@param maxDist? any
---@param params? any
---@return any
function findPath(startPos, destPos, maxDist, params) end
---@param destination? any
---@param maxDist? any
---@param params? any
---@return any
function autoWalk(destination, maxDist, params) end
---@return any
function getTileUnderCursor() end
---@param pos? any
---@param distance? any
---@return any
function canShoot(pos, distance) end
---@param creature? any
---@return any
function isTrapped(creature) end
---@param text? any
---@return any
function NPC.talk(text) end
---@return any
function NPC.isTrading() end
---@return any
function NPC.getSellItems() end
---@return any
function NPC.getBuyItems() end
---@param item? any
---@return any
function NPC.getSellQuantity(item) end
---@param item? any
---@return any
function NPC.canTradeItem(item) end
---@param item? any
---@param count? any
---@param ignoreEquipped? any
---@return any
function NPC.sell(item, count, ignoreEquipped) end
---@param item? any
---@param count? any
---@param ignoreCapacity? any
---@param withBackpack? any
---@return any
function NPC.buy(item, count, ignoreCapacity, withBackpack) end
---@return any
function NPC.sellAll() end
---@return any
function NPC.closeTrade() end
---@return any
function name() end
---@return any
function hp() end
---@return any
function mana() end
---@return any
function hppercent() end
---@return any
function manapercent() end
---@return any
function maxhp() end
---@return any
function maxmana() end
---@return any
function hpmax() end
---@return any
function manamax() end
---@return any
function cap() end
---@return any
function freecap() end
---@return any
function maxcap() end
---@return any
function capmax() end
---@return any
function exp() end
---@return any
function lvl() end
---@return any
function level() end
---@return any
function mlev() end
---@return any
function magic() end
---@return any
function mlevel() end
---@return any
function soul() end
---@return any
function stamina() end
---@return any
function voc() end
---@return any
function vocation() end
---@return any
function bless() end
---@return any
function blesses() end
---@return any
function blessings() end
---@return any
function pos() end
---@return any
function posx() end
---@return any
function posy() end
---@return any
function posz() end
---@return any
function direction() end
---@return any
function speed() end
---@return any
function skull() end
---@return any
function outfit() end
---@param outfit? any
---@return any
function setOutfit(outfit) end
---@param value? any
---@return any
function setSpeed(value) end
---@param dir? any
---@return any
function walk(dir) end
---@param dir? any
---@return any
function turn(dir) end
---@return any
function getChannels() end
---@param name? any
---@return any
function getChannelId(name) end
---@param text? any
---@return any
function yell(text) end
---@param channel? any
---@param text? any
---@return any
function talkChannel(channel, text) end
---@param receiver? any
---@param text? any
---@return any
function talkPrivate(receiver, text) end
---@param text? any
---@return any
function talkNpc(text) end
---@param text? any
---@param lastSpellTimeout? any
---@return any
function saySpell(text, lastSpellTimeout) end
---@return any
function setSpellTimeout() end
---@param thing? any
---@param subtype? any
---@return any
function use(thing, subtype) end
---@param thing? any
---@param target? any
---@param subtype? any
---@return any
function usewith(thing, target, subtype) end
---@param itemid? any
---@param target? any
---@param lastSpellTimeout? any
---@return any
function useRune(itemid, target, lastSpellTimeout) end
---@param itemId? any
---@param subType? any
---@return any
function findItem(itemId, subType) end
---@param condition? any
---@return any
function hasCondition(condition) end
---@return any
function isPoisioned() end
---@return any
function isBurning() end
---@return any
function isEnergized() end
---@return any
function isDrunk() end
---@return any
function hasManaShield() end
---@return any
function isParalyzed() end
---@return any
function hasHaste() end
---@return any
function hasSwords() end
---@return any
function isInFight() end
---@return any
function canLogout() end
---@return any
function isDrowning() end
---@return any
function isFreezing() end
---@return any
function isDazzled() end
---@return any
function isCursed() end
---@return any
function hasPartyBuff() end
---@return any
function hasPzLock() end
---@return any
function hasPzBlock() end
---@return any
function isPzLocked() end
---@return any
function isPzBlocked() end
---@return any
function isInProtectionZone() end
---@return any
function hasPz() end
---@return any
function isInPz() end
---@return any
function isBleeding() end
---@return any
function isHungry() end
---@param slot? any
---@return any
function getInventoryItem(slot) end
---@return any
function getHead() end
---@return any
function getNeck() end
---@return any
function getBack() end
---@return any
function getBody() end
---@return any
function getRight() end
---@return any
function getLeft() end
---@return any
function getLeg() end
---@return any
function getFeet() end
---@return any
function getFinger() end
---@return any
function getAmmo() end
---@return any
function getPurse() end
---@return any
function getContainers() end
---@param index? any
---@return any
function getContainer(index) end
---@param item? any
---@param slot? any
---@param count? any
---@return any
function moveToSlot(item, slot, count) end
---@param path? any
---@param onLoadCallback? any
---@return any
function loadScript(path, onLoadCallback) end
---@param url? any
---@param onLoadCallback? any
---@return any
function loadRemoteScript(url, onLoadCallback) end
---@param name? any
---@param channel? any
---@return any
function BotServer.init(name, channel) end
---@return any
function BotServer.terminate() end
---@param topic? any
---@param callback? any
---@return any
function BotServer.listen(topic, callback) end
---@param topic? any
---@param message? any
---@return any
function BotServer.send(topic, message) end
---@return any
function getSoundChannel() end
---@param file? any
---@return any
function playSound(file) end
---@return any
function stopSound() end
---@return any
function playAlarm() end
---@return any
function test() end
---@param data? any
---@param indent? any
---@return any
function encode(data, indent) end
---@param text? any
---@return any
function decode(text) end
---@param title? any
---@param message? any
---@param buttons? any
---@param onEnterCallback? any
---@param onEscapeCallback? any
---@return any
function displayGeneralBox(title, message, buttons, onEnterCallback, onEscapeCallback) end
---@param filename? any
---@return any
function doScreenshot(filename) end
---@param name? any
---@param parent? any
---@return any
function UI.createWidget(name, parent) end
---@param name? any
---@param parent? any
---@return any
function UI.createMiniWindow(name, parent) end
---@param name? any
---@return any
function UI.createWindow(name) end
---@param text? any
---@param callback? any
---@param parent? any
---@return any
function UI.Button(text, callback, parent) end
---@param parent? any
---@return any
function UI.Config(parent) end
---@param callback? any
---@param unique? any
---@param parent? any
---@param widget? any
---@return any
function UI.Container(callback, unique, parent, widget) end
---@param params? any
---@param callback? any
---@param parent? any
---@return any
function UI.DualScrollPanel(params, callback, parent) end
---@param params? any
---@param callback? any
---@param parent? any
---@return any
function UI.DualScrollItemPanel(params, callback, parent) end
---@param text? any
---@param parent? any
---@return any
function UI.Label(text, parent) end
---@param parent? any
---@return any
function UI.Separator(parent) end
---@param text? any
---@param callback? any
---@param parent? any
---@return any
function UI.TextEdit(text, callback, parent) end
---@param params? any
---@param callback? any
---@param parent? any
---@return any
function UI.TwoItemsAndSlotPanel(params, callback, parent) end
---@param left? any
---@param right? any
---@param params? any
---@param parent? any
---@return any
function UI.DualLabel(left, right, params, parent) end
---@param params? any
---@param callback? any
---@param parent? any
---@return any
function UI.LabelAndTextEdit(params, callback, parent) end
---@param params? any
---@param callbackSwitch? any
---@param callbackButton? any
---@param callback? any
---@param parent? any
---@return any
function UI.SwitchAndButton(params, callbackSwitch, callbackButton, callback, parent) end
---@param name? any
---@param parent? any
---@return any
function createWidget(name, parent) end
---@param otml? any
---@param parent? any
---@return any
function setupUI(otml, parent) end
---@param otml? any
---@return any
function importStyle(otml) end
---@param name? any
---@return any
function addTab(name) end
---@param name? any
---@return any
function setDefaultTab(name) end
---@param id? any
---@param text? any
---@param onClickCallback? any
---@param parent? any
---@return any
function addSwitch(id, text, onClickCallback, parent) end
---@param id? any
---@param text? any
---@param onClickCallback? any
---@param parent? any
---@return any
function addButton(id, text, onClickCallback, parent) end
---@param id? any
---@param text? any
---@param parent? any
---@return any
function addLabel(id, text, parent) end
---@param id? any
---@param text? any
---@param onTextChangeCallback? any
---@param parent? any
---@return any
function addTextEdit(id, text, onTextChangeCallback, parent) end
---@param id? any
---@param parent? any
---@return any
function addSeparator(id, parent) end
---@param name? any
---@param keys? any
---@param parent? any
---@return any
function _addMacroSwitch(name, keys, parent) end
---@param name? any
---@param keys? any
---@param parent? any
---@return any
function _addHotkeySwitch(name, keys, parent) end
---@param text? any
---@param options? any
---@param callback? any
---@return any
function UI.EditorWindow(text, options, callback) end
---@param text? any
---@param options? any
---@param callback? any
---@return any
function UI.SinglelineEditorWindow(text, options, callback) end
---@param text? any
---@param options? any
---@param callback? any
---@return any
function UI.MultilineEditorWindow(text, options, callback) end
---@param title? any
---@param question? any
---@param callback? any
---@return any
function UI.ConfirmationWindow(title, question, callback) end
---@param text? any
---@return any
function logInfo(text) end
---@return any
function standTime() end
---@param charName? any
---@return any
function relogOnCharacter(charName) end
---@param text? any
---@return any
function castSpell(text) end
---@return any
function burstDamageValue() end
---@param text? any
---@return any
function whiteInfoMessage(text) end
---@param text? any
---@param logInConsole? any
---@return any
function statusMessage(text, logInConsole) end
---@param text? any
---@return any
function broadcastMessage(text) end
---@param text? any
---@param delay? any
---@return any
function scheduleNpcSay(text, delay) end
---@param text? any
---@return any
function getFirstNumberInText(text) end
---@param id? any
---@param p1? any
---@param p2? any
---@param p3? any
---@return any
function isOnTile(id, p1, p2, p3) end
---@param x? any
---@param y? any
---@param z? any
---@return any
function getPos(x, y, z) end
---@return any
function openPurse() end
---@param c? any
---@return any
function containerIsFull(c) end
---@param idOrObject? any
---@return any
function dropItem(idOrObject) end
---@return any
function isBuffed() end
---@param t? any
---@return any
function reindexTable(t) end
---@return any
function killsToRs() end
---@param text? any
---@param delay? any
---@return any
function cast(text, delay) end
---@param spell? any
---@param ignoreRL? any
---@param ignoreCd? any
---@return any
function canCast(spell, ignoreRL, ignoreCd) end
---@param spell? any
---@return any
function getSpellData(spell) end
---@param text? any
---@return any
function getSpellCoolDown(text) end
---@param String? any
---@param Start? any
---@return any
function string.starts(String, Start) end
---@param c? any
---@return any
function isFriend(c) end
---@param c? any
---@return any
function isEnemy(c) end
---@return any
function getPlayerDistribution() end
---@return any
function getFriends() end
---@return any
function getNeutrals() end
---@return any
function getEnemies() end
---@param expr? any
---@return any
function isAttSpell(expr) end
---@param id? any
---@return any
function getActiveItemId(id) end
---@param id? any
---@return any
function getInactiveItemId(id) end
---@param pos? any
---@param range? any
---@return any
function getMonstersInRange(pos, range) end
---@param coords? any
---@return any
function distanceFromPlayer(coords) end
---@param range? any
---@param multifloor? any
---@return any
function getMonsters(range, multifloor) end
---@param range? any
---@param multifloor? any
---@return any
function getPlayers(range, multifloor) end
---@param range? any
---@return any
function isBlackListedPlayerInRange(range) end
---@param range? any
---@param multifloor? any
---@param padding? any
---@return any
function isSafe(range, multifloor, padding) end
---@param range? any
---@param multifloor? any
---@return any
function getAllPlayers(range, multifloor) end
---@param range? any
---@param multifloor? any
---@return any
function getNpcs(range, multifloor) end
---@param id? any
---@return any
function itemAmount(id) end
---@param a? any
---@param b? any
---@return any
function useOnInvertoryItem(a, b) end
---@param pos? any
---@return any
function getNearTiles(pos) end
---@param id? any
---@return any
function useGroundItem(id) end
---@param id? any
---@return any
function reachGroundItem(id) end
---@param id? any
---@return any
function findItemOnGround(id) end
---@param a? any
---@param b? any
---@return any
function useOnGroundItem(a, b) end
---@return any
function target() end
---@return any
function getTarget() end
---@param dist? any
---@return any
function targetPos(dist) end
---@return any
function reopenPurse() end
---@param param1? any
---@param param2? any
---@param param3? any
---@return any
function getCreaturesInArea(param1, param2, param3) end
---@param pattern? any
---@param specType? any
---@param maxDist? any
---@param safe? any
---@return any
function getBestTileByPatern(pattern, specType, maxDist, safe) end
---@param name? any
---@param notFull? any
---@return any
function getContainerByName(name, notFull) end
---@param id? any
---@param notFull? any
---@return any
function getContainerByItem(id, notFull) end
