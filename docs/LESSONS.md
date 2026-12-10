# Dogrulanmis cozumler (belirti / sebep / cozum / test)
Yeni hata gelince once burada ara. Her kayit kisa olsun.

### Bot sabitleri nil (MouseLeftButton, KeyboardCtrlModifier, AlignLeft)
- Belirti: karsilastirma hep false / `attempt to perform arithmetic on a nil value`.
- Sebep: bot sandbox `context`'inde `_G`'ye metatable yok (`executor.lua`).
- Cozum: sayisal degerleri yerelde tanimla (`Party.K`, `setTextAlign(5)`).
- Test: luacheck/LuaLS `undefined global` yakalar (`scripts/check.sh`).

### Ayni kat degisimi olayi iki kez -> cift gecis kaydi
- Belirti: takipci ayni merdiven gecisini iki kez dener.
- Sebep: `onPlayerPositionChange` ayni (old,new) ile tekrar gelebilir.
- Cozum: son kayit ayni from/to ve <1500 ms ise atla (`bot/party/modules/30_follow.lua`).
- Test: `spec/core_edge_spec.lua` "ayni kat degisimi olayi iki kez".

### luarocks.org bulut aginda kapali
- Belirti: `luarocks install busted` 403.
- Cozum: busted'i Ubuntu paketinden sabit surumle kur (`lua-busted=2.2.0-1`, `scripts/versions.env`).
- Test: `scripts/setup-cloud.sh` temiz ortamda.

### Yanlis API adi (g_game.atack) kontrolden geciyordu
- Belirti: `scripts/check.sh` yesil ama oyunda `attempt to call field 'atack' (a nil value)`.
- Sebep: tip ureticisi `g_game` sinifini sandbox degeri olarak `---@type any` ile eziyordu; luacheck `g_game`'i serbest global sayiyordu.
- Cozum: `scripts/gen-types.py` siniflari ezmez + `.luacheckrc` icine `g_*` alan listeleri (read_globals) uretir.
- Test: gecici `g_game.atack` ornegi -> luacheck W143 + LuaLS undefined-field; duzeltince CHECK OK.

### Sandbox'ta error() kodu durdurmaz
- Belirti: `error("...")` sonrasi kod calismaya devam eder; "bozuk dosya" testi beklenen hatayi vermez.
- Sebep: `context.error` mesaj yazicidir (`.refs/otclientv8/modules/game_bot/executor.lua:145`), Lua `error` degil.
- Cozum: akisi `return` ile kes; testte bozuk dosyayi gercek calisma hatasiyla (`local x=nil; x.y=1`) taklit et.
- Test: `spec/update_spec.lua` "core bozuk olsa bile updater duzeltmeyi indirip yeniden yukler".

### Takipci istemeden portala/merdivene giriyor
- Belirti: takip sirasinda karakter portala ya da merdivene kendiliginden girer (V4.4.10'da da vardi).
- Sebep: `findPath(..., {ignoreNonPathable=true})` portal/forcefield karelerinden yol cizer (minimapte renkleri yok, sadece "pathable degil"); durma yeri secimi de bunu kontrol etmiyordu. Merdiven: OTCv8 `map.cpp` findEveryPath renk 210-213 + pathable degil -> kod sadece 210'a bakiyordu.
- Cozum: `ignoreNonPathable` kullanma; `F.isUnsafe` = ogrenilmis gecis + minimap 210-213 + `tile:isPathable()==false`; tek adim ve durma yeri de buna bakar (`bot/party/modules/30_follow.lua`).
- Test: `spec/follow_safety_spec.lua` (once kirmizi: iki senaryoda da portala girdi).

### Lider capraz geriye yuruyunce takipcilere takiliyor
- Belirti: lider (kuzeye bakarken) Numpad3 ile guneydogu yurumek ister, arkadaki takipciler yol vermez; ~1,5 sn takilir.
- Sebep: capraz tusla karakter donmez (onTurn yok); takipciler "on"u liderin baktigi yonden hesapliyordu.
- Cozum: lider `onKeyDown/onKeyPress` ile yurume tusunun yonunu `state.intent` olarak yayinlar (WASD sadece chat kapaliyken); takipciler 800 ms boyunca bu yonu "on" sayar, durma yeri/yana cekilme buna gore (`bot/party/modules/30_follow.lua`).
- Test: `spec/formation_spec.lua` "capraz geriye" (tus bilgisi olmadan lider engel 150 -> kirmizi; simdi <=30).
