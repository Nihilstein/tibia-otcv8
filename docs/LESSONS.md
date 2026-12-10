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
