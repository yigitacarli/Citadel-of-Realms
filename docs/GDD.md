# Oyun Tasarım Belgesi (GDD) v2 — Defender IV

> **Sürüm 2.0, 3 Aralık 2026. "Sade Kale, Sonsuz Sefer" yenilenmesi.**
> Bu belge v1'in (8 diyar, 500 bölüm, 5 sütunlu Karargâh, sandık, tüccar, materyal, evrim, tılsım) yerini alır.
> Ekran ayrıntıları: [UX_FLOW.md](UX_FLOW.md). Bölüm motoru ve içerik yazımı: [LEVEL_DESIGN.md](LEVEL_DESIGN.md). Mimari: [TECH.md](TECH.md). Savaş formülleri: [CORE_SYSTEM.md](CORE_SYSTEM.md).

## 1. Oyun tek paragrafta
Sol kenardaki son kale surunu, sağdan gelen canavar dalgalarına karşı savun. Ekrana basılı tutarak düz ok atarsın, büyüleri sürükleyip bırakırsın, dalga aralarında 3 karttan birini seçersin. Kazandığın altın ve elmasla tek bir mağazadan kaleni güçlendirirsin. Bölümler bitmez. 8 diyar döngüler halinde yeni kurallarla tekrar gelir.

**Formül:** Defender III'ün dünyası, düşmanları ve görselleri + Defender II'nin sade mağazası ve akışı + bitmeyen ama tekrar etmeyen bölümler.

**Oyuncu senaryosu:** Toplu taşımada, internetsiz, yatmadan önce. "Bir bölüm daha" oyunu. Oturum 1–2 dakika. Reklam, satın alma, enerji barı ve sunucu yok.

## 2. Tasarım ilkeleri (bağlayıcı)
1. **2 dokunuşta savaş.** Ana menüde **OYNA**'ya basınca son açılan bölüm başlar.
2. **2 para birimi.** **Altın** seviye yükseltir. **Elmas** yeni eşya açar. Başka materyal, öz, rün, anahtar veya parça yoktur.
3. **Tek mağaza ekranı.** Kural: **Al → Yükselt → Kuşan.** Sandık, rastgele ödül ve tüccar yoktur.
4. **Kademeli açılım.** Bölüm 1'de sadece ok atışı vardır. Diğer her sistem belirli bir bölüm zaferinden sonra açılır (bkz. §8).
5. **Görünmeyen etki yok.** Mağazada veya kartta yazan her etki savaşta görülür ve testle doğrulanır. Çalışmayan bir özellik ya tamamlanır ya kaldırılır.
6. **Kısa oturum.** Bölüm 60–120 saniye sürer. Her bölümden sonra otomatik kayıt alınır. Uygulama arka plana geçince oyun duraklar. Oyun %100 çevrimdışıdır.
7. **Sonsuz ama anlamlı.** Bölümler elle tasarlanmış karşılaşmalardan kurulur, 10'luk bir ritmi izler ve her döngüde yeni bir kural gelir. Bölüm sayısında üst sınır yoktur. İçerik paketler halinde eklenir.

## 3. Ana döngü
```
Ana Menü ──OYNA──▶ Savaş (60–120 sn, dalga arası kart) ──▶ Sonuç
   │                                                          │
   ├──▶ Mağaza (Al / Yükselt / Kuşan) ◀───────────────────────┤
   └──▶ Sefer Haritası (diyarlar, döngüler, Sonsuz Mod) ◀─────┘
Sonuç ekranında en büyük buton: "Sonraki Bölüm".
```

## 4. Savaş
- **Görünüm:** Yatay ekran, yaklaşık 75° tepeden 2.5D. Gökyüzü yok. Sol kenarda tam boy sur var (`x = 0..280`): ortada arbalet (`y = 540`), üstte ve altta kule yuvaları (`y = 200`, `y = 880`), surun önünde hendek bandı. Savaş alanı `y = 155..930`.
- **Nişan:** Savaş alanında herhangi bir yere basılı tutunca arbalet yumuşakça döner ve düz okları otomatik atar. Bırakınca atış durur.
- **Büyü:** Yuvadan savaş alanına sürüklenir. Bu sırada canlı önizleme halkası ve hedef vurgusu görünür. Bırakınca büyü kullanılır, yuvaya geri sürüklenirse iptal olur.
- **Element:** Rüzgâr > Toprak > Su > Ateş > Rüzgâr. Okların elementi kuşanılan arbaletten gelir. Komboları: donmuş hedefe şimşek **Kırılma** yapar, ateş **Buhar** yapar.
- **Dalga kartları** (Bölüm 6'dan itibaren): Dalga bitince savaş durur, oyuncu 3 geçici karttan birini seçer. Kart sadece o bölüm için geçerlidir.
- **HUD:** Sol üstte Duraklat, Altın ve Elmas. Üstte bölüm adı, dalga çubuğu ve boss sahnedeyse boss can çubuğu. Sol altta Sur ve Mana. Sağ altta büyü yuvaları, soğuma süresi simgenin üzerinde dolum olarak görünür.
- **Duraklat menüsü:** Devam / Yeniden Başla / Çık. Çık onay ister ve "bu savaşın altını korunur" bilgisini gösterir.
- **Bitiş:** Sur canı 0 olursa yenilgi, öldürme altını korunur. Tüm dalgalar bitince zafer. Yıldız: kalan can ≥ %80 ise 3★, ≥ %40 ise 2★, değilse 1★. Sonuç belli olduğu anda düşman, mermi, kule, hendek ve ödül üretimi durur.

## 5. Mağaza (Defender II'nin gelişmiş hali)
Tek ekrandır ve 4 kategoriye ayrılır. Her eşya bir kez satın alınır (altın, değerli olanlar elmas), sonra **sadece altınla** yükseltilir. Seviye 10, 25 ve 50'de eşyanın simgesi ve savaştaki görünümü otomatik güzelleşir. Ayrı bir evrim sistemi yoktur.

| Kategori | İçerik | Kuşanma |
|---|---|---|
| **Arbalet** | 9 arbalet, her birinin tek net özelliği var (dengeli, zincir kıvılcım, zırh delici, yavaşlatan, patlayan, kritikten mana, hızlanan, delen, çeken). Diyar başına 1 + başlangıç arbaleti. | 1 |
| **Büyü** | 9 büyü (şimşek, ateş, buz aileleri + rüzgâr, deprem, hiçlik) | 3 yuva |
| **Kale** | 6 kule, 3 hendek, **Sur** | 2 kule + 1 hendek |
| **Güçlendirme** | 8 stat: Arbalet Hasarı, Atış Hızı, Çoklu Ok, Kritik, Sur Canı, Maksimum Mana, Mana Yenileme, Altın Bonusu | Pasif |

- **Seviye sınırı:** Ana statların (Hasar, Sur Canı, Mana) üst sınırı çok yüksektir, fiyat yavaş artar. Böylece Bölüm 1000'de de altın harcamak anlamlıdır. Çoklu Ok (en fazla 5) ve Kritik gibi statların doğal bir sınırı vardır.
- **Sur:** Ayrı duvar eşyaları yoktur. Surun **çizimi diyara göre** değişir (`wall_<realm>.png`). Surun **kademesi** Sur Canı seviyesine göre değişir: Sv 25'te dikenler (yakın dövüşçüye hasar yansıtma), Sv 50'de rünler (ek mana yenileme), Sv 100'de enerji kalkanı (dalga başında yenilenir). Kademeler surun üzerinde görsel katman olarak görünür. Mevcut 4 duvar çizimi mağazada kademe simgesi olarak kullanılır.
- **Boss Kupaları** (kuşanılan tılsımların yerine): Her diyar bossu ilk kez yenilince kalıcı ve otomatik bir bonus kazanılır (8 kupa, ör. "+%5 altın"). Kuşanma veya yükseltme gerekmez. Kupalar Başarımlar ekranında sergilenir.

### Ekonomi
- **Altın:** Düşman öldürme, bölüm zaferi (tekrar oynanabilir), başarımlar. Tüm yükseltmeler altınla yapılır.
- **Elmas:** Bir bölümü ilk kez 3★ ile bitirmek, ilk boss zaferi, her 100. bölüm, başarımlar. Elmas **sadece yeni eşya açmak** için harcanır. Hiçbir yükseltme elmas istemez.
- **Takılma çözümü:** Defender II'deki gibi eski bölümleri tekrar oynayıp altın biriktirmek. Tekrar ödülü ilk zaferden düşüktür ama anlamlıdır.

## 6. Sonsuz Sefer (bölüm yapısı)
Ayrıntılar ve içerik yazım kuralları için: [LEVEL_DESIGN.md](LEVEL_DESIGN.md).

**8 diyar = 1 döngü (80 bölüm):**

| # | Diyar | Bölümler (Döngü 1) | İmza tehdit | İşe yarayan cevap |
|---|---|---|---|---|
| 1 | Karanlık Orman | 1–10 | Dengeli giriş, hızlı kurtlar | Temel atış, ilk büyü |
| 2 | Kızıl Çöl | 11–20 | Zırhlı böcekler | Zırh delici, deprem |
| 3 | Donmuş Zirve | 21–30 | Buz dirençli düşmanlar | Ateş, Buhar kombosu |
| 4 | Volkanik Yarık | 31–40 | Ateş dirençli devler | Buz + şimşek, Kırılma |
| 5 | Gölge Mezarlığı | 41–50 | Dirilen ölüler, hayaletler | Alan hasarı, yakma |
| 6 | Buhar & Çark Kenti | 51–60 | Kalkanlı makineler, bombacı zeplinler | Üst kule, delen ok |
| 7 | Neon Siber Şehir | 61–70 | Hızlı dronlar, kalkan jeneratörleri | Öncelikli hedef seçimi |
| 8 | Kozmik Hiçlik | 71–80 | Işınlanan yarık yürüyücüleri | Yavaşlatma, çekme |

**Bölüm motorunun 3 katmanı:**
1. **Karşılaşma kütüphanesi:** Elle tasarlanmış, 8–20 saniyelik saldırı parçaları (ör. "Kalkan Duvarı", "Kurt Sürüsü", "Gökyüzü Baskını").
2. **10'luk ritim:** 1 tanıtım · 2–4 karışım · 5 baskın · 6–8 karışım + elit · 9 dayanıklılık · 10 boss. Her 50. bölüm **Büyük Boss**, her 100. bölüm **Kale Kuşatması**.
3. **Döngüler:** 81+ Gece, 161+ Fırtına, 241+ Kan Ayı, 321+ Sis, sonra kurallar birleşerek devam eder. Her döngü bir atmosfer ve bir oyun kuralı ekler, yeni çizim gerektirmez.

**Belirlenimci (deterministik):** Bölüm numarası tohumdur. Bölüm 1234 her seferinde aynıdır ve otomatik test edilebilir.

**İçerik paketleri (sıra sıra):** Motor baştan sınırsız bölümü destekler, içerik ise sırayla eklenir.
- Paket 1: Diyar 1–2 tam kalite
- Paket 2: Diyar 3–5
- Paket 3: Diyar 6–8
- Paket 4 ve sonrası: döngü kuralları ve yeni karşılaşmalar

Henüz paketi gelmemiş diyarlar mevcut düşmanlarla oynanabilir kalır.

**Sonsuz Mod:** Bölüm 10'dan sonra açılır. Tek oturumda hayatta kalma ve yerel dalga rekoru. Sefer ilerlemesinden bağımsızdır.

## 7. Bosslar
Her diyarın kendi bossu vardır. Her bossun en az **1 okunur saldırı hazırlığı** (ekranda uyarı + animasyon) ve **1 zayıf anı** (ör. şarj sırasında büyü onu keser) bulunur. Büyük Bosslar (her 50. bölüm) ikinci bir aşama kazanır. Boss can çubuğu üstte görünür.

## 8. Kademeli açılım takvimi
Veriden gelir (`data/unlocks.json`). Kilitli şeyler **gizlenir**. Yalnızca bir sonraki açılım ipucu olarak gösterilir.

| Zafer sonrası | Açılan | Sunum |
|---|---|---|
| (başlangıç) | Ok atışı | Savaş içi ipucu: "Basılı tut, nişan al" |
| Bölüm 1 | Mağaza: Güçlendirme (Hasar, Atış Hızı, Sur Canı) | Sonuçta "Mağaza açıldı!" kartı |
| Bölüm 2 | Büyü yuvası 1 + Yıldırım (hediye) + Mana | İpucu: "Sürükle, bırak" |
| Bölüm 3 | Üst kule yuvası + Kale kategorisi | Kart |
| Bölüm 4 | Güçlendirme'de kalan statlar | Kart |
| Bölüm 5 | Büyü yuvası 2 + Hendek | Kart |
| Bölüm 6 | Dalga arası kartlar | İlk dalga sonunda ipucu |
| Bölüm 7 | Alt kule yuvası | Kart |
| Bölüm 8 | Büyü kategorisi (satın alınabilir büyüler) | Kart |
| Bölüm 10 | Arbalet kategorisi, Sefer Haritası, Sonsuz Mod, Kupa 1 | Diyar 2 kartı |
| Bölüm 20 | Büyü yuvası 3 | Kart |
| Bölüm 80 | Döngü 2 (Gece) | Kutlama |

## 9. Kaldırılanlar (v1 → v2)
Sandıklar, tüccar ve market. 8 diyar özü, evrim rünü ve sandık anahtarı. Evrim sistemi. 16 tılsım ve 4 tılsım yuvası (yerini 8 boss kupası alır). 4 duvar eşyası (yerini sur kademeleri alır). 4 sekmeli Karargâh. Kodlar ve görseller silinmez, `_archive/` klasörüne taşınır.

## 10. Platform ve kayıt
- Sıra: Windows (tam cila) → Android → iOS.
- Kayıt: `user://save.json`, `SAVE_VERSION = 3`. Yazma önce geçici dosyaya yapılır, sonra yeniden adlandırılır. Bozuk kayıtta `.bak` yedeğinden açılır.
- v2 → v3 göçünde bölüm ilerlemesi, yıldızlar, altın, elmas ve sahip olunan arbalet, kule, büyü ve hendekler korunur. Öz, rün ve anahtarlar altına çevrilir.
