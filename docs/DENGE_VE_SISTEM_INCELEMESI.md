# Defender IV güç dengesi ve sistem incelemesi

27 Kasım 2026 · Defender IV `390d67d` · Yerel Defender II 1.5.6 ve Defender III 2.9.8

**Defender IV’ün savaş ve ilerleme kuralları baştan 1–500 bölüm hedefi için kurulmalı.** Öncelik, başlangıç atışından geç oyun ekipmanına kadar gücün nasıl hesaplandığını, düşmanların bu güce nasıl karşılık verdiğini ve biriken kaynakların oyuncuyu nasıl geliştirdiğini tutarlı hâle getirmek. İki referans oyunda güç, bölüm ve ekonomi bu zincirle birbirine bağlı. Defender IV’te mevcut Karargâh, kayıt ve temel savaş bu kuralların uygulanacağı altyapı. İlk diyar, ortak kuralların oynanışta sınanacağı ilk yer.

## 1. İki oyunun ortak sistemi

| Bağlantı | Defender II 1.5.6 | Defender III 2.9.8 | Defender IV için ortak karar |
| --- | --- | --- | --- |
| Hazırlık → savaş | Araştırma, yay ve takılı büyü savaş başında yay, sur, kule ve büyü tarafından okunuyor. Seviye ve kuşanılan eşya ayrı kaydediliyor. | Araştırma, ekipman, hazine ve pasifler yay, savunma, kule ve yetenek savaş niteliklerine dönüştürülüyor. | Savaş başında tek bir donanım özeti çıkar. Statı ve davranışı aynı seçimden üret. Kartta yazan her değer için savaştaki karşılığı doğrula. |
| Tehdit → oyuncu kararı | Tekil baskı sürerken formasyon yeni bir hedef önceliği yaratıyor. Kuşatma ve bosslar normal yürüyüş–saldırı döngüsüne ek davranış getiriyor. | Normal ve özel bölüm yolları formasyon, dizilim, özel düşman, boss parametresi ve ayrı ödül grupları okutuyor. | Her dalganın sınadığı bir karar olsun. Hangi düşman önce durdurulacak, mana şimdi mi saklanacak, otomatik savunma hangi açığı kapatacak? |
| Vuruş → savunma → sonuç | Ok, büyü ve doğrudan hasar yolları ayrılıyor. Vuruş tepkisi, direnç ve saldırı kesilmesi bazı hedeflerde değişiyor. | Fiziksel ve büyü savunması, element üstünlüğü, durum direnci ve bossun özel tepkileri ayrı. | Hasar kaynağı, element, savunma ve durum etkisi tek bir denetlenebilir savaş hesabında buluşsun. Hedef oyuncuya gördüğü etkinin nedenini anlatsın. |
| Sonuç → bir sonraki seçim | Öldürme ödülü, sonuç, deneyim ve yükseltme açılmaları birbirini besliyor. Bölümü tekrar oynama ve daha güçlü dönme mümkün. | Zafer/yenilgi ve özel dalga ödülü gruplara bağlı. Ekipman, evrim ve hazine yatırımı tekrar savaşa dönüyor. | Yenilgi ilerleme için bir miktar altın, zafer sonraki tercih için kaynak, boss belirli bir mekanik açılışı sağlamalı. Tüccar kontrollü bir yan yol olmalı. |
| Uzun vade → yeni oyun biçimi | Formasyon aralığı, düşman havuzu ve boss tepkileri aşamalı değişiyor. | Model ve istatistik verisi ayrılmış. Benzer gövdeler farklı direnç, saldırı ve rol kazanabiliyor. | Seviye büyüdükçe oyuncuya yeni bir karar verdir. Sayısal artışı yeni davranış, dalga düzeni veya donanım etkileşimiyle eşleştir. |

Defender II’nin Java yöntemlerinde bu akış `MainGame.reset → Bow/Wall/Magic → Mission → Stats → Research/Save` boyunca izlenebiliyor. Defender III’ün yerel çağrı dökümlerinde `BattleModel` araştırma ve hazine niteliklerini ekliyor, görev ve savaş hesabı bunları kullanıyor, `BattleController` sonuç ödülünü işliyor. III’te 156 normal bölüm yapılandırması, 480 yeni özel doğurma kaydı, 18 formasyon kaydı, 50 boss parametresi ve 20 düşman modeli var. Bunlar ayrı veri türleri. Özellikle 1.207 düşman istatistik kaydı, 1.207 özgün yaratık anlamına gelmiyor. Kodda dört özel boss davranışı gösterilebiliyor. Yerel veriler iki oyunun canlı sunucu dengesini kapsamıyor.

Maliyet ölçekleri iki oyunda da seviye ve seçeneğin türüne bağlanıyor. Defender II bazı kategorilerde yükseltme eşiklerinde fiyat artışının eğimini değiştiriyor. Defender III ekipman ve büyüde maliyet tavanı, evrimde ayrı malzeme koşulu kullanabiliyor. Ortak ders, bir fiyatı tek başına seçmek yerine oyuncunun o sırada kazandığı kaynak, elde ettiği güç ve vazgeçtiği diğer seçenekle birlikte değerlendirmek. Bu çalışmanın fiyat ve formülleri yalnız Defender IV kaynaklarından hesaplandı.

Kaynaklar [Defender II yöntem ve oynanış kanıtı](research/DEFENDER_II.md), [Defender III çağrı ve tablo kanıtı](research/DEFENDER_III.md) ve [APK kapsamı](RESEARCH.md).

## 2. Bölüm gücü ve oyuncu gücü nerede ayrılıyor

### 2.1 Bölümler ne istiyor

Toplam düşman canı, tüm dalgaların nominal can toplamı. Zırh, konum, zamanlama, alan hasarı ve hedefe varış baskısı bu sayının dışında. Altın, sıfır bonusla tüm düşmanlar öldürülüp bölüm kazanılırsa alınan toplam.

| Bölüm | Dalga | Düşman | Toplam düşman canı | Altın | Elmas | Boss canı / vuruşu |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 3 | 22 | 720 | 152 | 1 | — |
| 2 | 3 | 37 | 1.140 | 242 | 1 | — |
| 3 | 3 | 45 | 1.352 | 297 | 1 | — |
| 4 | 3 | 36 | 1.116 | 303 | 2 | — |
| 5 | 4 | 62 | 1.860 | 456 | 2 | — |
| 6 | 4 | 50 | 2.204 | 479 | 2 | — |
| 7 | 4 | 56 | 2.555 | 582 | 3 | — |
| 8 | 4 | 67 | 3.001 | 682 | 3 | — |
| 9 | 4 | 74 | 3.512 | 789 | 4 | — |
| 10 | 3 | 65 | 3.155 | 908 | 8 | 780 / 28 |
| 11 | 3 | 39 | 4.530 | 657 | 1 | — |
| 13 | 3 | 47 | 4.559 | 704 | 1 | — |
| 14 | 4 | 67 | 7.762 | 902 | 1 | — |
| 20 | 4 | 69 | 13.486 | 1.196 | 7 | 2.917 / 55 |
| 50 | 4 | 96 | 42.380 | 2.462 | 17 | 7.129 / 97 |
| 80 | 4 | 121 | 86.699 | 4.040 | 7 | 12.464 / 139 |
| 81 | 3 | 81 | 52.371 | 4.002 | 1 | — |
| 100 | 4 | 135 | 132.079 | 5.292 | 17 | 16.645 / 167 |
| 200 | 4 | 189 | 486.517 | 13.485 | 17 | 45.037 / 307 |
| 300 | 4 | 212 | 1.100.505 | 25.149 | 17 | 85.909 / 447 |
| 400 | 4 | 221 | 1.953.909 | 40.293 | 17 | 139.261 / 587 |
| 499 | 4 | 220 | 2.671.152 | 58.785 | 2 | — |
| 500 | 4 | 221 | 2.877.609 | 58.933 | 17 | 205.093 / 727 |

- **İlk 10’da düşman başına güç sabit.** Düşman çeşitliliği ve dizilim değişiyor. 4’te menzilli düşman, 6’da tank geliyor. 10’da 9’dan daha az toplam can var. Bossun özel bir hamlesi olmadığı için tehdidi uzun süre ateş altında tutmak yeterli olabiliyor.
- **10 → 11 kırılması eşzamanlı dört değişim yapıyor.** Toplam can **%44** artıyor. Tekil düşmanların nominal can çarpanı **2,48**, saldırı çarpanı **1,50** oluyor. Düşman sayısı **%40**, toplam altın **%28** düşüyor. Bölüm 13 → 14’te toplam can tekrar **%70** sıçrıyor. Bu geçişlerde yeni rol yerine daha büyük sayılar var.
- **80 → 81 bir yükseliş sınavı oluşturmuyor.** Aynı yaratıklar, aynı hareket ve dirençlerle yeniden ormana dönüyor. Toplam can yaklaşık **%40** düşüyor. 400 ve 500’de beş normal türün de toplam adedi 44’e ulaşıyor. Üretim aralığı tabana, grup adetleri tavana takıldığında üretici giderek aynı karşılaşmayı daha fazla can ve saldırıyla tekrarlıyor.
- **Bölüm gücü büyük ölçüde iki düğmeye bağlı.** Üretici canı doğrusal + kademenin karesiyle, saldırıyı doğrusal büyütüyor. Savunma, menzil, saldırı sıklığı, hareket, direnç, boss hamlesi ve öldürme altını türün aynı başlangıç verisinde kalıyor.
- **Geç oyunda savaş ödülünün yapısı değişiyor.** Bölüm 1’in 152 altınının 97’si öldürme altını. Bölüm 500’de 58.933 altının sadece 1.660’ı öldürmeden geliyor. Bölüm 500’ün zafer ödülü, bonus olmadan Bölüm 1–10’un toplam altınının yaklaşık 12 katı. Geliştirme atlama düğmesiyle erişilen sonuçların normal ekonomiyi temsil etme ihtimali bu yüzden düşük.

Kaynaklar [elle yazılan bölümler](../game/data/stages.json), [500 bölümün üretimi](../game/scripts/stage_generator.gd), [düşman verileri](../game/data/enemies.json) ve [doğurma/ölçekleme](../game/scenes/battle/wave_spawner.gd).

### 2.2 Godot’ta gerçek akış testleri

İlk 11 bölümde birer deneme yaptım. Otomatik oyuncu aynı bölümde aynı başlangıç rastgeleliğini kullandı, en öndeki hedefin vuruş alanına saniyede 10 kez nişan güncelledi ve savaşı normal dalga/sonuç yolundan bitirdi. Araştırmaları gerçek menünün kullandığı komutla satın aldı. Büyü rotası hedef yığılınca normal mana ve soğuma denetiminden geçen Yıldırım/Ateş kullanımını ekledi. Sandık rotasında bir rastgele ödül dizisi ölçüldü.

| Harcama rotası | Bölüm 10 | Bölüm 11 | Ne gösteriyor |
| --- | --- | --- | --- |
| Harcama ve büyü yok | 109 sn, 200/200 can, 3★ | 91 sn, yenilgi, 31/39 düşman | İlk 10 hassas nişanla yatırım gerektirmiyor. İlk gerçek güç eşiği bir sonraki bölümde beliriyor. |
| Arbalet araştırması, Fırtına ve çoklu ok | 32 sn, 395/395 can, 3★ | 36 sn, 395/395 can, 3★ | Arbalet ve çoklu ok, atış yükünü belirgin biçimde düşürüyor. |
| Kule, hendek ve sur | 78 sn, 850/850 can, 3★ | 72 sn, 915/915 can, 3★ | Ortak kule ve lav, savunma rotasını çalıştırıyor. Satılan farklı kule ve hendeklerin bu sonuca katkısı bu sürümde yok. |
| Büyü gücü, mana ve aktif kullanım | 58 sn, 200/200 can, 10 büyü, 3★ | 54 sn, 200/200 can, 7 büyü, 3★ | Araştırılan büyü gücü, mana ve doğru hedefleme etkili. Cephanelikten alınan büyünün seviyesi bu güce katılmıyor. |
| Altını Kraliyet Sandığı anahtarına ayırma | 100 sn, 200/200 can, 3★ | 85 sn, yenilgi, 33/39 düşman | Dört anahtar rotası bu örnekte ok gücünü 12’den 14’e çıkardı. Aynı toplam harcama beklenen güç artışını vermedi. |

Geç oyun için tüm araştırmaları tavan, Hiçlik Arbaleti’ni Sv. 50/Kademe III, siber suru ve 16 tılsımı 5★ olarak doğrudan hazırladım. Etkin tılsımlar Hiçlik Gözü, Altın Kadeh, Kadim Büyü Kitabı ve Magma Çekirdeği idi. Bu kurulum savaşta **3.157 ok hasarı**, **5 ok**, **%85 kritik ihtimali**, **14.405 sur canı**, **1.350 mana** ve **saniyede 74,5 mana** verdi. Otomatik nişan hareketli hedefin önüne aldı ve büyü kullandı. Bölüm **50, 100, 200, 300, 400 ve 500’ün tamamı tam kale canı ve 3★ ile** geçti. Bölüm 500’de 221 düşman, 58 saniye ve 12 büyü kaydedildi. Önceki orta donanım denemesi 500’de tek düşman öldürememişti.

Bu test, 500’ün mekanik olarak tamamlanabildiğini gösteriyor. Bu güce normal oynamada hangi bölümde ulaşıldığı, kaç tur tekrar gerektiği ve insan oyuncunun sonucu ayrıca ölçülmeli. Yüksek donanımlı deneme, oyuncu eğrisinin en üst sınırını görmek için yapıldı. Özel test sahneleri kapanışta nesne/kaynak uyarıları üretti. Bu çalışmada süreler oyun içi süre, kare hızı performans ölçümü ayrı.

## 3. Güç nereden geliyor

### Araştırma, silah ve atış hızı

**Başlangıç atışı üç ayrı ölçüm gerektiriyor.** Defender IV’te Avcı Arbaleti saniyede **3,8 tekli salvo** atıyor. Ok **1.350 oyun birimi/sn** ilerliyor ve zırhsız hedefe normalde **12** vuruyor. Kritik sayılmadan bir kurt veya kanatlının düşmesi için sırasıyla **2 ve 3**, goblin için **3** isabet gerekiyor. İsabetin kısa süreli yavaşlatması ve geri itmesi bu atışın aynı anda bir savunma aracı olmasını sağlıyor.

| Temiz başlangıç | Normal atış aralığı | Salvo/sn | Yatay ok uçuşu | İlk sıradan düşman |
| --- | ---: | ---: | ---: | --- |
| Defender II 1.5.6 | ≈0,588 sn, paket hesabı | ≈1,70 | ≈1,25 ekran genişliği/sn, paket hesabı | 24 taban ok hasarı. İlk tür için 3 normal isabet, paket hesabı. |
| Defender III 2.9.8 | 0,625 sn paket hesabı, **0,633 sn video medyanı** | 1,60 tasarımda, **1,58 videoda** | **≈1,34 ekran genişliği/sn**, video | **20 taban hasar, 3 normal isabet**. İlk sıradan düşmanın can çubuğu iki kez azaldı, üçüncüde öldü ve altın arttı. |
| Defender IV | ≈0,263 sn, oyun hesabı | **3,8** | ≈0,70 ekran genişliği/sn, oyun hesabı | Goblin 3, kurt 2, kanatlı 3 normal isabet. |

Defender II hesabı `Save.newGameInit → SkillData.getValue → Bow.init/update` ve `BasalArrow.update` yollarını kullanıyor. Defender III’te ekipman defterindeki başlangıç yayı Sv. 1, hasar 20 ve atış hızı göstergesi 160 olarak görüldü. Paket içindeki `project` kaydı, `EquipController::getAttribute → BattleModel::initBowObj → Bow::initVariables` üzerinden savaş niteliğine ulaşıyor. Bonus yokken bekleme süresi 0,625 saniye. Çevrimdışı testte 1280×720 kayıtta aynı hizadaki 12 ok izlendi. Ardışık 11 aralık **0,629–0,637 sn** aralığında, medyan **0,633 sn**. Ayrı denemede başlangıç yayıyla aynı normal düşmanda üçüncü isabet ölümü ve **522 → 527** altın artışını verdi. Bu bulgular temiz başlatılan test cihazındaki yükseltilmemiş yay ve incelenen sürümlerle sınırlı.

**Ayrışma öncelikle atış ritminde.** Defender IV başlangıçta II’nin yaklaşık **2,2 katı**, III’ün tasarım hızının yaklaşık **2,4 katı** sık salvo çıkarıyor. Örnek üç isabetlik hedef için ilk isabetten üçüncüye kadar süre IV’te yaklaşık **0,53 sn**, II’de **1,18 sn**, III’te yaklaşık **1,27 sn**. Hedef kesintisiz isabet alırsa geçerli olan bu süreler ok uçuşunu dışarıda bırakıyor. IV’te sık isabetin yenilediği yavaşlatma ve geri itme, düşmanı yaklaşamadan tutmayı da kolaylaştırıyor. Üç oyunun uçuş hızını ekran genişliği cinsinden karşılaştırmak, atış sayacı ile mermi hareketini ayırıyor. Referans oranları proje için hazır denge değerleri olarak kullanılmamalı.

Atış ayarı yapılırken ok uçuş süresi, salvo aralığı, salvo başına ok, hedefi düşürmek için gereken isabet ve isabetten doğan yavaşlatma birlikte izlenmeli. Önce temiz başlangıç kaydında, sonra aynı düşmana birkaç farklı ekipmanla karşı ölçülmeli. Ardından zamanlanmış dalgada hedef değiştirme ve arka arkaya gelen tehditlere yetişme ölçülmeli. Böylece bir sayıyı düzeltirken başlangıçtan geç oyuna kadar başka bir güç kaynağı gözden kaçmaz.

Kaynaklar [Defender II atış analizi](research/DEFENDER_II.md), [Defender III atış doğrulaması](research/DEFENDER_III.md#başlangıç-atışı-ölçümü), [Defender IV atış kodu](../game/scenes/battle/archer.gd), [düşman canı ve savunması](../game/scenes/enemies/enemy_base.gd) ve [başlangıç verileri](../game/data/upgrades.json).

| Seçim | Mevcut etkisi | Denge sorunu |
| --- | --- | --- |
| İlk Arbalet Hasarı, 35 altın | Ok 12 → 16. Kritik dahil teorik nötr tek hedef gücü yaklaşık 48 → 64 hasar/sn. | Goblin için üç ok eşiği değişmiyor. İkinci seviye ile 20 hasarda iki oka düşüyor. Uçan düşman ilk artışta üç oktan iki oka düşüyor. |
| İlk Atış Hızı, 45 altın | Kart 3,8 → 4,15 atış/sn gösteriyor. 60 FPS’te 10 sn testinde 38 → 40 salvo. | Atış sayaç süresi her turda sıfırdan başlıyor, artan süre sonraki atışa taşınmıyor. 18,18 teorik üst sınır, 60 FPS testinde 15 salvo/sn oldu. Aynı yükseltmenin hissi kare hızına bağlı. |
| İlk Kritik, 60 altın | %5 → %7 olasılık. Sabit hasar varsayımıyla yaklaşık +0,9 hasar/sn. | Başlangıçta hasar araştırmasına göre küçük artış. Düşman az canla kaldığında kritik isabetin bir kısmı fazladan boşa gidiyor. |
| İlk Çoklu Ok, 3 elmas | Her salvo bir yerine iki tam güçlü ok atıyor. Beş ok için toplam 36 elmas. | Tüm oklar hedefe sığarsa teorik hasar ve itme aynı oranda katlanabiliyor. Tek hedefte beş ok tavanı, beş kat güçlü alan dağılımı olarak ayrıca dengelenmeli. |
| İlk Sur Canı, 35 altın | 200 → 265. | Hayatta kalma süresini artırıyor. Yıldız yüzdesi de aynı hasarda yükseldiği için yıldız hedefi donanımdan hızlı etkileniyor. |
| İlk Avcı Bereketi, 70 altın | Öldürme altınına +%10, düşman başına tam sayıya yuvarlama. | İlk bölümün 16 Goblin’inde artış sıfır. O bölümün tüm düşmanları için +6 altın. Zafer bonusunu büyütmüyor. |
| Arbalet evrimi | Lv. 10 ve 25’te kademe değişir. Ek hasar ve atış hızı büyür. | Dokuz özel davranış okunmuyor. Mevcut uygulamada yeni silahın değeri pratikte nötr ok hasarı, hız ve kritikten geliyor. |

| Arbalet | Açılan bölüm | Fiyat | Sv. 1 normal ok | Teorik nötr hasar/sn |
| --- | ---: | ---: | ---: | ---: |
| Avcı | 1 | Başlangıç | 12 | 47,9 |
| Fırtına | 5 | 450 A | 18 | 85,0 |
| Kızıl Kum | 11 | 1.200 A | 26 | 101,2 |
| Buzul | 21 | 12 E | 34 | 147,8 |
| Cehennem | 31 | 20 E | 44 | 185,6 |
| Gölge | 41 | 30 E | 54 | 268,9 |
| Buharlı Çark | 51 | 42 E | 67 | 356,8 |
| Neon Plazma | 61 | 55 E | 82 | 422,8 |
| Hiçlik | 71 | 75 E | 102 | 562,7 |

Tablo bir okun her seferinde isabet ettiği, zırhsız ve elementsiz hedefte, başlangıç araştırmaları ve kritik ortalaması ile hesaplandı. A altın, E elmas. Yükseltme yapmadan Hiçlik, Avcı’nın yaklaşık **11,8 katı** teorik güce çıkıyor. Fırtına’nın sıçraması, Kum’un zırh delmesi, Buzul’un soğutması, Cehennem’in yanma patlaması, Gölge’nin kritik mana/enerji davranışı, Buharlı’nın seri atışı, Plazma’nın delişi ve Hiçlik’in çekişi gerçek ok yolunda işlenmiyor. Ok hasarı her isabette `none` elementiyle geçiyor. Dolayısıyla “düşmana karşı doğru silah” ile “daha yüksek taban istatistik” ayrışmıyor.

Avcı’da 1→10 **1.953**, 1→25 **13.260**, 1→50 **67.288** altın. İki evrim için ayrıca toplam **1.250 altın, 12 öz, 3 rün** gerekiyor. Öz ve rünleri dükkândan alırsan ilk Avcı evrimi **2.853**, iki evrimli Lv. 25 toplam **16.060 altın** tutuyor. Karşılık olarak 0→25 arbalet hasarı araştırması **10.285**, 0→50 **59.199** altın ve bunlar silah değişse de kalıyor. Bu fiyat karşılaştırmasında nadir silahın özel davranışı çalışmadığı için ona yatırılan altını savunmak zorlaşıyor.

Kaynaklar [arbaletler](../game/data/weapons.json), [araştırma fiyatı](../game/autoload/data_db.gd), [envanter fiyatı](../game/scripts/inventory_service.gd), [atış](../game/scenes/battle/archer.gd) ve [ok isabeti](../game/scenes/projectiles/arrow.gd).

### Büyü, savunma ve tılsımlar

- **Mana başta bir karar, ileride kendiliğinden çözülüyor.** Üç başlangıç büyüsü aynı anda bekleme sürelerinde çevrilirse teorik tüketim **14,2 mana/sn**. Başlangıç **6 mana/sn**. **840 altına** altı mana yenilenmesi araştırması bu tüketimi **15/sn** ile kapatıyor. Başlangıçta 100 mana ile Buz → Yıldırım 75 harcıyor. Yüksek kurulumdaki 74,5/sn seviyesinde mana ekonomisi önemini kaybediyor. Büyü hasarı araştırması yalnız anlık hasarı artırıyor. Yanma, donma süresi ve sersemleme ayrı kalıyor. Büyü seviyesine harcanan ilk **80 altın**, hatta Sv. 10’a harcanan **3.600 altın**, savaşta büyünün parametrelerini değiştirmiyor. Üç büyüden ileri sürüme işaret eden evrim alanları var. Bu evrimi uygulayan bir akış yok.
- **Kombo, açıklamadan daha güçlü.** Boss testinde Yıldırım **84 → 258**, Ateş Yağmuru **32 → 92** vurdu. Kod önce Kırılma/Buhar çarpanını uyguluyor ve donmuş hedefi ayrıca kritik sayıyor. İki güvence birlikte hasarı yaklaşık üç katına çıkarıyor. Donma tüketilmiyor. Bossun %90 donma direnci, normal 3,2 saniyeyi **0,32 saniyeye** indiriyor. Üstüne Yıldırım gelirse **0,14 saniyelik** sersemleme, donma işlenirken sayılmadığı için sıraya biniyor. Yanma testinde önceki güçlü yanma sona erdikten sonra düşük güçte yeni yanma, önceki **30** seviyesini korudu. Durumların ne zaman değişeceği ve kapanacağı ortak kurala bağlanmalı.
- **Araştırma kulesi açıyor, cephanelik kulesi görünüşte kalıyor.** İlk yuva **4**, ikincisi **10** elmas. Cephanelikte ok kulesi **350 altın**, buz kulesi **1.100 altın**, diğerleri **14–35 elmas**. Savaşta her yuva aynı rüzgâr atışını, aynı 95 px patlamayı ve 1,35 sn aralığı kullanıyor. Kuleye ayrı yatırılan seviye okunmuyor; genel Kule Ateş Gücü araştırması okunuyor. Uzakta koşan kurt testte kule mermisinden hasarsız çıktı. Kule hareketli hedef için eski konuma ateş ediyor ve patlama hesap noktası hedefi yakalayamıyor. Doğrudan mermi, tahminli alan saldırısı ve bölge kontrolünün isabet kuralları ayrılmalı; iki kule aynı rolü kopyalamamalı.
- **Sur ve hendek seçiminin karşılığı kısmi.** Dikenli Sur’un canı, Rünlü Sur’un canı ve mana yenilenmesi, Siber Sur’un canı ve mana yenilenmesi kullanılıyor. Zırh, yansıtma ve dalga kalkanı uygulanmıyor. Lav araştırması **5 elmas** karşılığında zemine yakın düşmanları yakan ortak alanı açıyor. Buz ve Asit hendek eşyaları buna dönüşmüyor. Lav kartındaki kesintisiz bölge yavaşlatması yerine yanma ve kısa isabet yavaşlaması var. Uçanlar alanı atlıyor, uzaktan atan şaman hendeğe girmeden vurabiliyor. Bu yönlere ayrı savunma rolü vermek mümkün.
- **Tılsımın pasifi ile yuva etkisini ayırmak gerekiyor.** Oyuncu bütün toplanmış tılsımlardan pasif bonus alıyor, dört aktif yuva ayrıca etkiliyor. Toplanmış can, kritik, ok, altın, büyü, kule hasarı ve hız bonusları ilgili hesaplara ulaşıyor. Aktif etki tarafında Altın Kadeh, Kadim Büyü Kitabı, Çöl Skarabı ve Hiçlik Gözü çalışıyor. Magma Çekirdeği hendeğe güç katıyor, büyünün süreli yakmasına katmıyor. Diğer 11 aktif etkinin savaşta karşılığı yok. Bunların içinde Ormanın Kalbi’nin dalga sonu onarımı, Vampir Dişi’nin öldürme onarımı, Soğuma İndirimi, boss hasarı, kritik mana, kritik hasar, ikinci şans ve kombo gücü var.

Ortak savaş hesabı, kaynak gücünden başlayıp isabet türü, element, hedef savunması, kritik, kombo ve durum üzerinden gerçek etkiyi hesaplamalı. Her olayın kaynağı belirli olmalı. Örneğin surun geri yansıtması vuran düşmana dönmeli. Bir atışta birden çok hedefe ulaşılıyorsa ikincil etkilerin yeniden zincir başlatması denetlenmeli. Oyuncu kart üzerinde değişen asıl değeri kısa biçimde görebilmeli. Ayrıntı paneli formülü, ilgili hedefi ve etkinleşme koşulunu açmalı.

Kaynaklar [büyüler](../game/data/skills.json), [tılsımlar](../game/data/relics.json), [kuleler](../game/data/turrets.json), [sur ve hendek](../game/data/fortress.json), [savaş](../game/scenes/battle/battle.gd) ve [düşman durumları](../game/scenes/enemies/enemy_base.gd).

## 4. Tüccar ve ekonomi

### İlk kararlar

- **Bölüm 1 sonunda 152 altın ve 1 elmas.** Hasar araştırmasının ilk iki seviyesi **92**, ilk Atış Hızı **45** altın. İkisini birlikte almak mümkün. Surun ilk iki seviyesi **90** altın. İlk elmas harcaması, üç temiz bölüm sonunda Çoklu Ok ile mümkün.
- **Bölüm 4 sonunda 994 altın ve 5 elmas**, harcama yapılmadıysa. Fırtına **450 altın**, Altın Sandık **350**, kule yuvası **4 elmas**, lav **5**. Üç elmas Çoklu Ok’a verildiğinde ilk kule açılışı gecikir. Kule kartı ve yuva araştırmasının ayrılığı yüzünden **350 altınlık** ok kulesi bu aşamada satın alınsa bile çalışmayabilir. İlk seçimler anlamlı olabilecekken arayüz savaşta etkinleşme koşulunu göstermeli.
- **Bölüm 10 sonunda 4.890 altın ve 27 elmas**, ilk geçiş ve harcamasız koşul. İki kule + lav **19 elmas**. İlk iki Çoklu Ok **10 elmas**. Aynı dönem iki rotayı tam satın almaya yetmiyor. Bu iyi bir karar noktası olabilir. Envanterden alınan türlerin etkisizliği, sandık ödülünün rastgeleliği ve 11’deki ani eşik, bu seçimin değerini örtüyor.
- **Bölüm 1’in tekrarında aynı zafer ödülü geliyor.** Temiz zafer bonus olmadan **152 altın ve 1 elmas** veriyor. Yıldız sonucu elması değiştirmiyor. Kaybedildiğinde öldürme altını kalıyor. Bu, ilerleyemeyen oyuncu için bir çıkış noktası olabilir. En iyi kaynak rotasının en kolay bölümü tekrar etmek olup olmadığı ayrı ölçülmeli.

### Sandıkların gerçek çıktısı

Tılsım ağırlıkları tılsım başına uygulanıyor. Dört nadirlikte de dört tılsım olduğu için mevcut dağılım tabloda görüldüğü gibi. Her sandık 10.000 kez sabit tohumlu Godot testinden geçti.

| Sandık | Fiyat ve asıl çıktı | Belirli bir ihtiyacı karşılama gücü |
| --- | --- | --- |
| Altın | 350 A. 2–5 rastgele öz, %35 bir rün, %45 bir tılsım parçası, %25 2–5 elmas. Her açılışta Efsanevi tılsım ihtimali **%0,45**. | Orman Özü için beklenen **0,4375** adet. Markette 250 A’ya 5 seçili öz garantili. Sandık temel malzeme toplamanın pahalı yolu, fakat erken tılsım ve elmas şansı veriyor. |
| Diyar Ustası | 10 E. 5–10 rastgele öz, 1 garantili rün, %85 tılsım parçası. Her açılışta Efsanevi ihtimali **%5,1**. | Sandık adı belirli bir diyarı düşündürüyor. Sekiz diyar arasından rastgele. Bölümün diyarına göre öz vermiyor. |
| Kraliyet | 25 E veya marketten 1.200 A’ya alınabilen anahtar. 8–14 rastgele öz, 2 rün ve aynı tılsımdan 2 parça. | **%15 Nadir, %55 Epik, %30 Efsanevi.** Açıklamadaki “garantili Epik/Efsanevi” ile çelişiyor. 10.000 denemede **1.459** Nadir, **5.605** Epik, **2.936** Efsanevi geldi. |

- Veride sandık için **3/4/5 çekiliş** yazılı. Açılış kodu bu alanı okumuyor. Her seferinde bir öz grubu, bir rün kontrolü, bir tılsım kontrolü ve bir elmas kontrolü var. Örneğin Kraliyet testte her defasında üç sonuç satırı verdi.
- İlk tılsım tek parçayla kendiliğinden 1★ oluyor. Sıfırdan 5★ için toplam **26 parça** lazım. Kraliyet Sandığı’nda **belirli** bir Efsanevi tılsımın çıkma ihtimali açılış başına **%7,5**. Sadece bu sandıktan, hedefli ödül desteği olmadan belli bir tılsımı sıfırdan 5★ yapmak ortalama **173 açılış** veya anahtar yoluyla yaklaşık **208 bin altın** demek. Bu bir beklenti ve tek tılsım için. Kısmi ilerleme ve şans sonucu dağıtır.
- Market belirli malzemeyi satıyor, sandık rastgele malzeme sağlıyor, savaş ise bugün öz vermiyor. Bu durumda oyuncu bir evrim için kendi diyarını oynayarak hedefli ilerleyemiyor. Üstelik anahtarın 1.200 altınla sınırsız alınabilmesi, Kraliyet Sandığı’nı bir boss ödülü olmaktan çıkarıp altın harcamasına dönüştürüyor.
- Kuramsal olarak Bölüm 500’e kadar her bölümü bir kez kazanmanın, bonus ve harcama öncesi toplamı **11.369.271 altın ve 1.156 elmas**. Sadece altınla alınan araştırmaların tavan maliyeti **1.585.150 altın**. Hiçlik Arbaleti’ni 1’den 50’ye yükseltmek ayrıca **134.574 altın**. Bonus öncesi temiz zafer birikimi Bölüm 200’de **1.173.569**, Bölüm 250’de **1.988.621**. Bunlar satın alma gücünün büyüklüğünü gösteriyor. Maksimum test donanımının gereken elmas, malzeme ve tılsımlarla birlikte normal akışta hangi bölümde kurulduğunu göstermiyor. Bu yüzden kontrol noktalarında mevcut güç, bölüm geçme ihtimali ve ulaşılabilir sonraki satın alma birlikte ölçülmeli.

**Ekonomi kararı.** Altın gündelik güç için, elmas anlamlı açılışlar için, diyar özü hedefli evrim için kullanılmalı. İlk bossun yönlendirilmiş ödülü oyuncunun bir sonraki gerçek seçimini açmalı. Tekrarda öldürme altını ve belirli kaynak kalabilir; ilk tamamlama, yıldız farkı ve boss ödülleri ayrı kaydedilmeli. Tüccarın deterministik ürünleri belirli bekleyişleri kapatmalı. Sandık nadir bir alternatif ve heyecan kaynağı olabilir. Kullanıcıya okunur fiyat, asıl getiri, olasılık ve aktifleşme koşulu verilmeli.

Kaynaklar [Tüccar yapılandırması](../game/data/shop.json), [sandık seçici](../game/scripts/inventory_service.gd), [parça ve ödül kaydı](../game/autoload/game_state.gd) ve [savaş ödülü](../game/scenes/battle/battle.gd).

## 5. Düşmanlar, dalga tasarımı ve boss

| Tür | Şu an yaptığı | Tasarımda vermesi gereken karar |
| --- | --- | --- |
| Goblin | 36 can, orta hız, yakın dövüş. Genellikle tek başına alçak tehditle yürür. | Dalganın temel baskısını ve temizleme ritmini kurar. Formasyonda dolaşırken menzilli düşmanı veya hızlı kanadı örtebilir. |
| Hızlı Kurt | 22 can ve 175 px/sn. Hızlı, hâlâ yatay yürüyüp yakın dövüşe geçiyor. | Aynı anda iki yükseklikte baskıyla oyuncuyu nişan ve otomatik kule arasında tercihe zorlar. Hız kendi başına kolay hedef olma riskini taşır. |
| Kanatlı | 26 can ve 130 px/sn. Ayrı doğurma bandı, hendek muafiyeti, yakın dövüş. | Yerdeki savunmayı aşan tehdit. Uçuş ve gölge farkı ilk bakışta anlaşılırsa oyuncu onu önceden seçebilir. |
| Şaman | 32 can, 440 px menzil, mermili saldırı. Hendeğin dışından vurur. | Yakın tehditten daha uzakta olduğu halde önce hedeflenmesi gereken destek. Atış hazırlığı görünür olmalı; oyuncu durdurmak için kaynak kullanabilmeli. |
| Taş Golem | 115 can, 4 zırh, %75 itme ve duruma kısmi direnç. | Çok sayıda zayıf ok ile tek ağır isabeti ayrıştıran hedef. Arkasındaki hızlı/destek düşmanıyla birlikte bir seçim yaratabilir. |
| Orman Muhafızı | 780 temel can, 28 saldırı, 6 zırh, %95 itme ve %90 donma/sersemleme direnci. Kaleye yavaş yürür, diğer yakın dövüşçü gibi vurur. | Oyuncuya hamleyi fark etme, hazırlığı kesme veya savunma seçme fırsatı vermeli. Sağlık çubuğu ve hazırlık işareti bu kararı görünür kılmalı. |

Üretici grupları ayrı zamanlarda kuyruğa ekliyor fakat Y konumu rastgele. Gövde tipi, kuşatma ve destek davranışı üzerinden yerleşim planlayan bir formasyon sistemi yok. Dalganın sonraki aşaması bütün canlı düşmanlar temizlenince **1,6 saniye** sonra açılıyor. Yavaş tek bir hedef dalga sonunu uzatabiliyor. Boss, son dalganın **2,2. saniyesinde** sabit bir Y konumuna ekleniyor. Özel hazırlık, faz, hedef önceliği ve performansa bağlı ödül yok. Bosslu 50 bölümün tümü aynı Orman Muhafızı’nı kullanıyor. Bölüm 500’de aynı script ve aynı hamleler, 205 bin boss canıyla devam ediyor.

**Karşılaşma kararı.** Düşmanın türü, rolü ve varyantı ayrı tanımlansın. Dalga verisi tehdit grubunu, doğurma zamanı ve konum aralığını, oyuncuya verilmesi gereken uyarıyı ve bitiş koşulunu taşısın. Basit bir örnek, bir şamanı koruyan iki zırhlı gövde ile bir kenardan gelen kurt. Kule kurtları ezebilir, oyuncu şamanı vurabilir veya mana harcayarak ikisini aynı anda durdurabilir. Bölüm sonunda ödül, o karşılaşmada öğrenilen taktiği bir sonraki kurulumda kullanmaya yardım etmeli.

**İlk boss için özgün tasarım önerisi.** Orman Muhafızı zeminde kök izleri göstererek sur saldırısı hazırlasın. Oyuncu hazırlığın kaynağına ateş ederek hamleyi kesebilsin ya da savunma gücüyle hasarı emsin. Hazırlık kesilirse kısa bir hasar açıklığı doğsun. Son kısımda bir dalga grubu bu karara baskı eklesin. Bossun hangi hareketi yaptığı, ne zaman vurduğu ve neden kesilebildiği gözle okunmalı. Aynı kuralın gücü diyar boyunca büyüyebilir. Büyük boss farklı karşılaşma davranışı ve kendine özgü ödül almalı.

Kaynaklar [düşmanlar](../game/data/enemies.json), [düşman davranışı](../game/scenes/enemies/enemy_base.gd), [boss sahnesi](../game/scenes/enemies/boss_forest.tscn), [dalga kuyruğu](../game/scenes/battle/wave_spawner.gd) ve [diyar kayıtları](../game/data/realms.json).

## 6. Mevcut projede nasıl uygulanmalı

Başlangıç salvosu ve çoklu ok için [çekirdek sistem taslağındaki](CORE_SYSTEM.md) **1,85 salvo/sn** ve ok başına çarpanlar ilk deneme adayları. Bunları kabul etmek için başlangıçta aynı normal hedefe isabet süresi ve yaklaşma payı, orta ve geç oyunda da çoklu ok, kritik, itme ve element birleşimleri ölçülmeli. Özellikle rüzgâr veya ateş taşıyan tüm oklar donmuş hedefte kombo tetikleyebiliyorsa, aynı salvo ve sonraki isabetlerin aynı donmayı tekrar tekrar kullanması kontrol edilmeli. Başlangıç hızı, zırh eğrisi ve yükseltme katsayıları birlikte değiştirilecekse her değişikliğin katkısı ayrı test edilmeli.

1. **Tüm kampanya için güç kurallarını tanımla.** Başlangıç donanımının atış ritmi, hasarı ve kontrol gücü ölçülsün. Her ilerleme kaynağının hangi değeri ne kadar büyüttüğü, katkıların nasıl birleştiği ve hangi tavanların geçerli olduğu açık olsun. Ok, kule, büyü, sur ve tılsım aynı kurallara göre çalışsın. Savunma ve kontrol değerlerinin üst seviyelerde düşman hamlelerini sürekli iptal etmesine karşı sınırlar tanımlansın.
2. **Ortak savaş ve ilerleme temelini küçük adımlarla kur.** Karargâh seçimi, araştırma, eşya seviyesi ve tılsımdan savaş başında tek donanım özeti üret. Vuruş, durum, kaynak tüketimi ve sonucu bu özete bağla. Sonuçtan sonra can ve ödül değişmesin. İlk zafer, tekrar, yıldız ve boss ödülleri biriken oyuncu durumuna tutarlı yazılsın. İlk doğrulamada bir donanım etkisinin karttan gerçek isabete kadar çalıştığı gösterilsin.
3. **İlk diyarı oynanış doğrulaması olarak kullan.** Normal dalga, karışık formasyon ve özgün bossla ortak kuralları dene. Bölüm 11’e girişte oyuncunun daha önce kazandığı, harcadığı ve kuşandığı her şey hesaba girsin. Boss ödülü birikime eklenir. Bir silahı tek başına karşılaması bir kabul koşulu değildir.
4. **Erken, orta ve geç oyunu birlikte ölç.** Başlangıç ve ilk açılışlar için Bölüm 1, 5 ve 10–11’i, ilk büyük boss ve diyar döngüsü için 50 ve 80–81’i, uzun vade için 100, 200, 300, 400 ve 500’ü kullan. Arbalet, savunma ve büyü ağırlıklı oyuncuları o noktaya kadar gerçekten edinilebilecek donanımla karşılaştır. Atış sıklığı, düşman başına isabet, kalan can, öncelikli hedefler, etkin büyü sayısı, bölüm süresi ve sonraki yatırıma giden yol ölçülsün. Tavan donanımı stres testi olarak ayrıca çalıştır.
5. **Diyar ve boss çeşitliliğini güç eğrisiyle planla.** Düşman rolleri, formasyonlar ve boss davranışları hangi aşamada yeni bir cevap gerektirecek, kampanya ölçeğinde baştan tanımlansın. Üretici her diyarda aynı beş türün canını büyütmekle kalırsa ekipman seçimleri de sayısal yarışa döner. Diyar için tehdit, karşı araç ve o aracın edinim yolu birlikte tasarlansın. Dalga kartları ve Sonsuz Mod da aynı savaş kurallarını kullansın.
6. **Ekonomiyi kampanya boyunca doğrula.** Kalıcı araştırma, ekipman seviyesi ve evrim, tılsım, dükkân ve tekrar ödüllerinin hepsi birikimli ilerlemeyi etkiler. Her kontrol noktasında gelirin, fırsat maliyetinin ve normal erişilebilir gücün eşleşmesi sınansın. Kullanıcıya bütün bölümleri kolay geçirme garantisi yerine, bir yenilginin hangi tehdide veya hangi güç açığına bağlı olduğunu anlayabileceği geri bildirim verilsin.

Böylece bir bölüm yeni silah satmak için, bir eşya sadece daha yüksek sayı göstermek için eklenmez. Her birinin oyuncuya öğrettiği, sınadığı veya açtığı bir işlev olur. Kullanılacak Godot yapısı, oyun kodu, değerler, yaratıklar ve karşılaşmalar Defender IV için özgün kalır.

İlgili [ilk durum raporu](INCELEME_2026-11-27.md), [oyun tasarımı](GDD.md) ve [yol haritası](ROADMAP.md).
