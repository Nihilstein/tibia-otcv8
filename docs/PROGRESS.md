# Durum / hafiza (oturumlar arasi)

## Kullanici tercihleri
- Turkce, kisa, dusuk token. Sonuc en fazla 3 madde.
- Tek ana karakter (lider, genelde knight/tank) oynar; diger 3 karakter (druid heal, paladin + sorcerer buff/hasar) otomatik.
- 4 client ayni PC'de -> dosya senkronu; lider avda CaveBot/TargetBot kullanir, diger yuruyusler elle.
- Sunucuda ozel buyuler var (exeta max res, utito mage, spirit/mage/holy bless...). Ozellikler sonradan modul olarak eklenebilir olmali.

## Sunucu
- Eldervale: https://eldervale.online — bulut ag ayarlarinda erisim yok (HTTP 403). Kurallar/buyu listesi kullanicidan bekleniyor.
- Istemci yazma klasoru `%APPDATA%\Eldervale\`; sunucunun bot config'i `bot/EldervaleBot` = vBot 4.8 + kucuk yamalar (kullanicinin zip'inden incelendi, depoya konmadi):
  - `vBot/vlib.lua`: mana 0-100 normalize gelebilir ("High-stat OTX") -> maliyet >100 ise mana kontrolu atlanir. Bizde `P.hasMana` ayni kural.
  - `vBot/extras.lua`: 16 meslek (voc 1/5/9/13 MS, 2/6/10/14 ED, 3/7/11/15 RP, 4/8/12/16 EK); adlar wizard/illusionist, priest/elementalist, nobelman/elf, barbarian/ninja. Bizde `P.ROLE_ALIAS`.
  - `vBot/main.lua` sadece surum kontrol eder (dosya ezmez); analyzer kapali; gerisi isim degisikligi + CRLF.
- Kendi config'imiz: `scripts/pack-config.sh <EldervaleBot> PartyBot` -> `dist/PartyBot.zip` (vBot + Party, kullanicinin ayarlari korunur). Istemci var olan config'i ezmez (`bot.lua:298`).

## Kaldigimiz is
- Depo: Nihilstein/tibia-otcv8. Kurulum PR'i (taslak): https://github.com/Nihilstein/tibia-otcv8/pull/1 — CI yesil.
- Party Controller 5.0.0 (bot/): senkron, parti, takip (AUTO/STACK/LINE/CHAIN/SPREAD/STOP, kat/teleport, kapi), hedef senk, druid heal, kural tabanli buyu, panel. Simulasyonda test edildi; **oyunda henuz denenmedi**.
- Online guncelleme (`bot/party/updater.lua`): uzak `party/manifest.json` (djb2 hash, `scripts/manifest.py`, check.sh zorunlu tutar) -> degisen dosyalar -> hash tutarsa yedekle+yaz -> diskteki surum degisince tum clientler `reload()`. Varsayilan adres: `raw.githubusercontent.com/Nihilstein/tibia-otcv8/main/bot/` -> **depo gizli oldugu icin 404**; kullanici karari bekleniyor (depoyu ac / ayri acik dagitim deposu). Testler: `spec/update_spec.lua`.
- Gelistirme dongusu: kullanici hata/log yazar -> kirmizi test -> duzelt -> check.sh -> PR -> main'e merge -> oyunda "Guncelle".
- Yayin: kullanici depoyu herkese acmayi secti (gorunurlugu kendisi degistirir). PR #1 main'e merge edildi (3ded5a6). Updater `main/bot/` okur; main = yayin.
- Kullanici kurulumu: `%APPDATA%\Eldervale\bot\PartyBot` (pack-config.sh ile; EldervaleBot yedek).
- Oyunda dogrulanacak: online guncelleme (gercek HTTP, reload), kapi acma, ladder/ip gecisi, ozel buyu sozcukleri, BotServer yedegi.
- Sonraki: loot (box/orb), NPC senk (hi -> report -> task), ekran ikonlari.

## Kullanicidan beklenen (surum dogrulamasi icin)
1. vBot config klasorundeki `vBot/version.txt` ve `_Loader.lua`.
2. Istemci surumu: oyunda bot konsoluna `info(g_app.getVersion() .. " " .. g_game.getClientVersion())` yazdirip ciktisi.
3. Calisan bir script ornegi (or. onceki Party Controller V4.4.10) -> `examples/` altina.
4. Eldervale buyu listesi / kurallar (site metni).
- 5.0.0-ef7ab168 (PR #5): takipci portala girer (uzak + duvar arkasi). Oyunda test bekleniyor.
- 5.0.0-f4f51caa (PR #6): LINE izi isinlanmada kesilir, uzun yol yerine portal, panelde gecis teshisi.
- 5.0.0-277e789b (PR #7): updater sha'li adres (CDN 5 dk eski manifest sorunu).
- Oyunda dogrulandi: 277e789b ile portal takibi calisiyor (Tank -> Nihilstein); updater sha'li adresle aninda guncellendi.
- 5.0.0-489a300f (PR #8): NPC senkronu (70_npc): lider NPC konusmasi takipcilerde tekrarlanir, cevaplar lider panelinde. Oyunda test bekleniyor.
- 5.0.0-7203ac0a (PR #9): Box/Orb toplama (75_pickup, once Tank sonra en yakin takipci), koridorda zincirleme yer acma. Oyunda test bekleniyor.
- 5.0.0-62f81643 (PR #11): Gezgin (80_roam): lider haritayi kendi acar (minimap renk ogrenme), isi haritasiyla canavarli bolgeye gider. Varsayilan kapali. Oyunda test bekleniyor.
- 5.0.0-624fe2fc (PR #12): ekran ikonlari ust uste binme duzeltmesi (ikon seti degisince kayitli yerler sifirlanir).
- 5.0.0-dd17abd1 (PR #13): Gezgin sinirsiz kesif (minimap 255 = gorulmedi, baslangica bagli sinir yok, geri donus cezasi); Box/Orb ustune basma. Oyunda test bekleniyor.
- 5.0.0-af71ecf5 (PR #14): Oto profil (55_book + 65_auto), NPC sekmesi satirlari (konsol filtresi). Oyunda test bekleniyor.
- 5.0.0-f5565b4c (PR #15): Eldervale !spells bicimi (yuzde mana), tek/alan ayrimi canavar hasarindan. Knight + paladin listeleri spec/fixtures.
- PR #16: takipciler buyu atmiyor: yuzde mana, bildirimsiz custom buyu etkisiz sayilmasi, gevsek "level" eslesmesi, exhausted yagmuru; panelde "bekliyor:" teshisi. Oyunda test bekleniyor.
- Druid + sorcerer !spells listeleri spec/fixtures (38'er buyu); Wild Growth ve parti buyuleri (*mas sio) oto saldiridan cikarildi.
- Tam otomatik rotasyon (65_auto yeniden): pot/rune 8.6 id, utamo vita (mage/druid hep, pala %30), haste herkes, knight taunt, 1 canavar tek / 2+ alan, buff (kendine/takima), lider de; 60_spells ve druid heal'i listeden seviye kontrolu. Oyunda test bekleniyor.
- Gezgin: PZ'den canavara yuruyerek cikar, ulasilamayan hedefi 8 sn sonra birakir, uzak sinire beklemeden gider (goTo maxPath). Oyunda test bekleniyor.
- Kayip takipci uzun yol (LocalPlayer:autoWalk), olunce yeniden giris + tapinaktan donus (25_revive), gecis kaydi 20. Oyunda test bekleniyor.
- Oyun ekranindan: vocation 0 -> config rolu; CaveBot.isOn hatasi pcall; PZ cikisi ogrenilen PZ kareleri/rengiyle; teleport sonrasi gezgin devam; slow macro azaltildi.
- Gezgin: olu canavar bolgesi isisi silinir (ping-pong yok), takilinan hedef katlanan sure, iptal edilen saldiri dongusu, gereksiz sinir aramasi. Oyunda test bekleniyor.
- Mana/heal rune: cantadaki bilinmeyen esyaya bir kez look, adindan tanir ve basar (56_identify). Gezgin: canavari kovalarken PZ'ye girince karsiya gecer (gir-cik dongusu yok), PZ'den gecen hedefe devam. Oyunda test bekleniyor.
- Saldiri: hep en guclu (1 canavar tek, 2+ alan, yaricapa gore UE), dalga yok, bekleme "exhausted"tan ogrenilir. Esya: oyun basinda canta ac-bak-kapat, kapali cantadan hotkey kullanim (UH/MR). Oyunda test bekleniyor.
- Olum: baglanti kapaninca bot temizlenir; yeniden giris global scheduleEvent ile. Portal rota hafizasi (P.store.routes) + Dijkstra planlayici, tapinaktan portallarla donus. Gezgin: minimap sorgusu ~8x az, 127 adim siniri. Takip araligi 50 ms. Oyunda test bekleniyor.
