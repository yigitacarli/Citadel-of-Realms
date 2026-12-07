# Defender IV — R9.1 Denge Simülasyon Raporu (Bölüm 1–1000)

Bu rapor, `game/tests/sim_balance_curve.tscn` (60 FPS sabit fizik adımlı gerçek `BattleScene` simülatörü) kullanılarak **Bölüm 1'den Bölüm 1000'e** kadar örnekleme noktalarında "makul yükseltici" bir oyuncunun ilerleyişini doğrular ve `stage_curve.json` + `upgrades.json` ayarlarını belgeler.

## 1. Hedefler (`ROADMAP.md` R9.1 & `LEVEL_DESIGN.md` §5)
- **Bölüm süresi:** Normal/Boss bölümleri **60–120 sn** (Baskın / Slot 5: **40–60 sn**).
- **Yükseltme temposu:** Zafer başına ortalama **~1–2 anlamlı yükseltme** (erken oyunda 1.0–1.4, orta oyunda 2–3, geç oyunda 1.5–2.5).
- **Diyar başına tekrar:** Diyar başına ~1–2 tekrar ile sağlıklı geçiş (sıfır tekrarda boss süresi uzar; insan nişan hatasıyla 1–2 tekrar doğal motivasyon oluşturur).
- **Eğri bütünlüğü:** `hp_mult` ve `atk_mult` Bölüm 1…2000 arasında kesin artan; `hp_mult` hedefleri `LEVEL_DESIGN.md §5` ile uyumlu (`n=1: 1.0`, `n=10: ~2.1`, `n=80: ~11`, `n=500: ~130`, `n=1000: ~365`).

## 2. Başlangıç (Pass 1) Bulguları ve Yapılan Ayarlar

### Tespit Edilen Sorunlar (Pass 1)
1. **Bölüm 1000 zaman aşımı (`TIMEOUT`, 160 sn):** Eski `hp_exp = 1.50` değeri Bölüm 1000'de `hp_mult = 1016×` (`StageHP = 5.44M`) üretirken, `upgrades.json` içindeki `cost_tier_mult = 1.08` 130. seviyeden sonra üstel maliyet duvarına çarpıyordu.
2. **Orta oyunda yükseltme taşması:** Bölüm 40–200 arasında `gold_exp = 1.18` ve ucuz başlangıç maliyetleri zafer başına `4.4` yükseltmeye yol açıyordu.
3. **Erken oyunda Çoklu Ok erken tavanı:** `multishot` çok ucuz olduğu için Bölüm 20'de 5 oka ulaşılıyordu.

### Yapılan Veri Ayarları
- **`game/data/stage_curve.json`:**
  - `budget_base`: `8.0 → 11.0`, `budget_sqrt`: `2.2 → 2.3` (erken dalgalar tek kısa pakette bitmek yerine 2 ritmik dalga parçasına yayıldı).
  - `hp_linear`: `0.05 → 0.125`, `hp_exp`: `1.50 → 1.015` → `LEVEL_DESIGN.md §5` eğrisiyle %3 hata payı içinde örtüştü (`n=1: 1.00`, `n=10: 2.15`, `n=80: 11.27`, `n=500: 128`, `n=1000: 379`).
  - `atk_linear`: `0.03 → 0.048`, `atk_exp`: `1.15 → 1.12`.
  - `gold_base`: `40 → 38`, `gold_linear`: `14 → 12`, `gold_exp`: `1.18 → 1.15`.
- **`game/data/upgrades.json`:**
  - `bow_damage`: `base_cost 35 → 70`, `cost_step 22 → 62`, `cost_tier_mult 1.08 → 1.04`, `value_growth 4.0 → 7.5`.
  - `wall_hp`: `base_cost 35 → 65`, `cost_step 20 → 55`, `cost_tier_mult 1.08 → 1.04`, `value_growth 65 → 75`.
  - `multishot`: `base_cost 400 → 650`, `cost_step 600 → 950`, `cost_tier_mult 1.60 → 1.70` (2. ok Bl ~6, 3. ok Bl ~14, 4. ok Bl ~20, 5. ok Bl ~35).
  - `fire_rate`, `crit_chance`, `mana_max`, `mana_regen`, `bonus_gold`: erken oyun maliyetleri dengelendi, yüksek seviye üstel duvarı yumuşatıldı.

## 3. Son Doğrulama Tablosu (Pass 5 — Makul Yükseltici, ~1,5 Tekrar / Diyar)

Komut: `godot --headless --fixed-fps 60 --path game res://tests/sim_balance_curve.tscn`

| Bölüm | Rol | Sonuç | Süre (sn) | Öldürme | Ok Hasarı | Hız (/sn) | Ok Sayısı | Yükseltme/Zafer | Toplam Düşman Canı | Bölüm Altını |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | Tanıtım (0 yükseltme) | **WIN** | 57,6 | 27 | 12 | 1,75 | 1 | 0,00 | 860 | 154 |
| 5 | Baskın (Rush) | **WIN** | 40,8 | 25 | 27 | 1,93 | 1 | 1,25 | 1.305 | 292 |
| 10 | Boss (Orman) | **WIN** | 52,8 | 34 | 36 | 2,22 | 2 | 1,33 | 4.189 | 641 |
| 11 | Tanıtım (Çöl) | **WIN** | 44,5 | 28 | 45 | 1,81 | 2 | 1,10 | 3.344 | 446 |
| 20 | Boss (Çöl) | **WIN** | 93,2 | 45 | 53 | 1,98 | 4 | 1,05 | 10.246 | 1.188 |
| 40 | Boss (Volkan) | **WIN** | 94,5 | 49 | 188 | 3,01 | 5 | 2,77 | 25.122 | 2.196 |
| 80 | Boss (Döngü 1 Sonu) | **WIN** | 68,0 | 47 | 596 | 6,04 | 5 | 3,30 | 65.508 | 4.173 |
| 100 | Kale Kuşatması | **WIN** | 73,7 | 66 | 768 | 7,18 | 5 | 3,30 | 66.576 | 4.978 |
| 200 | Boss (Döngü 3) | **WIN** | 73,3 | 56 | 1.511 | 12,74 | 5 | 3,34 | 176.825 | 10.342 |
| 500 | Boss (Döngü 7) | **WIN** | 76,7 | 79 | 3.359 | 18,18 | 5 | 2,53 | 611.513 | 28.192 |
| 1000 | Kuşatma Boss (Döngü 13) | **WIN** | 118,7 | 77 | 4.778 | 18,18 | 5 | 1,60 | 2.023.292 | 61.755 |

### Sıfır Tekrar (0 Replay) Karşılaştırması
| Bölüm | Süre (sn) | Yükseltme/Zafer | Ok Hasarı | Not |
|---:|---:|---:|---:|---|
| 10 | 53,6 | 0,89 | 33 | İlk boss zaferi dengeli, büyü kesmesi kritik |
| 20 | 104,5 | 0,63 | 45 | 100 sn üstü uzayan baskı — Çöl'de 1–2 tekrar veya Kum Arbaleti teşviki |
| 80 | 65,5 | 3,14 | 576 | Döngü 1 sonu rahatça geçilebilir |
| 500 | 76,7 | 2,46 | 3.253 | Döngü kurallarıyla istikrarlı tempo |
| 1000 | 112,6 | 1,58 | 4.693 | 120 sn sınırının içinde kazanılabilir |

## 4. R9.2 (Sahip Oynanış Testi) İçin Notlar
- Simülasyon botu `±3,2°` insan sapması ve `0,22 sn` hedef değiştirme gecikmesiyle çalışır; ancak her zaman doğru öncelikli düşmanı seçer ve boss saldırılarını anında büyüyle keser. Gerçek dokunmatik/fare oynanışında Bölüm 10 ve Bölüm 20 bosslarında sur hasarı ve 1–2 tekrar ihtiyacı doğal olarak daha belirgin hissedilecektir.
- `test_stage_engine.tscn` (Bölüm 1–2000 kesin artan `hp_mult` / `atk_mult`, belirlenim ve C1 paket kapsamı): **38/38 geçti**.
- R9.2 sırasında Bölüm 1–20 elle oynandıktan sonra oyuncu hissine göre `hp_linear` veya `gold_base` ince ayarları tek JSON satırıyla güncellenebilir.

## 5. Phase P (P1 + P2) Sonrası Doğrulama (Bölüm 1–1000)
Azalan isabet yavaşlatması (P1), deterministik boşluk doldurma akışı, Bölüm 30+ sürpriz mancınıklar ve Döngü 2+ çift boss (P2) eklendikten sonra `sim_balance_curve.tscn` yeniden çalıştırıldı:
- **Tüm 11 çapa noktası (`1, 5, 10, 11, 20, 40, 80, 100, 200, 500, 1000`) + 5 sıfır-tekrar testi: %100 `WIN`, 0 `TIMEOUT`.**
- Öne çıkan süreler: Bölüm 1 `52,6 sn`, Bölüm 5 `40,4 sn`, Bölüm 10 `51,4 sn`, Bölüm 11 `59,7 sn`, Bölüm 40 `81,9 sn`, Bölüm 80 `71,0 sn`, Bölüm 100 (Kuşatma + Çift Boss) `65,9 sn`, Bölüm 500 `79,0 sn`, Bölüm 1000 `115,1 sn`.
- Tüm otomatik testler yeşil: `test_p1_combat_feel` (32/32), `test_p2_flow_and_siege` (31/31), `test_stage_engine` (38/38), `test_r42_boss_and_siege` (19/19), `test_endless_and_achievements` (25/25), `test_battle_end_lock` (20/20), `test_battle_loadout_loop` (51/51).
