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

### g_clock / next / unpack / select bot icinde nil
- Belirti: oyunda `[string "party/core.lua"]:210: attempt to index global 'g_clock' (a nil value)`; kontroller yesildi.
- Sebep: sandbox sadece `executor.lua:80-128`'de `context`'e konan degerleri verir (g_* olarak yalniz g_resources/g_game/g_map/g_ui/g_sounds/g_window/g_mouse/g_keyboard/g_things/g_settings + kismi g_platform; Lua'dan next/unpack/select/rawget YOK). Tip/luacheck listesi ve sahte istemci tum C++ globallerinden uretilmisti.
- Cozum: zaman icin `now` (executor.lua:149/173); `next` yerine `pairs`+break. `scripts/gen-types.py` artik sadece sandbox'a verilenleri uretir ve `bot/` icin `stds.otcv8_sandbox` yazar; sahte istemci `g_clock/next/unpack/select` vermez.
- Test: tum busted testleri `g_clock`'suz sahte istemcide (once 42 kirmizi); gecici `next/select/g_clock` ornegi luacheck W113.

### Eldervale: mana 0-100 normalize -> druid hic heal atmiyor
- Belirti: sio/mass heal hic atilmaz (sessiz); `getMaxMana()` 100 doner.
- Sebep: sunucu yuksek statli, manayi yuzde gonderebilir (sunucunun `vBot/vlib.lua` yamasi); `mana < sioMana(140)` hep dogru.
- Cozum: `P.hasMana(cost)`: max<=100 ve maliyet>100 ise kontrol etme (sunucu "not enough mana" derse tekrar dener). `50_heal.lua`, `60_spells.lua`.
- Test: `spec/eldervale_spec.lua` (once kirmizi).

### Yer tutucu isim gercek karakteri sildi
- Belirti: (yakalandi, oyunda olmadan) kullanicinin karakteri gercekten "Tank"; baska client "Bu karakteri ekle" deyince Tank listeden silinir, lider degisir.
- Sebep: kurulum ekrani eski ornek isimleri (Tank/Support/Mage) bos sayiyordu.
- Cozum: yer tutucu isim mantigi yok; bos = "" (`bot/party/modules/95_setup.lua`). Varsayilan config'te isimler bos.
- Test: `spec/setup_spec.lua` "gercek karakter adi 'Tank'" (once kirmizi).

## Takipci liderin girdigi portala girmiyor
- Belirti: lider portala girer, takipci portalin yaninda durur (oyun: Tank girdi, Nihilstein girmedi).
- Sebep: gercek portalda once portal karesine adim (A->P), sonra isinlanma (P->D). selfMove `from=P` (portal) ve `enter=P+yon` kaydediyordu; portal karesi pathable olmadigi icin `goTo(from)` yolu portalin onunde kesiyordu. Ayrica hedef ayni katta/gorunur ise (duvar arkasi) gecis hic denenmiyordu.
- Cozum: 30_follow.lua tek kare adimda `lastStep.portal = not tile:isPathable()`; isinlanmada `from=onceki kare, enter=P`. runTransition `goTo(from, {allowUnsafeLast=true})`. Ayni kat + yol yok (findPath ignoreCreatures) -> liderin gecisi kullanilir.
- Test: spec/follow_safety_spec.lua (uzak portal, duvar arkasi portal). Sahte istemci portali artik 2 adimda modelliyor (fake_otc.lua W:step + teleportAt).

## Portal hedefi ekrandaysa takipci eski izde kalir (LINE/AUTO)
- Belirti: lider portala girer, hedef yakin/ekranda; takipciler portalin bu tarafinda durur ("AUTO-LINE").
- Sebep: lineSlot liderin izini (trail) kopuk yeri kontrol etmeden kullaniyordu: isinlanma oncesi kareler (portalin oteki yani) hedef seciliyordu. Ayrica "yol var" diye gecis hic denenmiyordu (yol 60 kare olsa bile).
- Cozum: lineSlot izde kopuk (kat farki ya da >2 kare) gorunce durur. Ayni katta yuruyus yolu portaldan (dist(from)+1+dist(to,lider)) 4'ten fazla uzunsa liderin gecisi kullanilir.
- Test: spec/portal_matrix_spec.lua (acik, yakin/nehir). Tam matris: PORTAL_FULL=1 busted spec/portal_matrix_spec.lua (~70 sn, 40 senaryo).
- Teshis: panelde "Son gecisim: portal ..." (lider) ve takipci durumu "gecise gidiyor (portal x,y)" / "lider uzak, gecis yok (kayit N)".

## Guncelle'ye basiliyor, "guncel" diyor ama surum eski
- Belirti: panelde eski surum + "Guncelleme: guncel" (yeni surum main'de yayinda iken).
- Sebep: raw.githubusercontent.com dal adresi CDN'de max-age=300 ile tutuluyor ve `?t=` sorgusunu YOK SAYIYOR (farkli sorgu, ayni source-age). Client 5 dk'ya kadar eski manifest aliyor.
- Cozum: updater once `api.github.com/repos/<o>/<r>/git/ref/heads/<dal>` ile sha'yi alir (60 sn onbellek), manifest + dosyalari `raw.../<sha>/...` adresinden indirir. API ulasilamazsa dal adresine duser.
- Test: spec/update_spec.lua "GitHub onbellegi (CDN) eski manifest verse de...", "GitHub API kapaliysa...".

## Lider tek kisilik koridorda takipcilere dogru yuruyunce kilitlenir
- Belirti: lider geri donup koridorda takipcilere yurur, adim atamaz (test: 3000 engel).
- Sebep: on konideki takipci yana kacamaz; arkasindaki (koni disi) uye hic kipirdamaz. Ayrica LINE hedefi liderin arkasinda (ulasilamaz) kalinca kacis kosulu (hedef konide) saglanmiyordu.
- Cozum (eski V4.4.10 yield karsiligi): konideki takipci 300 ms ilerleyemiyorsa hedefe bakmadan cekilir; yan yoksa liderden uzaga (one) kacar. Seritteki (ileri <= frontGuard+3, yan <= 1) uye, arkasindaki uyenin yana kacacak yeri yoksa one kacar (zincir). Acik alanda yan tercih edilir (formasyon bozulmasin).
- Test: spec/stuck_spec.lua (koridor ters sira, koridorda geri donus, kapi araligi, tussuz).

## Yeni ikon eklenince ekran ikonlari ust uste biniyor
- Belirti: guncelleme sonrasi alttaki ikonlar (HEDEF/BUFF/EXETA/NPC/LOOT/GEZ) birbirine giriyor, biri gorunmuyor.
- Sebep: vBot `addIcon` (functions/icon.lua) ilk yeri `storage._icons[id]`'ye yazar ve sonraki x/y varsayilanlarini yok sayar. Eski ikonlar eski dizilimde kalir, yeniler yeni dizilime gore konur.
- Cozum: 92_icons ikon seti + boyuttan bir imza (`storage.partyIconLayout`) tutar; imza degisince `storage._icons.party_*` silinir, yeni dizilim uygulanir. Ayni sette Ctrl+surukle ile tasinan yer korunur.
- Test: spec/icons_spec.lua "yeni ikon eklenince eski kayitli yerler sifirlanir...".

## Gezgin haritayi acmiyor, kisa mesafede ileri-geri gidiyor
- Belirti: GEZ acik, minimapte kapali yer var ama lider hep ayni kucuk alanda gidip geliyor.
- Sebep: `g_map.getMinimapColor` gorulmemis kare icin 0 DEGIL 255 dondurur (minimap.h:46 `MinimapTile() color(255)`; renksiz zemin de 255, tile.cpp:472). "Goruldu" bayragi Lua'ya acik degil. Kod 0'i "gorulmedi" sandigi icin kesif siniri hic bulunmadi; sadece baslangic cevresindeki (radius 50) bolgeler arasinda "av" yapti.
- Cozum: 255 = bilinmiyor; ekranda gorulen 255'li kareler `known` tablosunda tutulur. Sinir arama baslangica degil bulunulan yere gore (30 -> 60 -> maxRadius 150), seyrek taramada isinla bakilir; geldigi yone donus cezasi (backPenalty). Fake minimap da artik 255 dondurur, `W.nocolor` renksiz zemin.
- Test: spec/roam_spec.lua "baslangica bagli sinir yok..." (eski kod: en uzak x 59).

## Box/Orb'un yanina gelip duruyor, ustune basmiyor
- Belirti: karakter Orb'un yanindaki karede bekliyor.
- Sebep (muhtemel, oyunda dogrulanacak): esya karesi "pathable" degil; `F.isUnsafe` bunu portal sanip goTo yolunun son adimini kesiyor (`cutUnsafe`). findEveryPath hedef karenin pathable olmamasina izin verir (map.cpp:1349), yani yol bulunur ama son adim kesilir.
- Cozum: pickup goTo `allowUnsafeLast = true`; merdiven/ogrenilmis portal karesindeki esyalar `F.isUnsafe(p, true)` ile atlanir.
- Test: spec/pickup_spec.lua "Orb karesi pathable degilse de ustune basar" (`W.itemNotPathable`).

## NPC senkronu: takipci "hi" ve ilk satirdan sonrasini tekrar etmiyor
- Belirti: lider NPC ile konusuyor; takipci hi (ve varsayilan kanalda yazilan satir) diyor, NPC sekmesinden yazilanlari demiyor.
- Sebep: NPC sekmesine yazilan mesaj (MessageModes.NpcTo) sunucudan GERI GELMEZ (TFS playerSpeakToNpc sadece NPC'ye iletir); console.lua sendMessage istemcide kendisi yazar. onTalk bunu hic gormez. Fake de yansitiyordu, test gormedi.
- Cozum: lider `modules.game_console.addFilter` ile yazilan her mesaji gonderilmeden gorur; aktif sekme `npcChat` ise kaydeder (filtre false doner, mesaj normal gider). Yeniden yuklemede eski filtre `gc._partyNpcFilter` ile kaldirilir. Fake: mode 11 yansimaz, `cl.type(text, npcTab)` konsol simulasyonu.
- Test: spec/npc_spec.lua "NPC sekmesine yazilanlar...".

## Buyu sonrasi sunucu bilgisi kaciyordu (bekleme/hata ogrenilmedi)
- Belirti: buyu atiliyor ama defterde bekleme/grup/hata yok; seviyesi yetmeyen buyu surekli deneniyor.
- Sebep: once `say()`, sonra kayit (`noteCast`). Sunucu cevabi hemen gelirse kayit yokken islenir. Ayrica yeni buyu 700 ms pencereyi bitmeden ezince onceki degerlendirilmiyordu.
- Cozum: kayit `say()`'den ONCE; yeni kayit acilirken oncekini `finish`.
- Test: spec/profile_spec.lua (seviye, etkisiz kelime, custom buyu ogrenme).

## Eldervale !spells bicimi ve tek/alan ayrimi
- Bicim (dogrulandi, kullanici ciktisi): "Spells for Level N" basligi + "kelime - Ad : mana" satirlari; mana "95%" gibi yuzde olabilir (manaPct). Ornekler: spec/fixtures/eldervale_spells_{knight,paladin}.txt.
- Custom buyu adlari kelime kalibina uymaz ("exori fury" alan, "exori gran mas hur" alan). Yakin dovus vurusunda (exori ico) mermi yok: "mermi yok = alan" YANLIS.
- Cozum: buyuden sonraki 500 ms'de cani dusen canavar sayisi (onCreatureHealthPercentChange): 2+ -> alan oyu, sadece hedef (yaninda baska canavar varken) -> tek oyu, mermi -> 2 tek oyu; 2 oy fark olunca kesinlesir (diger uyelerin vuruslari karisabilir).
- Test: spec/profile_spec.lua "Eldervale !spells...", "yakin dovus...".

## Takipciler buyu atmiyor (haste dahil) - oto profil
- Belirti: oyunda takipciler utani hur ve saldiri buyusu atmiyor.
- Muhtemel sebepler (oyunda log yok, gercekci testle gosterildi):
  1) Mana 0-100 yuzde geliyor (yuksek statli OTX): `P.hasMana(60)` %40 manada false -> hic atmiyor. Cozum: maxMana <= 100 ise mana kontrolu yok (sunucu "not enough mana" derse needMana ogrenilir).
  2) Custom buyu bekleme bildirimi yollamiyor -> 2 denemede "etkisiz" -> bir daha atilmiyor. Cozum: !spells listesindekiler hic etkisiz olmaz; basari kaniti mermi/canavar hasari/mana dususu da sayilir.
  3) Gevsek hata eslesmesi: "advanced to Level 501" buyuyu "seviye" diye kapatiyordu. Cozum: tam cumle parcalari.
  4) "exhausted" yagmuru: bildirimsiz buyu grup beklemesi bilinmiyordu. Cozum: dogrulanmis buyude standart grup beklemesi (2000/1000/2000), exhausted -> grup 1 sn bekler.
- Defter surumu (bookVer 2): eski yanlis kapatmalar bir kez temizlenir. Panelde "bekliyor: ..." teshisi.
- Test: spec/profile_spec.lua "oyundaki kosullar...".

## Destek buyusu saldiri sanilir (Wild Growth, parti buyuleri) - oto profil
- Belirti (druid/sorcerer listesi): `exevo grav vita` "exevo" ile basladigi icin alan saldirisi (grup 1), `utori mas sio` " mas " ve "utori" yuzunden alan saldirisi sanildi -> 3+ canavarda yolu kapatan cali / 600 manalik parti buyusu atilirdi.
- Cozum: `B.notAttack(w)` (icinde "sio", ^exevo grav/pan/con) -> tahminde grup/tur verilmez; 65_auto grup 1 olsa bile (eski defter, sunucu bildirimi) saldiri listesine almaz.
- Test: spec/profile_spec.lua "Eldervale !spells (druid + sorcerer)...", "sunucu grup 1 dese bile...".

## Eldervale istemcisi 8.6: 12.x esya id'leri bulunmaz
- Belirti: rune/potion hic kullanilmiyor. Kullanicinin config.otml: `client-version: 740`, `things: 860/Tibia.dat`, host `...:860`.
- Sebep: RUNES tablosu 12.x id'leriydi (SD 3155...). 8.6: SD 2268, GFB 2304, UH 2273, IH 2265, potlar 7618/7588/7591/8473 (can), 7620/7589/7590/8472 (mana).
- Cozum: 8.6 id'leri once; bilinmeyen esya elle kendine kullanilinca can/mana artisindan ogrenilir (potheal/potmana).
- 8.6'da buyu bekleme paketi yok (onSpellCooldown gelmez): basari kaniti mermi/hasar/mana; haste/kalkan durum ikonuyla dogrulanir (3 kez gelmezse "durum" kapali, retryMin sonra tekrar).
- Test: spec/rotation_spec.lua.

## Gezgin: PZ'de takilma, uzak hedefte bekleme
- Belirti: teleport varisi PZ platformunda "You may not attack a person while you are in a protection zone", tank cikmiyor; gezgin yavas, arada bekliyor.
- Sebep 1: yakinda canavar -> "savas" -> g_game.attack reddedilir -> her 500 ms tekrar, hic yurumez.
- Cozum 1: isInPz() iken saldirma, en yakin ulasilabilir canavara yuru (canavar PZ'ye giremez -> disari cikar). Hedefin cani inmiyor, yaklasamiyor ve yaninda degilse 8 sn (roam.fightStuckMs) sonra birak (cancelAttack, 30 sn yoksay).
- Sebep 2: kesif hedefi 150 kareye kadar ama F.goTo follow.maxPath (60) ile yol ariyordu -> yol yok -> stuckMs (6 sn) bekle -> "kotu" say -> yenisi. Ayrica duvar arkasi ulasilamayan sinirlar tek tek (4'er) deneniyordu.
- Cozum 2: goTo opts.maxPath (gezgin pathLimit verir); ulasilamayan hedefin 3x3 blogu 5 dk elenir.
- Test: spec/roam_spec.lua "teleport varisi...", "uzak sinir...", "ulasilamayan hedefte...".

## Takipci lideri kaybediyor / olunce donmuyor
- Belirti: lider ekran disinda uzaktayken "lider uzak, gecis yok"; olen takipci tapinakta kaliyor.
- Sebep: F.goTo findPath(maxPath 60): uzun yol yok -> hic yurumuyordu. Gecis kaydi sadece son 6; olen takipcinin F.done'u eski gecisleri atliyordu.
- Cozum: yol yoksa ve hedef >7 kare: LocalPlayer:autoWalk(dest) (istemci async findPath, 50000 karmasiklik, 127 adimda kendisi devam eder; localplayer.cpp:257). Gecis kaydi 20. Olum: 25_revive game_playerdeath.reset + client_entergame.CharacterList.doLogin (istemcinin "Ok" dugmesi), F.done sifir. DOGRULANMADI: Eldervale olumde baglantiyi kesiyor mu.
- Test: spec/lost_spec.lua.

## Oyunda: "buyu listesi yok (meslek?)" + gezgin PZ'de takili (config.lua:230)
- Belirti (ekran): panelde herkes "Oto: bekliyor, buyu listesi yok (meslek?)"; konsolda "roam: /modules/game_bot/functions/config.lua:230: attempt to index field 'switch' (a nil value)"; "Slow macro (209ms)".
- Sebep 1: Eldervale 8.6 protokolu vocation gondermiyor (parsePlayerInfo yok) -> getVocation() = 0 -> gomulu liste yuklenmedi.
- Cozum 1: B.loadBuiltin meslek 0 ise config rolunu (P.role) kullanir; yuklemede konsola "Oto profil: <rol> (vocation N), X buyu, seviye L".
- Sebep 2: sunucunun vBot CaveBot'unda isOn() hata atiyor -> roam turu her seferinde kiriliyordu (PZ cikisina hic gelmedi).
- Cozum 2: P.botOn(bot) pcall; CaveBot/TargetBot her yerde bununla.
- Sebep 3: PZ'de "canavarin yanina git" hedefi platform kenarinda kaliyordu (canavar PZ'ye girmez). Istemci PZ karesini bilmez (kare bayragi sunucudan gelmez).
- Cozum 3: bastigi karede isInPz() + minimap rengi ogrenilir; PZ olmayan/farkli renkli bos kareye gider. Teleportla kat degisince gezgin durmaz, yeni katta devam.
- Yavaslik: kesif halkalari tur basina bir halka; PZ cikisinda spectators bir kez.
- Test: roam_spec "teleport varisi koruma alaninda...", "teleportla baska kata...", profile_spec "8.6 istemci meslek gondermez...".

## Gezgin ileri-geri / sabit yerde takilma (harita acildiktan sonra)
- Belirti: tank otomatik gezerken iki yer arasinda gidip geliyor, bazen yerinde bekliyor.
- Sebep 1 (simulasyonda 52 secimin 35'i A-B-A): av puani isi*10; olmus canavarlarin bolgesinin isisi 10 dk yari omurle kaliyordu -> iki eski sicak bolge arasinda ping-pong.
- Cozum 1: ekranda gorulen canavarsiz bolgenin isisi silinir; av en uzun suredir gidilmeyen bolgeye (60 dk tavan) -> tur.
- Sebep 2: takilinan hedef 60 sn sonra yine secilebiliyordu. Cozum: blok bazli, her takilmada katlanan sure (1..30 dk).
- Sebep 3: sunucu saldiriyi hemen iptal ediyorsa "savas"ta sonsuz bekleme. Cozum: ayni canavara 6 deneme / 2.5 sn sonra 30 sn yoksay.
- Sebep 4: harita acikken her hedef seciminde 2 tur sinir aramasi. Cozum: tam taramada sinir yoksa 60 sn sadece yakin halka.
- Test: roam_spec "ping-pong yapmaz...", "saldiriyi hep iptal ederse...".

## Mana rune basmiyor / tank spawn PZ'sine girince takiliyor
- Belirti 1: takipcilerin cantasinda mana rune var, mana bitiyor, kullanmiyorlar.
- Sebep 1: Eldervale'in mana rune'u sunucuya ozel (id RUNES listesinde yok); sadece elle bir kez kullaninca ogreniliyordu. 8.6 dat'ta esya adi yok.
- Cozum 1: 56_identify: cantadaki bilinmeyen multi-use esyaya bir kez g_game.look; "You see 12 mana runes." -> potmana / heal rune -> heal / health potion -> potheal. Sonuc P.store.looked (yeniden look yok), B.RUNES'a eklenir.
- Belirti 2: tank spawn PZ'sine girince yerinde gir-cik yapiyor (simulasyonda 40 sn'de 38 PZ girisi).
- Sebep 2: canavar PZ'nin obur yaninda; saldiri -> sunucu takibi (chase) PZ'den gecirir -> PZ'de saldiri iptal -> pzExit geri cikarir -> yine saldiri. Ayrica yururken PZ'den gecen hedefte pzExit geri donduruyordu.
- Cozum 2: saldiri sonrasi 2 sn icinde PZ'ye girildiyse (R.pzChase) PZ icinden canavarin PZ olmayan komsu karesine gec (15 sn, olmazsa 30 sn yoksay). Hedef PZ disindaysa PZ'den gecerken pzExit yok.
- Test: rotation_spec "cantadaki bilinmeyen mana/heal rune'u look ile tanir...", roam_spec "canavar PZ seridinin arkasinda..." (fake W.serverChase).

## Dusuk seviye buyu / AoE atmiyor / rune kullanmiyor (canta)
- Belirti: takipciler strike atiyor, UE atmiyor; cantada MR ve UH var, kullanmiyorlar.
- Sebep 1: alan karari "benim 3 karemde 2+ canavar"; takipci formasyonda liderin 3-5 kare arkasinda -> UE hic.
- Cozum 1: alan buyusu kendi yaricapiyla (sureKind: exevo gran mas 5, exori/exori gran 1, exori mas/exevo mas san 3).
- Sebep 2: tek/alan oylamasi parti uyelerinin vuruslariyla bozuluyor (Lightning "alan" sanildi).
- Cozum 2: standart Tibia kelimeleri kesin tur (kindSure, oylama yok); BOOK_VER 4.
- Kullanici istegi: hep en guclu (seviye) buyu; ayni seviye tek kademe; en guclu <= waitBestMs (2.5 sn) icinde hazirsa bekle. 8.6'da bekleme bildirimi yok: grup bosken "exhausted" -> e.cd = son basaridan gecen sure (+0.5 sn). Sessizce calismayan saldiri buyusu 5 denemede "etkisiz" (retryMin sonra yeniden) -> en gucluyu beklerken takilmaz.
- Sebep 3: findItem sadece ACIK cantada arar; canta kapali -> esya "yok".
- Cozum 3: 57_bags oyun basinda sirt cantasini + alt cantalari acar, id'leri P.store.seenItems'a yazar, look (56_identify hizli), acilanlari kapatir. Gorulen esya kapali cantada g_game.useInventoryItemWith (0xFFFF, sunucunun vBot healer'i da boyle); "Sorry, not possible" -> 2 dk yok.
- Test: profile_spec "takipci arkada (4-5 kare)...", rotation_spec "canta kapali...", "en guclu tek hedef: uzun beklemesini...".

## Olunce yeniden girmiyor / tapinaktan donmuyor / gezgin yavas
- Belirti 1: takipci olunce olum penceresinde kaliyor, partiye donmuyor.
- Sebep 1: 8.6'da olumde baglanti kapanir; game_bot onGameEnd -> clear() -> tum macro/schedule silinir, bot kodu olumden sonra hic calismaz.
- Cozum 1: olum aninda (creatureHp <= 0) modules.game_bot.scheduleEvent (sandbox __index = _G -> global dispatcher, bot temizligine dayanir) ile reviveMs sonra game_playerdeath.reset + CharacterList.doLogin.
- Belirti 2: tapinaktan lidere giden yol yok (ayri bolge, portal gerekli); takipci tapinakta duruyor.
- Cozum 2: gecis kayitlari kalici rota grafigi (P.store.routes, uyeler arasi paylasilir); uzak/ilerlemeyen takipte Dijkstra ile ilk gecis secilir; ulasilamayan gecis 5 dk dislanir.
- Belirti 3: gezgin uzak sinira hic yurumuyor. Sebep: g_game.autoWalk 8.6'da 127 adimdan uzun yolu reddeder ("Auto walk path too great"). Cozum: goTo yolu 100 adima keser.
- Belirti 4: gezgin yavas/takiliyor. Sebep: her turda tum ekran + halka minimap sorgulari (~11k/sn). Cozum: sinir kumesi (sadece yeni gorunen seritler), tek renk sorgusu.
- Test: lost_spec (olum baglanti kopar + yeniden giris, kasaba portali), roam_spec "tek sinir 143 adim uzakta", formation_spec "sunucu gecikmesiyle...".

## Takipciler cikmaz koridorda merdivenin onunde dizilip lideri kilitliyor
- Belirti (oyun ekrani): tek kare koridor, ucunda merdiven; 3 takipci sirada, Tank geri donup inemiyor.
- Sebep 1: lider takipcilere dogru yuruyunce onlar one kacar (yol ac); merdiven "tehlikeli kare" sayildigi icin basmazlar -> kacacak yer yok, lider gecemez.
- Sebep 2: CHAIN'de yol verme liderin degil capanin (ondeki uye) yon/niyetine bakiyordu -> hic kacmiyorlardi.
- Cozum: kacacak kare yoksa ve onumdeki kare merdiven (minimap kat rengi ya da kayitli kat gecisi; portal degil) -> ona bas; inince lider gelene kadar 6 sn geri cikma (escapeHoldMs), varis karesinden cekil. Yol verme her modda liderle.
- Test: formation_spec "AUTO/CHAIN: cikmaz koridor + merdiven...".

## Gezgin acikken tank takipcilerin arasinda takiliyor
- Belirti (oyun ekrani): GEZ acik, harita kenarinda (ustu kara bosluk) tank iki takipci arasinda, ilerlemiyor.
- Sebep: takipcilerin yol vermesi sadece liderin YON TUSU niyetiyle calisiyordu; gezgin (bot) yururken niyet yok -> takipci onde kalir. Lider de uyeyi dolanan uzun yola sapar (koridorda etrafindan ~28 sn) ya da takilir.
- Cozum: liderin F.goTo'su yurume emrinde niyeti yayinlar (F.setIntent, tus gibi); onu sadece parti uyesi kapatiyorsa dolambac (> duz + 4) yerine duz yol. Gezgin takilinca konsola "Gezgin takildi: ... yanimda: ..." teshis satiri.
- Test: formation_spec "gezgin (bot yuruyusu) koridorda geri donunce...".

## Takipciler liderin yanina degil baska spawnlara gidiyor
- Belirti: lider gezerken takipciler baska spawn'a (portalla) gidiyor.
- Sebep: 5.0.0-07e2f685'te "uzak" = 8 kareden fazla oldu ve uzakken kayitli rota plani (Dijkstra) kullaniliyordu. Yurume maliyeti duz mesafe (duvar bilmez): yakindaki bir portalin varisi lidere kus ucusu yakinsa (ama kapali baska spawn) portal secildi.
- Cozum: ayni katta rota plani sadece dogrudan yurume 15 sn ilerlemediyse; liderin kendi gecisi bile lidere yurumekten uzaksa once yuru.
- Test: lost_spec "ayni katta uzak lider: yakindaki baska spawn portalina girmez...".
