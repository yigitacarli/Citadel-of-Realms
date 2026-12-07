# Defender IV — Çekirdek Sistem Sözleşmesi

> **GDD v2 notu (3 Aralık 2026):** §1, §2, §4 ve §5'teki savaş kapanışı kuralları geçerlidir. Değişenler: tılsımlar yerine **boss kupaları** (otomatik pasif) geldi. Sur bir eşya değil, **Sur Canı kademeleri** oldu. Evrim ve ganimet (öz, rün, anahtar, parça) kaldırıldı. Bölüm eğrisi artık 500'de bitmiyor, kurallar [LEVEL_DESIGN.md](LEVEL_DESIGN.md) §5'te. Aşağıdaki §3 ve §5'te bunlara yapılan atıflar Phase R'da güncellenecek.

Bu belge, Defender II ve Defender III'ün ortak savaş/ilerleme omurgasını temel alarak Defender IV için **tek, tutarlı ve 1'den 500'e ölçeklenen** sistem kurallarını tanımlar. Tüm sayısal değerler Defender IV için özgün olarak dengelenir; referans oyunlardan hiçbir varlık, metin, kod veya sayı tablosu kopyalanmaz.

---

## 1. Ok, Nişan ve Çoklu Atış Ritmi
- **Başlangıç ritmi:** Seviye 0 arbalet **1,85 ok/sn** (`~0,54 sn` aralık) ile ateş eder. Makineli tüfek hissi yerine her atışın ağırlığı hissedilir; `fire_rate` araştırması ve hızlı arbaletler bu ritmi anlamlı biçimde hızlandırır.
- **Atış sayacı doğruluğu ve dolum işareti:** Artan delta süresi sonraki atışa taşınır (kare hızından bağımsız tutarlı atış sıklığı); namluda hazır ok göstergesi (`NockedBoltCue`) yalnızca atış hazır olduğunda görünür.
- **Azalan isabet yavaşlatması (Diminishing Hit-Slow):** Tüm savaş hissi sabitleri `game/scripts/combat_feel.gd` (`CombatFeel`) içinde toplanır. İlk isabet `0,22 sn` boyunca azalan `%34` yavaşlatma uygular (hem yürüyüş hem saldırı bekleme süresine işler); hızlı ardışık okların düşmanı kilitlememesi için her vuruşta etki kademeli düşer (`1.0 → 0.55 → 0.25 → 0.0`, `0,90 sn` vuruşsuz kalınca sıfırlanır) ve çoklu ok katsayısıyla (`hit_scale`) ölçeklenir.
- **Yumuşatılmış itme ve saldırı iptal bağışıklığı:** İtme anlık ışınlanma yerine `0,16 sn` içinde akıcı geri kayma olarak uygulanır. Sur saldırısı sırasında `18 px` üzeri itme saldırıyı kesip düşmanı yürüyüşe döndürür; sonsuz hokkabazlığı önlemek için düşman `1,60 sn` saldırı-iptal bağışıklığı kazanır.
- **Kalkan/direnç görsel geribildirimi:** Elit kalkanı bir oku engellediğinde veya düşmanın ilgili elemente `≥ %35` direnci / ön kalkanı bulunduğunda hedef önünde kısa mavi yay parlaması (`ShieldFlashFx`) görünür.
- **Çoklu ok (Multishot) ölçeği:** Sıkı simetrik yelpaze (`2,6°` ok arası) kullanılır; tek hedefte 5× kontrolsüz hasar/itme patlamasını önlemek için ok başına güç katsayısı uygulanır:
  - `1 ok`: `%100`
  - `2 ok`: `%78`
  - `3 ok`: `%68`
  - `4 ok`: `%60`
  - `5 ok`: `%55`

## 2. Birleşik Hasar, Savunma ve Element Sözleşmesi
- **Fiziksel savunma (Zırh):** Düz çıkarma yerine **oran bazlı azaltma** kullanılır (`armor_reduction = def / (def + 20.0)`, en fazla `%80`). Böylece zırh hem Bölüm 6'daki Taş Golem'de hem Bölüm 500'de anlamlı kalır.
- **Zırh delme:** `armor_pierce` (ör. Kızıl Kum Arbaleti `%40`, Siber Lazer `%100`) efektif zırhı doğrudan düşürür.
- **4 Element Döngüsü:** `wind > earth > water > fire > wind` (`×1.5` güçlü, `×0.75` zayıf, `×1.0` nötr).
- **Ok elementi:** Oklar kuşanılan arbaletin elementini taşır (`hunter_bow: none`, `storm_bow: wind`, `sand_bow: earth`, vb.).
- **Element Komboları:** Donmuş hedefe `wind` → **KIRILMA (`×1.5`)**, `fire` → **BUHAR (`×1.35`)**. Kombo ayrıca zorunlu kritik tetiklemez; kritik yalnızca kendi olasılığıyla hesaplanır.
- **Durum direnci:** Her durum (donma, sersemletme, yanma, itme) düşmanın ilgili `status_resist` değeriyle ölçeklenir; yanma süresi bittiğinde eski DPS sıfırlanır.

## 3. Tek Donanım Özeti (`BattleLoadout`)
Savaş başında `BattleLoadout.build(GameState, DataDB)` tek bir değişmez özet üretir ve tüm savaş aktörleri yalnızca buradan beslenir:
1. **Arbalet:** Hasar, atış aralığı, ok hızı, çoklu ok sayısı ve ok başına çarpan, kritik ihtimali ve kritik hasar çarpanı, itme, element, `special_id`, evrim kademesi (`tier`).
2. **3 Aktif Büyü:** `GameState.equipped_skills[0..2]` ve `owned_skills[id]` seviyesi (`1.0 + 0.12 * (lvl - 1)` ölçekleme) + soğuma indirimi.
3. **2 Bağımsız Kule Yuvası:** `equipped_turrets[0..1]` ve `owned_turrets[id].level` (`1.0 + 0.10 * (lvl - 1)`), her kulenin kendi `fire_interval`, `damage_mult`, `splash_radius`, `element` ve `special_id` profili.
4. **Sur:** Maksimum can, düz zırh azaltması (`wall_armor`), yakın dövüş yansıtması (`wall_reflect`), dalga başı yenilenen enerji kalkanı (`wall_wave_shield`).
5. **Hendek:** `equipped_moat` (`lava_moat`, `frost_moat`, `acid_moat`) üzerinden gerçek bölge yavaşlatması (düşman hendek içindeyken aktif, çıkınca kalkar), element hasarı ve zırh eritme.
6. **Aktif Tılsımlar:** 4 yuvadan gelen savaş olay kancaları (dalga sonu iyileştirme, öldürme iyileştirmesi, kritik mana iadesi, boss hasarı, soğuma indirimi, ikinci şans).

## 4. Bağımsız Kuleler ve Bölgesel Hendek
- **Akıllı hedefleme ve havada hedef değişimi:** Kuleler kalkanlı elitlere veya kendi elementine `≥ %35` dirençli hedeflere mesafe cezası (`CombatFeel.TURRET_SHIELD_PENALTY_X`) uygulayarak önce kırılabilir hedefleri seçer. Kule mermisi havadayken birincil hedef ölürse mermi boşa gitmez; `CombatFeel.TURRET_RETARGET_RADIUS_PX` yarıçapındaki en yakın canlı düşmana yönelir.
- **Ok Kulesi (`arrow_turret`):** Hızlı, tekil hedef, doğrudan mermi, `+%15` kritik ihtimali (hızlı kurt ve uçan düşman avcısı).
- **Büyü/Element Kulesi (`arcane_turret`, `frost_turret`, `lightning_turret`, `flame_turret`, `laser_turret`):** Kendi hız, alan, element ve durum etkisi profiliyle çalışır; hareketli hedeflerde öngörülü/isabetli patlama uygular.
- **Hendek (`LavaMoat` / bölgesel hendek):** Düşman hendek bandına girdiğinde sürekli yavaşlatma uygular, çıktığında yavaşlatma kalkar; uçan düşmanlar hendekten etkilenmez. **Anti-Tank Etkileşimi (P3):** Ağır (`is_heavy`) veya yüksek zırhlı (`def ≥ 5`) kara düşmanları hendekte **`1,65×` hasar** ve geçici zırh zayıflatması alır; hendek tikleri ok isabet-yavaşlatma DR yığınını tüketmez.
- **Büyü Nişan Şekilleri ve Geometri Kademeleri (P3):** 9 büyü `point` (merkez hassasiyet bonusu), `lane` (yatay koridor), `cone` (ileri koni) ve `circle` (bombardıman dairesi) nişan kılavuzlarıyla çalışır. **Sv 10 / 25 / 50** eşiklerinde `SpellGeometry` büyü yarıçapını `+%12 / +%24 / +%36` genişletir ve zincir sıçraması, uydu meteoru, dış soğutma halkası veya artçı patlama ekler.

## 5. Kesin Savaş Kapanışı ve Ödül Sözleşmesi
- **Savaş Sonu Kilidi:** Zafer veya yenilgi kesinleştiğinde `WaveSpawner`, `Archer`, tüm `WallTurret`, `LavaMoat`, aktif düşmanlar ve havadaki mermiler anında durdurulur. Sonuç sonrası can, altın veya öldürme sayısı değişemez.
- **Altın HUD Tutarsızlığı Yok:** Savaş boyunca üst şerit `Banka + Oturum` gösterir; ödül kaydedildiği anda oturum tutarı birleştirilir, çift sayım olmaz.
- **Katmanlı Ödül:**
  - **Yenilgi:** Yalnızca öldürme altını korunur.
  - **Zafer:** Altın + Elmas + `InventoryService.roll_stage_loot()` (Diyar Özü, Evrim Rünü, Boss Anahtarı ve Tılsım Parçası) tek seferde `GameState`'e işlenir ve `ResultScreen`'de tüm kalemler gösterilir.
  - **Bölüm 10 Boss (Orman Muhafızı) Köprüsü:** İlk boss zaferi garantili Orman Özü, Evrim Rünü, Sandık Anahtarı ve Tılsım Parçası vererek oyuncuyu Bölüm 11'e hazırlar.

## 6. Bölüm 1 → 500 Sürekli Eğri ve Çapa Noktaları
- `DEV_UNLOCK_ALL_STAGES` açık bir geliştirici bayrağıdır (varsayılan `false`); ilk açılış, sıfırlama ve yükleme aynı bölüm kilidi kuralına uyar.
- Bölüm 1–10 ile 11–500 arasında yapay uçurum (`1.0 → 2.48`) kaldırılır; can ve saldırı 1'den 500'e parçalı, gerilemeyen tek bir eğride büyür (saldırı cana göre çok daha yavaş artar).
- Formasyon kalıpları, düşman varyantları (model ≠ stat) ve kesilebilir boss saldırıları bir sonraki fazda bu temel üstüne oturtulur.
