# UX Akışı — Defender IV v2

Bu belge oyundaki her ekranın **neyi gösterdiğini, hangi butonların olduğunu ve hangi kurallara uyduğunu** tanımlar. Tasarım nedenleri için [GDD.md](GDD.md).

## 1. Genel kurallar (tüm ekranlar)
| Kural | Değer |
|---|---|
| Açılıştan savaşa | En fazla **2 dokunuş** (Ana Menü → OYNA) |
| Ekran başına sekme | En fazla **1 sıra kategori**, iç içe sekme yok |
| Dokunma hedefi | En az **96×96 px** (1920×1080 tabanında), butonlar arasında ≥ 16 px boşluk |
| Yazı boyutu | Gövde metni ≥ **22 px**, rakamlar ≥ 24 px. 1280×720'de okunur olmalı |
| Tek el | Ana eylem butonları ekranın **alt yarısında veya sağında** olmalı |
| Kilitli içerik | Gizlenir. Sadece **bir sonraki** açılım "Bölüm X'te açılır" olarak görünür |
| Geri | Her ekranda sol üstte "←" bulunur. Android geri tuşu ve Esc aynı işi yapar |
| Onay | Sadece geri alınamayan eylemler onay ister: savaştan çık, kaydı sıfırla, elmas harca |
| Görsel dil | Mevcut karanlık fantezi UI kiti (`fortress_style.gd`, `ui_theme.tres`). Varsayılan Godot görünümü kullanılmaz |
| Dil | Arayüz metinleri Türkçe. Metinler ileride çeviri için tek yerde toplanır |

## 2. Ekran haritası
```mermaid
flowchart TD
    BOOT[Açılış] --> MENU[Ana Menü]
    MENU -->|OYNA| BATTLE[Savaş]
    MENU -->|Mağaza| SHOP[Mağaza]
    MENU -->|Harita| MAP[Sefer Haritası]
    MENU -->|ikon| ACH[Başarımlar ve Kupalar]
    MENU -->|ikon| SET[Ayarlar]
    MAP -->|bölüm düğmesi| CARD[Bölüm Kartı]
    CARD -->|Savaş| BATTLE
    MAP -->|Sonsuz kapısı| BATTLE
    BATTLE -->|Duraklat| PAUSE[Duraklat Menüsü]
    BATTLE -->|dalga bitti, Bl 6+| PICK[Kart Seçimi]
    PICK --> BATTLE
    BATTLE --> RESULT[Sonuç]
    RESULT -->|Sonraki / Tekrar| BATTLE
    RESULT -->|Mağaza| SHOP
    RESULT -->|Harita| MAP
    SHOP -->|Savaş| BATTLE
```

## 3. Ekranlar

### 3.1 Ana Menü (`scenes/ui/main_menu.tscn`)
```
┌──────────────────────────────────────────────────────────────┐
│ [LOGO]                                    🪙 12.400   💎 85    │
│                                                              │
│                (diyar arka planı, kale silueti)              │
│                                                              │
│   ┌──────────────────────┐                                   │
│   │   OYNA               │   ← en büyük, parlayan buton       │
│   │   Bölüm 137 • Çöl    │                                   │
│   └──────────────────────┘                                   │
│   [ Mağaza ]  [ Harita ]                       [🏆] [⚙]       │
└──────────────────────────────────────────────────────────────┘
```
- **OYNA:** `GameState.next_stage` bölümünü doğrudan başlatır. Altında bölüm no ve diyar adı yazar.
- **Mağaza:** Bölüm 1 zaferinden önce gizlidir. Yeni bir şey alınabiliyorsa kırmızı nokta görünür.
- **Harita:** Bölüm 10 zaferinden önce gizlidir.
- **🏆 Başarımlar ve Kupalar**, **⚙ Ayarlar:** Küçük ikonlar. Alınabilir ödül varsa 🏆 üzerinde nokta görünür.
- **Debug:** Test butonları (kaynak ekle, tüm bölümleri aç, bölüme atla) sadece `OS.is_debug_build()` iken ve sadece ⚙ altında görünür.
- **İlk açılış:** Yeni kayıtta sadece OYNA görünür.

### 3.2 Savaş (`scenes/battle/battle.tscn`)
```
┌──────────────────────────────────────────────────────────────┐
│[⏸] 🪙 1.240 💎 85     Bölüm 14 • Kızıl Çöl   [■■■■■□□□] Dalga 3/5 │
│▓▓                                         (boss varsa can çubuğu)│
│▓▓ [kule]                                                     │
│▓▓                                                            │
│▓▓ [ARBALET]  ~~hendek~~         ← savaş alanı →     düşmanlar │
│▓▓                                                            │
│▓▓ [kule]                                                     │
│[Sur ████████░░]                              [⚡] [🔥] [❄]    │
│[Mana ██████░░░░]                                              │
└──────────────────────────────────────────────────────────────┘
```
- Basılı tutunca nişan ve ateş. Büyü düğmesinden savaş alanına sürükleyince önizleme halkası çıkar. Düğmeye geri bırakınca iptal olur.
- Büyü düğmesi: simge + radyal soğuma dolumu + mana yetmiyorsa gri. Metin sayaç gösterilmez.
- Dalga çubuğu **dalga içinde** de ilerler (kalan düşman oranı).
- Boss gelince üstte boss adı ve can çubuğu belirir. Saldırı hazırlığında ekranda uyarı simgesi görünür.
- İlk 3 ipucu (nişan, büyü sürükleme, kart seçimi) birer kez gösterilir, sonra kaydedilir ve tekrar çıkmaz.

### 3.3 Duraklat menüsü (katman)
Butonlar: **Devam Et** (büyük), **Yeniden Başla**, **Ayarlar**, **Çık**.
Çık onay ister: *"Savaştan çıkılsın mı? Şu ana kadar toplanan 🪙 340 altın korunur."*
Uygulama arka plana geçince (`NOTIFICATION_APPLICATION_FOCUS_OUT` / `PAUSED`) bu menü otomatik açılır.

### 3.4 Kart Seçimi (katman, Bölüm 6+)
3 büyük kart yan yana (simge, ad, tek cümle etki). Birine dokununca seçilir, savaş 0,5 sn sonra devam eder. Seçim sırasında savaş tamamen durur.

### 3.5 Sonuç (`scenes/ui/result_screen.tscn`)
```
┌────────────────────────────────────────┐
│          ZAFER!     ★ ★ ☆              │
│   🪙 +420   (öldürme 260 + bölüm 160)   │
│   💎 +3     (ilk 3 yıldız)              │
│  ┌──────────────────────────────────┐  │
│  │ YENİ AÇILDI: Üst Kule Yuvası      │  │  ← en fazla 1 kart
│  └──────────────────────────────────┘  │
│ [Tekrar]   [Mağaza]   [ SONRAKİ ▶ ]     │
└────────────────────────────────────────┘
```
- Zaferde en büyük buton **Sonraki**, yenilgide **Tekrar** olur.
- Yenilgide bir ipucu satırı gösterilir: *"Sur Canı'nı yükseltmeyi dene"*. İpucu, yenilginin nedenine göre seçilir (zayıf hasar, düşük can, uçanlar vb.).
- Gösterilen altın = kayda geçen altın. Çift sayım olmaz.
- Kupa kazanıldıysa "Yeni açıldı" kartı yerine kupa kartı gösterilir.

### 3.6 Mağaza (`scenes/ui/shop_screen.tscn`)
```
┌──────────────────────────────────────────────────────────────────┐
│ ←              MAĞAZA                 🪙 12.400  💎 85   [Savaş ▶] │
├──────────┬───────────────────────────────┬───────────────────────┤
│ ARBALET  │ [Avcı ✓] [Fırtına] [Kum] [🔒]  │  KUM ARBALETİ   Sv 12 │
│ BÜYÜ   • │                               │  (büyük simge)        │
│ KALE     │                               │  Zırhın %40'ını deler │
│ GÜÇLEN.  │                               │  Hasar   86 → 90      │
│          │                               │  [ YÜKSELT 🪙 1.800 ] │
│          │                               │  [ KUŞAN ]            │
└──────────┴───────────────────────────────┴───────────────────────┘
```
- **Sol:** 4 kategori, dikey. Kilitli kategori gizlenir. Alınabilir bir şey varsa kategoride nokta görünür.
- **Orta:** Eşya kartları. Durumlar: *kuşanılmış (✓)*, *sahip*, *alınabilir (fiyat)*, *kilitli (sadece bir sonraki: "Bölüm 21")*. Daha sonraki kilitli eşyalar gizlenir.
- **Sağ:** Seçili eşyanın ayrıntısı: tek cümle özellik, **şimdiki → sonraki** değer, büyük eylem butonu.
- **Eylem butonu sırası:** Sahip değilse **SATIN AL**, sahipse **YÜKSELT**, ayrıca kuşanılmamışsa **KUŞAN**.
- **Kale kategorisi:** Üstte kale çizimi ve 3 yuva (üst kule, alt kule, hendek). Yuvaya dokununca orta liste o yuvanın seçeneklerini gösterir. Sur kartı Sur Canı seviyesini ve bir sonraki kademeyi gösterir.
- **Büyü kategorisi:** Üstte 3 büyü yuvası. Kuşan'a basınca seçili yuvaya takılır, yuva doluysa yer değiştirir.
- **Güçlendirme:** 8 stat kartı, 2 sıra × 4. Her kartta seviye, değer ve fiyat yazar. Basılı tutunca art arda alım yapılır.
- Satın alma ve yükseltme anında kaydedilir, altın sayacı animasyonla düşer.

### 3.7 Sefer Haritası (`scenes/ui/campaign_map.tscn`)
```
┌──────────────────────────────────────────────────────────────┐
│ ←   DÖNGÜ 1 ▾        KIZIL ÇÖL (2/8)          [Son bölüme git] │
│   ◀   ①─②─③─④─⑤─⑥─⑦─⑧─⑨─[☠ 20]    ▶                         │
│      ★★★ ★★☆ ★★★ ...  (kilitli düğümler karartılmış)          │
│                                     [Sonsuz Mod  Rekor: 42]  │
└──────────────────────────────────────────────────────────────┘
```
- Her sayfa 1 diyar ve 10 düğümdür. Sağa ve sola kaydırılır. Boss düğümü büyüktür.
- Döngü seçici (▾) sadece açılmış döngüleri gösterir.
- Düğüme dokununca **Bölüm Kartı** açılır: düşman önizlemesi (3 simge), ritim rolü ("Baskın", "Boss"), ödül, **Savaş** butonu ve "Mağaza" kısayolu.

### 3.8 Başarımlar ve Kupalar (katman)
Üstte 8 kupa yuvası (kazanılmayan gölge olarak görünür). Altında başarım listesi, alınabilir olanlar en üstte, "Al" butonuyla.

### 3.9 Ayarlar (katman)
Müzik ve efekt sesi kaydırıcıları, dil, titreşim (mobil), "Kaydı Sıfırla". Sıfırlama çift onay ister: ikinci onayda "SIFIRLA" yazmak gerekir.

## 4. "Yeni" işareti kuralları
- Kırmızı nokta sadece **eyleme dönüşebilir** bir şey varsa görünür: ödül alınabilir veya yeni eşya satın alınabilir.
- Yeni açılan sistem ilk girişte bir kez parlar, sonra işaret kalkar (`GameState.seen_flags`).
- Aynı anda en fazla 2 işaret görünür.
