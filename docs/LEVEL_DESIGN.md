# Bölüm Tasarımı — "Sonsuz Sefer" Motoru ve İçerik Yazım Kılavuzu

Bu belge, bölümlerin nasıl üretildiğini ve **yeni içerik paketinin nasıl yazılacağını** tanımlar. İçerik ekleyen her ajan bu belgeye uyar. Tüm sayılar bizim dengemizdir. Referans APK'lardan tablo kopyalanmaz.

## 1. Hedef
- Bölüm sayısında üst sınır yoktur (1 … 1000+).
- Her bölüm **elle tasarlanmış parçalardan** kurulur, rastgele can şişirmesi yapılmaz.
- Her bölümün bir **rolü** vardır, oyuncu 5. bölümle 9. bölümün farkını hisseder.
- **Belirlenimci:** Aynı bölüm numarası her seferinde aynı bölümü üretir. Bu sayede tüm bölümler otomatik test edilebilir.
- İçerik **paketler halinde** eklenir. Motor eksik içerikle de çalışır, eldeki parçalarla devam eder.

## 2. Bölüm adresi
Bölüm numarası `n` (1'den başlar) şu şekilde çözülür:
```
cycle       = (n - 1) / 80 + 1          # 1, 2, 3 ...
realm_index = ((n - 1) % 80) / 10       # 0..7  → realms.json sırası
slot        = (n - 1) % 10 + 1          # 1..10 → ritim rolü
seed        = hash("defender4:%d" % n)  # tek kaynak, RandomNumberGenerator.seed
```
Ek işaretler: `n % 50 == 0` ise **Büyük Boss**, `n % 100 == 0` ise **Kale Kuşatması** (Büyük Boss'un yerini alır).

## 3. 10'luk ritim (`data/stage_rhythm.json`)
| Slot | Rol | Dalga | Bütçe çarpanı | Hedef süre | Not |
|---|---|---|---|---|---|
| 1 | Tanıtım | 3 | 0,80 | 60–75 sn | Diyarın imza düşmanı veya döngü kuralı önce tek başına gösterilir |
| 2 | Karışım | 3 | 0,90 | 60–80 sn | |
| 3 | Karışım | 4 | 0,95 | 70–90 sn | |
| 4 | Karışım | 4 | 1,00 | 70–90 sn | |
| 5 | **Baskın** | 2 | 1,10 | 45–60 sn | Kısa ve yoğun, `rush` etiketli parçalar. Altın ×1,5 |
| 6 | Karışım + elit | 4 | 1,05 | 75–95 sn | 1 elit garanti |
| 7 | Karışım + elit | 4 | 1,10 | 75–95 sn | 1 elit garanti |
| 8 | Karışım + elit | 5 | 1,15 | 80–100 sn | 2 elit |
| 9 | **Dayanıklılık** | 6 | 1,25 | 100–120 sn | Boss öncesi sınav, aralar kısa |
| 10 | **Boss** | 2 + boss | 1,00 | 90–120 sn | Isınma dalgaları, ardından boss ve yardımcıları |

> Slot 1'in bütçesi slot 10'dan düşüktür. Bu **kasıtlıdır** (nefes alma anı). **Düşman stat eğrisi ise asla geriye düşmez** (§5). Eski "Bölüm 10'da 65 düşman → Bölüm 11'de 39 düşman ama 2,5 kat can" uçurumu bu ayrımla çözülür.

## 4. Karşılaşma kütüphanesi (`data/encounters.json`)
Karşılaşma, 8–20 saniyelik, **bir taktik soru soran** küçük saldırı parçasıdır.

```json
{
  "id": "shield_wall",
  "name": "Kalkan Duvarı",
  "question": "Önce arkadaki okçuları vur",
  "realms": ["forest", "desert", "*"],
  "slots": [2, 3, 4, 6, 7, 8, 9],
  "min_stage": 4,
  "cost": 6,
  "duration_s": 14,
  "tags": ["armor", "ranged"],
  "spawns": [
    {"unit": "tank",   "count": 3, "lane": "mid",    "shape": "line",   "t": 0.0},
    {"unit": "ranged", "count": 2, "lane": "mid",    "shape": "column", "t": 1.5, "offset_x": 160}
  ]
}
```

| Alan | Anlam |
|---|---|
| `question` | Oyuncudan beklenen karar. **Zorunlu.** Cevabı olmayan parça kütüphaneye girmez |
| `realms` | Hangi diyarlarda çıkabileceği. `"*"` = hepsi |
| `slots` | Hangi ritim rollerinde kullanılabileceği |
| `min_stage` | Bu bölümden önce çıkmaz (öğrenme sırası) |
| `cost` | Zorluk puanı, 1–10. Bütçeden düşülür |
| `tags` | `swarm`, `rush`, `armor`, `air`, `ranged`, `support`, `pincer`, `elite_host`, `signature` |
| `unit` | Rol jetonu (`grunt`, `runner`, `flyer`, `ranged`, `tank`, `signature`) veya doğrudan düşman kimliği. Rol jetonu diyarın `formation_enemy_map` eşlemesiyle o diyarın düşmanına çevrilir |
| `lane` | `top` (230), `upper` (380), `mid` (540), `lower` (700), `bottom` (850), `spread` (eşit dağılım), `pincer` (top + bottom), `random` (tohumlu) |
| `shape` | `line` (dikey sıra), `column` (art arda), `wedge` (ok ucu), `arc` (yay), `scatter` |

`formations.json` bu dosyanın içine taşınır ve `_archive/`'e alınır.

## 5. Ölçekleme (`data/stage_curve.json`)
Bütçe (düşman sayısı ve karmaşıklık) ile stat (can ve saldırı) **ayrı** büyür.

```
budget(n)   = role_mult[slot] * min(B_MAX, B0 + B1 * sqrt(n))   # parça sayısı tavanda sabitlenir
hp_mult(n)  = (1 + H1 * (n - 1)) ^ H_EXP * cycle_hp[cycle]
atk_mult(n) = (1 + A1 * (n - 1)) ^ A_EXP
gold(n)     = G0 + G1 * (n - 1) ^ G_EXP
```
Başlangıç sabitleri (R9'da simülasyonla ayarlanır): `B0=8, B1=2.2, B_MAX=60, H1=0.05, H_EXP=1.5, A1=0.03, A_EXP=1.15`.

| n | hp_mult (yaklaşık) | Anlam |
|---|---|---|
| 1 | 1,0 | |
| 10 | 1,8 | İlk boss |
| 80 | 11 | Döngü 1 sonu |
| 500 | 130 | |
| 1000 | 365 | |

**Kurallar:**
- `hp_mult` ve `atk_mult` kesin olarak artandır (test edilir).
- Aynı anda sahnede en fazla **45 düşman** bulunur (performans tavanı). Bütçe tavanına ulaşınca zorluk stat, elit oranı ve döngü kurallarıyla büyür.
- **Ekonomi hedefi:** Ortalama bir zafer, yaklaşık **1 anlamlı yükseltme** alacak kadar altın verir. Diyar başına 1–2 tekrar gerektiren zorluk hedeflenir.

## 6. Bölüm kurma algoritması (`scripts/stage_generator.gd`)
```
func build(n) -> StageDef:
    rng.seed = seed(n)
    role = rhythm[slot(n)]
    if is_boss(n): return build_boss_stage(n)          # §8
    pool = encounters where realm ∈ realms, slot ∈ slots, min_stage ≤ n, cycle rules allow
    for w in role.waves:
        wave_budget = budget(n) * wave_weight[w]          # dalgalar sona doğru ağırlaşır
        pick encounters from pool (weighted by tag deficit) until cost ≥ wave_budget
            - aynı parça son 2 dalgada tekrar edilmez
            - bölümde aynı etiketten en fazla 2 parça (Baskın'da rush hariç)
            - slot 1 ilk dalgası: "signature" veya yeni min_stage'li parça
        apply elites (role.elites), cycle rules
        fill_wave_gaps(timed_spawns, realm, n, rng)        # belirlenimci tohumlu boşluk doldurma (P2)
        inject_surprise_siege_catapults(n, slot, w)        # Bölüm 30+ sürpriz mancınık (P2)
        gap_after = 3–5 s (dayanıklılıkta 2 s; dalga arası nefes 1,0 sn)
    return StageDef(waves, hp_mult, atk_mult, gold, atmosphere)
```
Havuz boşsa (eksik içerik) motor `realms: ["*"]` parçalarına düşer. O da boşsa en yakın diyarın parçalarını kullanır ve uyarı loglar. Bölüm asla boş kalmaz.

**Belirlenimci boşluk doldurma (Trickle Flow — P2):** Karşılaşma paketleri arasındaki ölü zaman boşlukları (`> 1,9–2,7 sn`), `StageP2Helpers.fill_wave_gaps()` ile diyarın kendi düşman havuzundan tohumlu tekil birimlerle doldurulur (`stage_id`'ye göre kademeli açılır; Bölüm 1'de yalnızca `grunt`, dalga başına tavanlı). Aynı bölüm numarası her zaman birebir aynı akışı üretir; dalgalar ve Bölüm 6+ kart seçimi korunur, dalgalar arası nefes `1,0 sn`'ye sıkılaştırılır.

## 7. Elitler
Her normal düşman elit olabilir: **can ×3, boyut ×1,25, altın renkli parlama, altın ×4** ve tohumla seçilen **1 ek özellik**:
`Kalkanlı` (ilk 3 isabeti yok sayar) · `Hızlı` (+%35 hız) · `Yenilenen` (saniyede %2 can) · `Dirençli` (durum etkileri yarı süre) · `Bölünen` (ölünce 2 küçük kopya).
Özellik adı düşmanın can çubuğunun üstünde görünür.

**C5, Döngü 6+ — Öfkeli:** Canı yarıya inen elitin saldırı hasarı kalan ömrü boyunca %35 artar. Etki bir kez tetiklenir ve can çubuğunun üstündeki `ÖFKELİ!` yazısı turuncuya döner.

## 8. Bosslar (`data/bosses.json`)
```json
{
  "id": "boss_forest",
  "realm": "forest",
  "hp": 2400, "atk": 40,
  "telegraph": {"attack": "root_slam", "windup_s": 1.6, "warning": "ground_ring"},
  "weak_window": {"trigger": "during_windup", "effect": "interrupt_by_spell", "bonus_damage": 1.5},
  "adds": [{"unit": "runner", "count": 3, "every_s": 12}],
  "phase2": {"at_hp": 0.5, "only_big_boss": true, "changes": {"attack_speed": 1.3, "adds_every_s": 8}},
  "trophy": "trophy_forest"
}
```
- **Her bossun** en az 1 okunur saldırı hazırlığı, 1 zayıf anı ve `bosses.json` içinde tanımlı **4 kişilikten biri (P4)** vardır: `barrier` (büyüyle kırılan `%55` ön kalkan), `dasher` (ani ileri atılım), `summoner` (sık takviye çağrısı) ve `barrage` (3'lü parabolik topçu salvosu).
- **Özel Düşman Arketipleri (P4):** Karşılaşma kayıtları (`encounters.json`) isteğe bağlı `"archetype"` alanı taşıyabilir: `hopper` (zıplayarak hendeğin üstünden atlayan akıncı) ve `seed_turret` (orta sahada kök salıp mermi atan tohum-kule).
- **Büyük Boss** (`n % 50 == 0`): `phase2` etkinleşir, can ×1,6.
- **Döngü 2+ Çift Boss (P2):** Döngü 2 ve sonrası tüm boss bölümlerinde (`n ≥ 90`, `slot == 10`) ana bossun yanında başka bir diyardan tohumla seçilen `0,55×` canlı bir **Muhafız Boss** (`escort_boss`) çıkar; ana boss düşünce Boss Can Çubuğu kesintisiz olarak hayattaki muhafıza geçer.
- **Kale Kuşatması (`n % 100 == 0`) ve Bölüm 30+ Sürpriz Mancınıklar (P2):**
  - `n % 100 == 0`: sahnenin gerisinde 2 mancınık + iki cepheden (`pincer`) saldırı + bölüm diyarının bossu; mancınıkları yıkmak `+2 elmas` verir.
  - Bölüm 30 ve sonrası (100'ün katı olmayan bölümlerde): Bölüm 30 açılışında, Slot 8 (`n ≥ 38`) ve Slot 9 (`n ≥ 39`, `n ≥ 70` için 2 adet) son dalgalarında sürpriz **Kuşatma Mancınıkları** çıkar. Mancınıklar parabolik ateşli kaya fırlatır, büyülere karşı **`1,9×` kırılgan**dır (`KUŞATMA KIRILDI!`) ve yıkıldıklarında bonus altın verir.
- Diyar bossu ilk kez yenilince kupası kazanılır (`trophies.json`).

## 9. Döngüler (`data/cycles.json`)
```json
{"cycle": 2, "name": "Gece", "atmosphere": {"tint": "#5a6a9a", "particles": "fireflies", "darkness": 0.35},
 "rules": ["elites_in_pool"], "hp_bonus": 1.15}
```
**Kural kataloğu** (her kural kod içinde ayrı ve küçük bir fonksiyondur):
| Kural | Etki |
|---|---|
| `elites_in_pool` | Karışım bölümlerinde de elit çıkar (%10) |
| `cross_realm_mix` | Parçaların %25'i diğer diyarların havuzundan gelir |
| `boss_phase2_all` | Tüm bosslar ikinci aşama kazanır |
| `shielded_variants` | Tank ve ranged düşmanlar ön kalkan taşır (önden %50 azaltma) |
| `fog` | Sağ %35'lik bölgede düşmanlar silik görünür |
| `haste` | Tüm düşmanlar +%10 hız |
| `regen_aura` | Destek düşmanları çevresini iyileştirir |
| `long_range` | Normal menzilli düşmanlar surdan 110 tasarım pikseli daha uzakta durup ateş eder. Boss, mancınık ve tohum-kulelerin saldırı mesafesi değişmez. |

**Takvim:** Döngü 2 Gece (`elites_in_pool`) · 3 Fırtına (`cross_realm_mix`) · 4 Kan Ayı (`boss_phase2_all`) · 5 Sis (`fog` + `shielded_variants`) · 6+: Atmosferler sırayla döner. Bölüm tohumu havuzdan 2 farklı kural seçer. Bu havuzda `haste`, `regen_aura` ve C5'in `long_range` kuralı da bulunur.

Diyar sur ve arka plan çizimleri döngülerde **aynen kullanılır**. Fark atmosfer katmanından gelir (`realm_atmosphere.gd`).

## 10. Sonsuz Mod
Aynı kütüphaneyi kullanır. Her 5 dalgada bir diyar ve boss döner, her 2 dalgada bir kart seçimi sunulur. **Dalga 15 sonrası Öfke (Enrage — P2):** 15. dalgadan sonra düşman canı ve saldırısı belirgin biçimde dikleşir (`enrage: true`, HUD başlığında `ÖFKE` uyarısı) böylece koşular sonsuza dek sürüklenmek yerine heyecanlı bir doruğa ulaşır. Rekor yereldir.

## 11. Otomatik doğrulama (`tests/test_stage_engine.gd`)
Her içerik paketi şu testleri geçmeden commit edilmez:
1. **Belirlenim:** `build(n)` iki kez çağrılınca aynı sonucu verir (n = 1, 77, 1234).
2. **Geçerlilik:** n = 1…2000 için her bölümde en az 1 dalga var, boş dalga yok, tüm düşman kimlikleri `enemies.json`'da tanımlı ve sahneleri mevcut. Boss bölümünde boss var.
3. **Süre:** Tahmini süre rol aralığında (±%15).
4. **Eğri:** `hp_mult` ve `atk_mult` kesin olarak artan. Aynı roldeki bölümlerin bütçesi geriye düşmüyor.
5. **Çeşitlilik:** Ardışık 10 bölümde en az 6 farklı karşılaşma kullanılmış.
6. **Rapor:** Diyar başına parça sayısı ve hiç seçilmeyen parçalar listelenir (uyarı olarak).

## 12. Yeni karşılaşma yazım kontrol listesi
- [ ] `question` alanı tek cümlede oyuncudan ne beklendiğini söylüyor.
- [ ] Cevabı, o bölümde oyuncunun **erişebildiği** bir araçla mümkün (açılım takvimine bak, GDD §8).
- [ ] `cost`, benzer parçalarla karşılaştırılarak verildi (§13 referans tablosu).
- [ ] Adı Türkçe ve özgün. Sayılar bizim.
- [ ] Bir kez elle oynandı (debug "bölüme atla" ile).
- [ ] `test_stage_engine` geçiyor.

## 13. Maliyet referansı
| Parça | cost |
|---|---|
| 5 grunt, düz sıra | 2 |
| 4 runner, pincer | 3 |
| 3 flyer, yay | 3 |
| 3 tank + 2 ranged | 6 |
| 10 grunt sürü + 2 ranged | 7 |
| Elit tank + 4 grunt kalkanı | 8 |

## 14. İçerik paketi şablonu
Her paket = 1 ROADMAP maddesi = 1 commit (`feat(C1): content pack 1 — forest & desert`).
- **Paket 1 (C1):** Orman + Çöl: diyar başına 10 parça (2'si `signature`), 2 boss (§8 tam), 2 kupa, elit sistemi.
- **Paket 2 (C2):** Zirve, Volkan, Mezarlık: diyar başına 10 parça, 3 boss, Büyük Boss 50.
- **Paket 3 (C3):** Buhar, Siber, Kozmik: diyar başına 10 parça, 3 boss. Döngü 1 tamam.
- **Paket 4 (C4):** Döngü 2–3 kuralları ve atmosferleri, Kale Kuşatması (100), +10 karma parça.
- **Paket 5 (C5):** Bölüm 401'den itibaren 10 diyarlar arası karma parça, Uzun Menzil döngü kuralı ve Öfkeli elit özelliği. Bu bölümlerde seçilen kurallar sefer haritasındaki bölüm kartında gösterilir.
- **Paket 6+ (C6…):** Her biri 1 döngü kuralı + 8–12 yeni parça + 1 yeni elit özellik.
