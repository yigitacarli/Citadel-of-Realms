# Defender II ve III incelemesi

Yerel Android paketlerinin incelemesi, 26 Kasım 2026. Defender II'nin Java yöntemleri REA 6.10.1 ve JADX 0.7.1 ile incelendi. Defender III'ün ARM64 Cocos2d-x kitaplığından işlev adresleri REA ile çıkarıldı, seçili işlev gövdeleri Capstone 5.0.6 ile çözümlendi ve paket içi tablolar Python ile karşılaştırıldı. Her iki oyunun ilk bölümü çevrimdışı Android emülatöründe açıldı. Canlı sunucu kuralları ve APK'ların dağıtım kökeni bu kanıtlardan belirlenemiyor.

- [Defender II 1.5.6 ayrıntılı raporu](research/DEFENDER_II.md)
- [Defender III 2.9.8 ayrıntılı raporu](research/DEFENDER_III.md)

Ham kanıtlar, git dışında tutulan `reverse-engineering/rea-output/codex/defender2/` ve `reverse-engineering/rea-output/codex/defender3/` dizinlerinde. Gemini'nin çıktıları `reverse-engineering/rea-output/gemini/` altında.

| Yerel APK | Bildirilen paket ve sürüm | SHA-256 |
| --- | --- | --- |
| `defender-2-1-5-6.apk` | `com.droidhen.defender2` 1.5.6 | `fc45d576e053f6a0bcb359d602337028481faf210d2ace46e75fd256c07f2cdf` |
| `defender3_2.9.8.apk` | `com.droidhen.defender3` 2.9.8 | `290d5eb1aae467b8bcff62c3ee9e7a9da3a481081f3b1c5ad8aa4781b220b4e0` |

## Defender II 1.5.6

### Atış ve hasar

Ok, nişan açısı ve geçen zamandan hesaplanan sabit hızla düz ilerliyor. Savaş alanına basınca atış durumu açılıyor, sürükleyince hedef güncelleniyor ve parmak kalkınca atış duruyor. Yay, hedef açıya yaklaşıp soğuma sayacı dolduğunda ateş edebiliyor. Çoklu atış nişan eksenine göre simetrik, tek sayıda ok varsa ortada da bir ok var. (`BasalArrow.update`, `MainGame.touch`, `MainGame.update`, `Bow.update`.)

`BasalMonster.beHit` üç hasar yolu kullanıyor. Birincisi girilen hasarı doğrudan candan düşüyor. Büyü yolu hedefin büyü katsayısını kullanıyor. Yay yolunda şansa bağlı kritik hasarı ikiye katlıyor, ardından çoklu atışın ok başına güç katsayısı uygulanıp tam sayıya çevriliyor. Hedefin ok direnci kalan hasarı ayrıca ölçekliyor. Kabul edilen vuruş düşmanı geçici olarak yavaşlatıyor ve can çubuğunu kısa süre gösteriyor. (`BasalMonster.beHit`, REA `ev_40007bd8d11d753d5d88a4a56aaa1ea995ca2dc240d116792bdde1db040e48fb`.)

### Dalga temposu ve düşman davranışı

Tek oyunculu dalga güncellemesi, zamanlanmış formasyonlar ve tekil düşman akışı için ayrı sayaçlar çalıştırıyor. Tekil akış, formasyon penceresinde bekliyor ve yeni düşmanı taban aralığa rastgele bir gecikme ekleyerek zamanlıyor. Yeni düşman tipleri bölüm eşiklerinde havuza giriyor. İlerleyen bölümlerde kuşatma birimleri hem tekil akışa hem belirli formasyonların arkasına eklenebiliyor. Formasyon planı bittiğinde belirli bölüm eşiklerinde boss dizilimi devreye giriyor. (`Mission.update`, `Mission.noFormUpdate`, `Mission.formUpdate`.)

Tek oyunculu modda düşman canı ve yürüyüş hızı bölümle ölçekleniyor. Can artışında bölüm eşiklerinde değişen katsayılar ve küçük bossa özgü düzeltmeler var. Bu başlatma yolunda saldırı gücü doğrudan düşman tipinden alınıyor. Ayrı çevrimiçi dal, canı maç süresi ve seviye üzerinden ölçekliyor. (`BasalMonster.init`.)

Normal düşman saldırı menziline kadar ilerliyor. Hazırlık animasyonu belirli kareye ulaştığında yakın dövüş sura hasar veriyor, menzilli düşman mermi çıkarıyor. İtme düşmanı menzil dışına çıkarırsa yeniden yaklaşmaya başlıyor. (`BasalMonster.actNormal`.)

Küçük boss belirli koşullarda yana sıçrayarak vuruştan kaçabiliyor. Tek oyunculu dalda kaçış şansı bölümle artıyor ve bir tavanda duruyor. Büyü isabeti küçük bossu yeniden konumlandırabiliyor ve büyük bossun bazı saldırı durumlarını kesebiliyor. Okun itmesi küçük bossta azaltılıyor, iki ağır düşman sınıfında sıfırlanıyor. (`BasalMonster.beHit`.)

### Ekonomi

Çoğu yükseltmede maliyet taban fiyata seviye başına sabit ek ücret koyuyor. Hasar, atış hızı ve çoklu atış gibi bazı kategorilerde seviye eşiği geçildikçe eğim bir veya daha fazla kez yükseliyor. Üst büyü katında maliyet tavanı var. Altın kullanan yükseltmeler ayrı bir kuralla belirleniyor. Düşman ölümü, küçük bir rastgele fark ve oyuncu bonusu içeren altın veriyor. Kuşatma biriminde ayrıca sabit bir ek ödül var. (`ItemCost.getCost`, `ItemCost.isGoldPay`, `BasalMonster.beHit`.)

## Defender III 2.9.8

### Normal ok

Normal yay atışı bir ok oluşturuyor veya havuzdan alıyor. Oluşturulan ok, nişan açısından hesaplanan hız vektörünü sabit tutan hareket dalıyla ilerliyor. Ortak mermi kodunda ivmeli hareket dalları da var. Bu doğrulama normal yay okuna ait. (`Bow::shootArrow`, `Arrow::init`, `Arrow` kurucusu ve `Bullet::move`, ARM64 `0x94a618`, `0x94b1e4`, `0x94b034` ve `0x94bb30`.)

### Hasar ve düşman davranışı

Temel fiziksel hasar, `tam_sayı(girdi_hasarı × sınırla(1 − savunma_oranı, 0, 1))` biçiminde. Yüksek savunmada sıfır mümkün. Temel büyü hasarı saldırı elementine karşılık gelen hedef direncini okuyor. Tam dirence yakın bir eşikte sıfır dönüyor. Hasar geçiyorsa `tam_sayı(girdi_hasarı × kalan_oran + 1)` hesaplanıyor, kalan oran en çok bir olabiliyor. Daha geniş fiziksel ve büyü yordamları ilave nitelikleri işliyor. Bu ilave niteliklerin tamamı isimleriyle eşleştirilmedi. (`BattleLogicMng::calcDamWithPhysical` ve `calcDamWithMagic`, ARM64 `0x8c5048` ve `0x8c4fa8`.)

Düşman, yürüyüş bitişi ve saldırı animasyonunun aşamaları için ayrı geri çağrılar kullanıyor. Saldırının hazırlık aşaması tamamlandığında yakın dövüş doğrudan sura hasar gönderebiliyor. Menzilli dal ayrı bir düşman mermisi oluşturabiliyor. Hareket ve saldırı hızı ayrı ayrı güncelleniyor. (`Monster::moveFinished`, `attackRaiseFinished`, `attackCloseFinished`, `updateSpeedManager`.)

### Dalga ve zorluk eğrisi

Normal görev güncellemesinde zamanlanmış formasyon ekleme, bağımsız formasyonsuz doğurma ve boss temizleme kontrolü var. Özel dalga başlatıcısı yeni sürüm tablosunu doğrudan okuyor. Bu tabloda düşman, adet, başlangıç zamanı, boss parametresi ve ek ödül ayrı alanlar. Eski tablo da APK'da bulunuyor. İki tabloyu toplayıp bölüm sayısına çevirmek yanıltıcı olur. (`MissionNormal::updateMonster` ve `initCustom`, `assets/data/data.json`.)

Paket verisinde aynı sahne grubundaki kayıtlar bölüm kimliğine göre sıralandığında can katsayısı gerilemiyor. Saldırı katsayısı da gerilemiyor ve daha çok bölüm boyunca aynı değerde kalıyor. Ayrı saldırı büyüme alanı neredeyse bütün kayıtlarda sıfır. Bunlar tablodaki katsayıların eğilimi. Farklı düşman tipleri ve dizilimler kullanıldığı için gerçek dalga süresi veya oyuncunun hissedeceği zorluk buradan tek başına hesaplanamaz. (`stage_info`, `monster`.)

### Ekonomi

Yay ekipmanı ve büyü yükseltmesinin fiyat hesaplarında taban maliyete seviye başına sabit artış ekleniyor. Bir maliyet tavanı tanımlanmışsa fiyat o tavanda kesiliyor. Yapılandırmada maliyet türü, seviye sınırı ve evrim maliyeti ayrı alanlar. Ödül tablosunda zafer ve yenilgi için ayrı olasılık alanları var. Paket, bir oyuncunun ortalama kazancını belirlemek için gereken maç sonuçlarını veya harcama davranışını içermiyor. (`EquipController::getUpgradeCost` ve `SkillController::getUpgradeCost`, ARM64 `0x8a69c4` ve `0x8bdd58`, `project`, `skill_v2`, `reward_list`.)

## Gemini raporuyla karşılaştırma

- Defender II'de düz normal ok, simetrik çoklu atış, formasyon sırasında arka plan akışının beklemesi, kısa vuruş yavaşlaması ve bossun özel tepki davranışları doğrulandı. Elektrik etkisi kodda yavaşlama olarak uygulanıyor. Hareket ve saldırıyı durdurabilen etki dondurma.
- Defender III'te dört ana elementin yay üstünlüğü kod ve tablo kanıtıyla doğrulandı. Havuzlama çok sayıda savaş nesnesini kapsıyor. Ok kulesinin ayrı atış yolunda doğrudan ok oluşturma çağrısı var.
- Defender IV'ün balistik oku ve üstel yükseltme formülü mevcut tasarım belgelerindeki kararlardır. Bu araştırma sırasında oyun tasarımı veya kaynakları üzerinde değişiklik yapılmadı.

Defender III işlev adresleri APK'nın ARM64 kopyasına aittir. REA dışa açık sembol kanıtı `ev_b0b373878799c66281ebb51296f00cd963f75c61bb70fbcbe560bc2e39e79ff5`. Karşılaştırmada çalışma ağacındaki `docs/RESEARCH_GEMINI.md` kullanıldı.
