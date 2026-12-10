# AGENTS.md — OTClientV8 / vBot Lua gelistirme kurallari (tum ajanlar icin)

## Iletisim
- Turkce, kisa. Once sonuc. Son mesaj en fazla 3 madde: **ne degisti**, **hangi test gecti**, **engel** (varsa).
- Uzun terminal ciktisi yapistirma; `rtk` (hook ile otomatik) ve `scripts/check.sh` kisa cikti verir.
- Bir sey iddia etmeden once ilgili dosyayi ve hata satirini oku.

## Komutlar
- Kurulum (yeni bulut oturumu, idempotent): `scripts/setup-cloud.sh`
- Tum kontroller: `scripts/check.sh` (StyLua + luacheck + LuaLS + busted). Bicim duzelt: `scripts/check.sh --fix`
- Referans kaynaklar: `scripts/fetch-refs.sh` -> `.refs/` (sabit commit'ler `scripts/versions.env`)
- API ara: `scripts/api.sh <regex>` · API dogrula: `python3 scripts/verify-api.py --write`
- Tip tanimlari yenile (referans degisince): `python3 scripts/gen-types.py`
- Oyuna paket: `scripts/pack.sh` -> `dist/party_controller.zip`; tam config: `scripts/pack-config.sh <sunucu-config> [Ad]`

## Hedef surum
- Istemci: OTClientV8 + vBot. Kaynak surumleri ve dogrulanmis API'ler: `docs/API_NOTES.md`.
- Yeni bir oyun fonksiyonu kullanmadan once `.refs/` icinde (ayni surum) veya calisan bir ornek scriptte dogrula; bulunca `docs/API_NOTES.md` tablosunu `verify-api.py --write` ile guncelle. Dogrulanamazsa kodda `-- DOGRULANMADI` yaz ve kullaniciya oyunda test ettir.
- Kullanici sunucusu: Eldervale (https://eldervale.online). Sunucuya ozel buyu/kural bilgisi `docs/PROGRESS.md` > Sunucu.

## Lua hata ciktisi gelince
1. `docs/LESSONS.md` icinde ayni belirtiyi ara; varsa oradaki cozumu uygula.
2. Dosya:satir'i bul ve oku. Hatayi mumkunse **once kirmizi bir busted testiyle** goster (`spec/`).
3. Duzelt, `scripts/check.sh` calistir (yesil olmali).
4. Tekrar kullanilabilir bir cozumse `docs/LESSONS.md`'ye ekle: belirti / sebep / cozum / test.
5. Kullaniciya oyunda neyin denenmesi gerektigini acikca yaz (simulasyon gercek istemci degildir).

## Test kurallari
- Zamanlamaya bagli her sey sahte saatle: `spec/support/fake_otc.lua` (`W:run(ms)`), gercek bekleme yok.
- Ilgiliyse su durumlari test et: oyuncu henuz yuklenmemis (`loggedIn=false`), ayni olay iki kez, bekleme suresi / cooldown.
- Bot sandbox kurallari (metatable yok, macro >= 50 ms, callback'ler pcall'la sarili, `storage` sadece JSON): `.claude/skills/otclientv8-lua/SKILL.md`.

## Kod yapisi
- `bot/` oyundaki `bot/<config>/` klasorune aynen kopyalanir. `bot/party_controller.lua` yukleyici; `bot/party/core.lua`; ozellikler `bot/party/modules/NN_ad.lua` (alfabetik yuklenir, yeni ozellik = yeni dosya).
- `spec/` busted testleri, `types/otcv8.lua` uretilmis LuaLS tanimlari (elle duzenleme).

## Hafiza
- Kaldigimiz is, kullanici tercihleri, sunucu bilgisi: `docs/PROGRESS.md` (her oturum sonunda guncelle).
- Dogrulanmis cozumler: `docs/LESSONS.md`. Genel/tekrar kullanilabilir bilgi icin `claudeception` skill'i.
