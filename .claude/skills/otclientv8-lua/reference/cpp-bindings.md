# OTClientV8 C++ → Lua bindings (otcv8-dev/src, auto-extracted)
Use `obj:method()` for class members, `g_x.method()` for singletons.

**g_things**: loadDat saveDat dumpTextures replaceTextures loadOtb loadXml loadOtml isDatLoaded isOtbLoaded getDatSignature getContentRevision getThingType getItemType getThingTypes findItemTypeByClientId findItemTypeByName findItemTypesByName findItemTypesByString findItemTypeByCategory findThingTypeByAttr getMarketCategories

**g_houses**: clear load save getHouse getHouseByName addHouse removeHouse getHouseList filterHouses sort

**g_towns**: getTown getTownByName addTown removeTown getTowns sort

**g_sprites**: loadSpr saveSpr saveSpr64 dumpSprites encryptSprites unload isLoaded getSprSignature getSpritesCount

**g_map**: isLookPossible isCovered isCompletelyCovered addThing getThing removeThingByPos removeThing colorizeThing removeThingColor clean cleanTile cleanTexts getTile getOrCreateTile getTiles setCentralPosition getCentralPosition getCreatureById removeCreatureById getSpectators getSpectatorsInRange getSpectatorsInRangeEx getSpectatorsByPattern findPath loadOtbm saveOtbm loadOtcm saveOtcm getHouseFile setHouseFile getSpawnFile setSpawnFile createTile setWidth setHeight getSize setDescription getDescriptions clearDescriptions setShowZone setShowZones setZoneColor setZoneOpacity getZoneOpacity getZoneColor showZones showZone setForceShowAnimations isForcingAnimations isShowingAnimations setShowAnimations findItemsById getAwareRange findEveryPath getMinimapColor isPatchable isWalkable checkSightLine isSightClear

**g_minimap**: clean loadImage saveImage loadOtmm saveOtmm

**g_creatures**: getCreatures getCreatureByName getCreatureByLook getSpawn getSpawnForPlacePos addSpawn loadMonsters loadNpcs loadSingleCreature loadSpawns saveSpawns isLoaded isSpawnLoaded clear clearSpawns getSpawns deleteSpawn

**g_game**: loginWorld playRecord cancelLogin forceLogout safeLogout walk autoWalk turn stop look move moveRaw moveToParentContainer rotate wrap use useWith useInventoryItem useInventoryItemWith findItemInContainers open openParent close refreshContainer attack cancelAttack follow cancelFollow cancelAttackAndFollow talk talkChannel talkPrivate openPrivateChannel requestChannels joinChannel leaveChannel closeNpcChannel openOwnChannel inviteToOwnChannel excludeFromOwnChannel partyInvite partyJoin partyRevokeInvitation partyPassLeadership partyLeave partyShareExperience requestOutfit changeOutfit addVip removeVip editVip setChaseMode setFightMode setPVPMode setSafeFight getChaseMode getFightMode getPVPMode getUnjustifiedPoints getOpenPvpSituations isSafeFight inspectNpcTrade buyItem sellItem closeNpcTrade requestTrade inspectTrade acceptTrade rejectTrade openRuleViolation closeRuleViolation cancelRuleViolation reportBug reportRuleViolation debugReport editText editList requestQuestLog requestQuestLine equipItem equipItemId mount setOutfitExtensions requestItemInfo ping setPingDelay changeMapAwareRange canPerformGameAction canReportBugs checkBotProtection isOnline isLogging isDead isAttacking isFollowing isConnectionOk getPing getContainer getContainers getVips getAttackingCreature getFollowingCreature getServerBeat getLocalPlayer getProtocolGame getProtocolVersion setProtocolVersion getCustomProtocolVersion setCustomProtocolVersion getClientVersion setClientVersion setCustomOs getOs getCharacterName getWorldName getGMActions getFeature setFeature enableFeature disableFeature resetFeatures isGM answerModalDialog browseField seekInContainer getLastWalkDir buyStoreOffer requestTransactionHistory requestStoreOffers openStore transferCoins openTransactionHistory preyAction preyRequest applyImbuement clearImbuement closeImbuingWindow setTibiaCoins getTibiaCoins getTransferableTibiaCoins getMaxPreWalkingSteps setMaxPreWalkingSteps ignoreServerDirection showRealDirection enableTileThingLuaCallback isTileThingLuaCallbackEnabled getRecivedPacketsCount getRecivedPacketsSize

**g_healthBars**: addHealthBackground addManaBackground getHealthBarPath getManaBarPath getHealthBarOffset getManaBarOffset getHealthBarOffsetBar getManaBarOffsetBar getHealthBarHeight getManaBarHeight

**g_platform**: spawnProcess copyFile fileExists removeFile killProcess getProcessId isProcessRunning getTempPath openUrl openDir getCPUName getTotalSystemMemory getMemoryUsage getOSName getFileModificationTime getMacAddresses getUserName getDlls getProcesses getWindows

**g_app**: setName setCompactName setVersion isRunning isStopping getName getCompactName getVersion getBuildCompiler getBuildDate getBuildRevision getBuildCommit getBuildType getBuildArch getAuthor getOs getStartupOptions exit quick_exit isMobile restart restartArgs setMaxFps getMaxFps getFps getGraphicsFps getProcessingFps isOnInputEvent doScreenshot scaleDown scaleUp scale setSmooth doMapScreenshot

**g_crypt**: genUUID setMachineUUID getMachineUUID encrypt decrypt sha1Encode md5Encode crc32 rsaGenerateKey rsaSetPublicKey rsaSetPrivateKey rsaCheckKey rsaGetSize

**g_clock**: micros millis seconds realMillis realMicros

**g_configs**: getSettings get loadSettings load unload create

**g_logger**: log fireOldMessages setLogFile setOnLog debug info warning error fatal getLastLog

**g_stats**: types get clear clearAll getSlow clearSlow getSleepTime resetSleepTime getWidgetsInfo

**g_extras**: set get getDescription getAll

**g_atlas**: getStats

**g_modules**: discoverModules autoLoadModules discoverModule ensureModuleLoaded unloadModules reloadModules getModule getModules

**g_dispatcher**: addEvent scheduleEvent cycleEvent

**g_resources**: fileExists directoryExists getWorkDir getWriteDir getBinaryName listDirectoryFiles isFileType readFileContents writeFileContents guessFilePath makeDir deleteFile readCrashLog deleteCrashLog resolvePath isLoadedFromMemory isLoadedFromArchive listUpdateableFiles fileChecksum filesChecksums selfChecksum updateData updateExecutable createArchive decompressArchive setLayout getLayout

**g_adaptiveRenderer**: getLevel setLevel getDebugInfo

**g_window**: move resize show hide poll maximize minimize restoreMouseCursor showMouse hideMouse setTitle setMouseCursor setMinimumSize setFullscreen setVerticalSync setIcon setClipboardText getDisplaySize getClipboardText getPlatformType getDisplayWidth getDisplayHeight getUnmaximizedSize getSize getWidth getHeight getUnmaximizedPos getPosition getX getY getMousePosition getKeyboardModifiers isKeyPressed isMouseButtonPressed isVisible isFullscreen isMaximized hasFocus showTextEditor flash

**g_mouse**: loadCursors addCursor pushCursor popCursor isCursorChanged isPressed

**g_graphics**: getVendor getRenderer getVersion getExtensions

**g_textures**: preload clearCache reload

**g_shaders**: createShader createOutfitShader addTexture

**g_ui**: clearStyles importStyle importStyleFromString getStyle getStyleClass loadUI loadUIFromString displayUI createWidget createWidgetFromOTML getRootWidget getDraggingWidget getPressedWidget setDebugBoxesDrawing isDrawingDebugBoxes isMouseGrabbed isKeyboardGrabbed

**g_fonts**: clearFonts importFont fontExists setDefaultFont

**g_particles**: importParticle

**g_proxy**: addProxy removeProxy clear setMaxActiveProxies getProxies getProxiesDebugInfo getPing

**g_http**: get post download ws wsSend wsClose cancel setUserAgent

**g_sounds**: preload play getChannel stopAll enableAudio disableAudio setAudioEnabled isAudioEnabled

**ProtocolGame**: create login sendExtendedOpcode addPosition setMapDescription setFloorDescription setTileDescription getOutfit getThing getCreature getItem getPosition

**Container**: getItem getItems getItemsCount getSlotPosition getName getId getCapacity getContainerItem hasParent isClosed isUnlocked hasPages getSize getFirstIndex

**Thing**: setId setPosition getId getPosition getStackPriority getStackPos getAnimationPhases getTile setMarked isItem isMonster isNpc isCreature isEffect isMissile isPlayer isLocalPlayer isAnimatedText isStaticText isGround isGroundBorder isOnBottom isOnTop isContainer isForceUse isMultiUse isRotateable isNotMoveable isPickupable isIgnoreLook isStackable isHookSouth isTranslucent isFullGround isMarketable getMarketData isUsable isWrapable isUnwrapable isTopEffect isLyingCorpse getParentContainer hide show setHidden isHidden

**House**: create setId getId setName getName setTownId getTownId setTile getTile setEntry getEntry addDoor removeDoor removeDoorById setSize getSize setRent getRent

**Spawn**: create setRadius getRadius setCenterPos getCenterPos addCreature removeCreature getCreatures

**Town**: create setId setName setPos setTemplePos getId getName getPos getTemplePos

**CreatureType**: create setName setOutfit setSpawnTime getName getOutfit getSpawnTime cast

**Creature**: create getId getName setName setManaPercent getManaPercent setHealthPercent getHealthPercent getSpeed setSpeed getBaseSpeed setBaseSpeed getSkull getShield getEmblem setSkull setShield setEmblem getType getIcon setOutfit getOutfit setOutfitColor getDirection getWalkDirection getStepDuration getStepProgress getWalkTicksElapsed getStepTicksLeft setDirection setSkullTexture setShieldTexture setEmblemTexture setTypeTexture setIconTexture showStaticSquare hideStaticSquare isWalking isInvisible isDead isRemoved canBeSeen canShoot jump getPrewalkingPosition setInformationColor resetInformationColor setInformationOffset getInformationOffset setText getText clearText setTitle clearTitle getTitle isTimedSquareVisible getTimedSquareColor isStaticSquareVisible getStaticSquareColor addTopWidget addBottomWidget addDirectionalWidget removeTopWidget removeBottomWidget removeDirectionalWidget getTopWidgets getBottomWidgets getDirectionalWdigets clearWidgets clearTopWidgets clearBottomWidgets clearDirectionalWidgets setProgressBar getProgressBarPercent

**ItemType**: getServerId getClientId isWritable

**ThingType**: create getId getClothSlot getCategory getSize getWidth getHeight getDisplacement getDisplacementX getDisplacementY getExactSize getRealSize getLayers getNumPatternX getNumPatternY getNumPatternZ getAnimationPhases getGroundSpeed getMaxTextLength getLight getMinimapColor getLensHelp getElevation isGround isGroundBorder isOnBottom isOnTop isContainer isStackable isForceUse isMultiUse isWritable isChargeable isWritableOnce isFluidContainer isSplash isNotWalkable isNotMoveable blockProjectile isNotPathable setPathable isPickupable isHangable isHookSouth isHookEast isRotateable hasLight isDontHide isTranslucent hasDisplacement hasElevation isLyingCorpse isAnimateAlways hasMiniMapColor hasLensHelp isFullGround isIgnoreLook isCloth isMarketable getMarketData isUsable isWrapable isUnwrapable isTopEffect getSprites hasAttribute exportImage

**Item**: create createOtb clone getContainerItems getContainerItem addContainerItem addContainerItemIndexed removeContainerItem clearContainerItems setCount getCount getSubType getCountOrSubType getId getServerId getName getDescription getText setDescription setText getUniqueId getActionId setUniqueId setActionId getTeleportDestination setTeleportDestination isStackable isMarketable isFluidContainer getMarketData getClothSlot getTooltip setTooltip getQuickLootFlags setQuickLootFlags setShader getShader setCustomAttribute getCustomAttribute

**Effect**: create setId

**Missile**: create setId getId getSource getDestination setPath

**StaticText**: create addMessage addColoredMessage setText setFont setColor getColor getText

**AnimatedText**: getText getOffset getColor

**LocalPlayer**: unlockWalk lockWalk isWalkLocked canWalk setStates setSkill setBaseSkill setHealth setTotalCapacity setFreeCapacity setExperience setLevel setMana setMagicLevel setSoul setStamina setKnown setInventoryItem getStates getSkillLevel getSkillBaseLevel getSkillLevelPercent getHealth getMaxHealth getFreeCapacity getExperience getLevel getLevelPercent getMana getMaxMana getMagicLevel getMagicLevelPercent getSoul getStamina getOfflineTrainingTime getRegenerationTime getBaseMagicLevel getTotalCapacity getInventoryItem getVocation getBlessings isPremium isKnown isPreWalking hasSight isAutoWalking isServerWalking stopAutoWalk autoWalk preWalk dumpWalkMatrix startServerWalking finishServerWalking

**Tile**: clean addThing getThing getThings getEffect getEffects getItems getThingStackPos getThingCount getTopThing removeThing getTopLookThing getTopLookThingEx getTopUseThing getTopCreature getTopCreatureEx getTopMoveThing getTopMultiUseThing getTopMultiUseThingEx getPosition getDrawElevation getCreatures getGround isWalkable isHouseTile isFullGround isFullyOpaque isLookPossible isBlockingProjectile hasCreature hasBlockingCreature isEmpty isClickable isPathable overwriteMinimapColor select unselect isSelected remFlag setFlag setFlags getFlags hasFlag getElevation hasElevation isBlocking canShoot setWidget getWidget removeWidget setText getText setTimer getTimer setFill

**UIItem**: create setItemId setItemCount setItemSubType setItemVisible setItem setVirtual setShowCount setItemShader clearItem getItemId getItemCount getItemSubType getItemCountOrSubType getItem isVirtual isItemVisible

**UISprite**: create setSpriteId clearSprite getSpriteId setSpriteColor hasSprite

**UICreature**: create setCreature setOutfit setFixedCreatureSize getCreature getOutfit isFixedCreatureSize setAutoRotating setDirection getDirection setScale getScale setAnimate isAnimating setCenter setOldScaling

**UIMap**: create drawSelf movePixels setZoom zoomIn zoomOut followCreature setCameraPosition setMaxZoomIn setMaxZoomOut setMultifloor lockVisibleFloor unlockVisibleFloor setVisibleDimension setDrawFlags setDrawTexts setDrawNames setDrawHealthBars setDrawHealthBarsOnTop setDrawLights setDrawManaBar setDrawPlayerBars setAnimated setKeepAspectRatio setMinimumAmbientLight setLimitVisibleRange setFloorFading setCrosshair setShader isMultifloor isDrawingTexts isDrawingNames isDrawingHealthBars isDrawingHealthBarsOnTop isDrawingLights isDrawingManaBar isLimitVisibleRangeEnabled isAnimating isKeepAspectRatioEnabled getVisibleDimension getFollowingCreature getDrawFlags getCameraPosition getPosition getPositionOffset getTile getMaxZoomIn getMaxZoomOut getZoom getMinimumAmbientLight getShader

**UIMinimap**: create zoomIn zoomOut setZoom setMixZoom setMaxZoom setCameraPosition floorUp floorDown getTilePoint getTilePosition getTileRect getCameraPosition getMinZoom getMaxZoom getZoom getScale anchorPosition fillPosition centerInPosition

**UIProgressRect**: create setPercent getPercent

**UIGraph**: create addValue clear setLineWidth setCapacity setTitle setShowLabels

**Config**: save setValue setList getValue getList exists remove setNode getNode getNodeSize mergeNode getFileName

**Module**: load unload reload canReload canUnload isLoaded isReloadble isSandboxed getDescription getName getAuthor getWebsite getVersion getSandbox isAutoLoad getAutoLoadPriority

**Event**: cancel execute isCanceled isExecuted

**ScheduledEvent**: nextCycle ticks remainingTicks delay cyclesExecuted maxCycles

**UIWidget**: create addChild insertChild removeChild focusChild focusNextChild focusPreviousChild lowerChild raiseChild moveChildToIndex reorderChildren lockChild unlockChild mergeStyle applyStyle addAnchor removeAnchor fill centerIn breakAnchors updateParentLayout updateLayout lock unlock focus lower raise grabMouse ungrabMouse grabKeyboard ungrabKeyboard bindRectToParent destroy destroyChildren setId setParent setLayout setRect setStyle setStyleFromNode setEnabled setVisible setOn setChecked setFocusable setPhantom setDraggable setFixedSize setClipping setLastFocusReason setAutoFocusPolicy setAutoRepeatDelay setVirtualOffset isVisible isChildLocked hasChild getChildIndex getMarginRect getPaddingRect getChildrenRect getAnchoredLayout getRootParent getChildAfter getChildBefore getChildById getChildByPos getChildByIndex recursiveGetChildById recursiveGetChildByPos recursiveGetChildren recursiveGetChildrenByPos recursiveGetChildrenByMarginPos backwardsGetWidgetById resize move hide show disable enable isActive isEnabled isDisabled isFocused isHovered isPressed isFirst isMiddle isLast isAlternate isChecked isOn isDragging isHidden isExplicitlyEnabled isExplicitlyVisible isAutoDraw isFocusable isPhantom isDraggable isFixedSize isClipping isDestroyed hasChildren containsMarginPoint containsPaddingPoint containsPoint getId getSource getParent getFocusedChild getChildren getFirstChild getLastChild getLayout getStyle getChildCount getLastFocusReason getAutoFocusPolicy getAutoRepeatDelay getVirtualOffset getStyleName getLastClickPosition setX setY setWidth setHeight setSize setPosition setColor setBackgroundColor setBackgroundOffsetX setBackgroundOffsetY setBackgroundOffset setBackgroundWidth setBackgroundHeight setBackgroundSize setBackgroundRect setIcon setIconColor setIconOffsetX setIconOffsetY setIconOffset setIconWidth setIconHeight setIconSize setIconRect setIconClip setIconAlign setBorderWidth setBorderWidthTop setBorderWidthRight setBorderWidthBottom setBorderWidthLeft setBorderColor setBorderColorTop setBorderColorRight setBorderColorBottom setBorderColorLeft setMargin setMarginHorizontal setMarginVertical setMarginTop setMarginRight setMarginBottom setMarginLeft setPadding setPaddingHorizontal setPaddingVertical setPaddingTop setPaddingRight setPaddingBottom setPaddingLeft setOpacity setRotation getX getY getPosition getWidth getHeight getSize getRect getColor getBackgroundColor getBackgroundOffsetX getBackgroundOffsetY getBackgroundOffset getBackgroundWidth getBackgroundHeight getBackgroundSize getBackgroundRect getIconColor getIconOffsetX getIconOffsetY getIconOffset getIconWidth getIconHeight getIconSize getIconRect getIconClip getIconAlign getIconPath getBorderTopColor getBorderRightColor getBorderBottomColor getBorderLeftColor getBorderTopWidth getBorderRightWidth getBorderBottomWidth getBorderLeftWidth getMarginTop getMarginRight getMarginBottom getMarginLeft getPaddingTop getPaddingRight getPaddingBottom getPaddingLeft getOpacity getRotation setQRCode setImageSource setImageSourceBase64 setImageClip setImageOffsetX setImageOffsetY setImageOffset setImageWidth setImageHeight setImageSize setImageRect setImageColor setImageFixedRatio setImageRepeated setImageSmooth setImageAutoResize setImageBorderTop setImageBorderRight setImageBorderBottom setImageBorderLeft setImageBorder getImageClip getImageOffsetX getImageOffsetY getImageOffset getImageWidth getImageHeight getImageSize getImageRect getImageColor isImageFixedRatio isImageSmooth isImageAutoResize getImageBorderTop getImageBorderRight getImageBorderBottom getImageBorderLeft getImageTextureWidth getImageTextureHeight resizeToText clearText setText setColoredText setTextAlign setTextOffset setTextWrap setTextAutoResize setTextVerticalAutoResize setTextHorizontalAutoResize setFont getText getDrawText getTextAlign getTextOffset getTextWrap getFont getTextSize getUseCount setShadow setCursor setChangeCursorImage

**UILayout**: update updateLater applyStyle addWidget removeWidget disableUpdates enableUpdates setParent getParentWidget isUpdateDisabled isUpdating isUIAnchorLayout isUIBoxLayout isUIHorizontalLayout isUIVerticalLayout isUIGridLayout

**UIBoxLayout**: setSpacing setFitChildren

**UIVerticalLayout**: create setAlignBottom isAlignBottom

**UIHorizontalLayout**: create setAlignRight

**UIGridLayout**: create setCellSize setCellWidth setCellHeight setCellSpacing setFlow setNumColumns setNumLines getNumColumns getNumLines getCellSize getCellSpacing isUIGridLayout

**UIAnchorLayout**: create removeAnchors centerIn fill

**UITextEdit**: create setCursorPos setSelection setCursorVisible setTextHidden setValidCharacters setShiftNavigation setMultiline setEditable setSelectable setSelectionColor setSelectionBackgroundColor setMaxLength setTextVirtualOffset getTextVirtualOffset getTextVirtualSize getTextTotalSize moveCursorHorizontally moveCursorVertically appendText wrapText removeCharacter blinkCursor del paste copy cut selectAll clearSelection getDisplayedText getSelection getTextPos getCursorPos getMaxLength getSelectionStart getSelectionEnd getSelectionColor getSelectionBackgroundColor hasSelection isEditable isSelectable isCursorVisible isChangingCursorImage isTextHidden isShiftNavigation isMultiline setPlaceholder setPlaceholderColor setPlaceholderAlign setPlaceholderFont

**PainterShaderProgram**: addMultiTexture

**Server**: create close isOpen acceptNext

**Connection**: getIp

**Protocol**: create connect disconnect isConnected isConnecting getConnection setConnection send recv setXteaKey getXteaKey generateXteaKey enableXteaEncryption enableChecksum enableBigPackets

**InputMessage**: create setBuffer getBuffer skipBytes getU8 getU16 getU32 getU64 getString peekU8 peekU16 peekU32 peekU64 decryptRsa getReadSize getUnreadSize getMessageSize eof

**OutputMessage**: create setBuffer getBuffer reset addU8 addU16 addU32 addU64 addString addPaddingBytes encryptRsa getMessageSize setMessageSize getWritePos setWritePos

**SoundChannel**: play stop enqueue enable disable setGain getGain setEnabled isEnabled getId

