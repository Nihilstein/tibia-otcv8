# Durum / hafiza (oturumlar arasi)

## Kullanici tercihleri
- Turkce, kisa, dusuk token. Sonuc en fazla 3 madde.
- Tek ana karakter (lider, genelde knight/tank) oynar; diger 3 karakter (druid heal, paladin + sorcerer buff/hasar) otomatik.
- 4 client ayni PC'de -> dosya senkronu; lider avda CaveBot/TargetBot kullanir, diger yuruyusler elle.
- Sunucuda ozel buyuler var (exeta max res, utito mage, spirit/mage/holy bless...). Ozellikler sonradan modul olarak eklenebilir olmali.

## Sunucu
- Eldervale: https://eldervale.online — bulut ag ayarlarinda erisim yok (HTTP 403). Kurallar/buyu listesi kullanicidan bekleniyor.

## Kaldigimiz is
- Depo: Nihilstein/tibia-otcv8. Kurulum PR'i (taslak): https://github.com/Nihilstein/tibia-otcv8/pull/1 — CI yesil.
- Party Controller 5.0.0 (bot/): senkron, parti, takip (AUTO/STACK/LINE/CHAIN/SPREAD/STOP, kat/teleport, kapi), hedef senk, druid heal, kural tabanli buyu, panel. Simulasyonda test edildi; **oyunda henuz denenmedi**.
- Online guncelleme (`bot/party/updater.lua`): uzak `party/manifest.json` (djb2 hash, `scripts/manifest.py`, check.sh zorunlu tutar) -> degisen dosyalar -> hash tutarsa yedekle+yaz -> diskteki surum degisince tum clientler `reload()`. Varsayilan adres: `raw.githubusercontent.com/Nihilstein/tibia-otcv8/main/bot/` -> **depo gizli oldugu icin 404**; kullanici karari bekleniyor (depoyu ac / ayri acik dagitim deposu). Testler: `spec/update_spec.lua`.
- Gelistirme dongusu: kullanici hata/log yazar -> kirmizi test -> duzelt -> check.sh -> PR -> main'e merge -> oyunda "Guncelle".
- Oyunda dogrulanacak: online guncelleme (gercek HTTP, reload), kapi acma, ladder/ip gecisi, ozel buyu sozcukleri, BotServer yedegi.
- Sonraki: loot (box/orb), NPC senk (hi -> report -> task), ekran ikonlari.

## Kullanicidan beklenen (surum dogrulamasi icin)
1. vBot config klasorundeki `vBot/version.txt` ve `_Loader.lua`.
2. Istemci surumu: oyunda bot konsoluna `info(g_app.getVersion() .. " " .. g_game.getClientVersion())` yazdirip ciktisi.
3. Calisan bir script ornegi (or. onceki Party Controller V4.4.10) -> `examples/` altina.
4. Eldervale buyu listesi / kurallar (site metni).
