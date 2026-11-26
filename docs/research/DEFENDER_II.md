# Defender II 1.5.6

Analiz edilen paket `com.droidhen.defender2`. REA ile paket kimliği ve seçili yöntemler doğrulandı. Aynı JADX sürümüyle oyunun ad alanından 75 üst düzey sınıfın tamamı çıkarıldı. Bu sayı reklam, mağaza indirimi ve Android kaynak sabitleri için ayrılan sınıfları hariç tutar. Sınıflar ana döngü, savaş, büyü, ilerleme, sonuç ve tekrar oynatma açısından tarandı. Kanıtlar çalışma alanında `reverse-engineering/rea-output/codex/defender2/` altında.

## Oyun döngüsü ve nişan

- Savaş başında ekipman ve yükseltmeler savaş istatistiklerine aktarılıyor. Bölümün doğurma planı bitip etkin düşman listesi boşaldığında zafer, surun canı tükendiğinde yenilgi dalı çalışıyor. Sonuç ekranı ödülü ve deneyimi hesaplıyor. Zafer tek oyunculu bölüm numarasını bir artırıyor. (`MainGame.reset`, `MainGame.update`, `Wall.update`, `Stats.reset`.)
- Savaş alanına basmak atışı etkinleştiriyor, sürüklemek hedefi taşıyor, bırakmak atışı durduruyor. Yay açıyı yumuşatarak hedefe yaklaştırıyor ve açı toleransı ile atış aralığını denetliyor. Ok yerçekimsiz ilerliyor. Düşman dikdörtgenine giren isabet noktası vuruşu tetikliyor. Vuruş kabul edildiğinde ok etkin listeden alınıyor. Çoklu atış nişana göre simetrik ve ok başına güç azalabiliyor. (`MainGame.touch/update`, `Bow.update`, `BasalArrow.update`, `Monster.judgeCollision`, `BasalMonster.beHit`.)
- Can ve mana ayrı değerler. Mana aralıklarla yenileniyor ve tavanda duruyor. Bir kaynak harcayarak mana dolduran ayrı bir seçenek var. Sur hasarı birikiyor ve güncelleme adımında işleniyor. Ağır vuruşlar daha güçlü sarsıntı ve ayrı ses kullanıyor. (`Wall.costMana`, `addMana`, `beHit`, `update`.)

## Büyü

- Büyü düğmesinden sürükleme bir alan önizlemesi açıyor. İçerideki hedefler işaretleniyor. Bırakma noktasına göre iptal veya mana kontrolü yapılıyor. Başarılı atış büyünün seviyesinden güç ve etki süresi alıyor. (`Panel.touch`, `Magic.showMagicRange`, `updateMagicRangeInMainThread`, `castMagic`.)
- Ateş, buz ve elektrik aileleri üçer ayrı büyü içeriyor. Uygulamada tek alan darbesi, gecikmeli ek darbeler, yatay/dikey yerleşen darbeler ve alana dağılan seriler var. Bazı serilerde görsel efektlerin yalnızca bir bölümü hasar veriyor. Alan isabeti önce büyü hasarı yolunu, ardından durum etkisi yolunu çağırıyor. (`Magic.castMagic`, `BasalMagic.magicEffect`.)
- Ateş süreli hasar veriyor. Donma normal düşmanın ilerlemesini ve saldırıyı durdurabiliyor. Elektrik ayrı bir zamanlayıcıyla hareket ve saldırı temposunu yavaşlatıyor. Gemini raporundaki elektrik sersemletmesi bu kodda yavaşlama olarak uygulanıyor. Durum uygulama yolu dört normal düşman tipini kapsıyor. Bossların büyü hasarına verdikleri özel tepkiler kendi isabet kodunda. (`BasalMonster.specialEffect`, `update`, `actNormal`, `beHit`.)

## Saldırı türleri ve savunma

| Sistem | Kodda gözlenen davranış | Kanıt |
| --- | --- | --- |
| Normal düşmanlar | Dört temel tip. Belirlenen x konumunda saldırıya geçiyor. Hasar hazırlık animasyonunun belirli karesinde uygulanıyor. Menzilli tip mermi çıkarıyor. İtilen düşman gerektiğinde yeniden yürümeye dönüyor. | `MonsterData.init`, `BasalMonster.actNormal` |
| Küçük boss | Koşullu ok kaçışı, yanal yer değiştirme ve büyü isabetinde tekrar konumlanma. Sıçrama süresinde bazı vuruşlar reddediliyor. | `BasalMonster.actBoss1`, `beHit` |
| Büyük boss | Görünürlüğü azaltan hareket, yer değiştirme, özel ağır vuruşlar ve normal düşman çağırma. Büyü uygun saldırı durumunu kesebiliyor. | `BasalMonster.actBoss2`, `beHit` |
| Kuşatma birimi | Ayrı saldırı ve mermi akışı. Geç bölümlerde ya formasyona ekleniyor ya tekil akışa giriyor. Ölüm ödülüne ek altın ekleniyor. | `BasalMonster.actStoneMachine`, `addMissile`, `beHit`, `Mission.formUpdate/noFormUpdate` |
| Sura takılan kuleler | Yükseltmeyle açılan iki bağımsız birim. Mevcut hedef ölürse yeniden hedef seçiyor. Kendi atış sayacı, mermi ve alan hasarı yolu var. | `WallDefender.reset`, `BasalDefendBall.update`, `CataMissile` |
| Sur önü alanı | Düşman alanı terk edince yavaşlatma kaldırılıyor. İçerideki etkin düşmanlara aralıklı hasar uygulanıyor. Ağır tiplerin yavaşlatma koşulları farklı. | `BasalRiver.riverJudge/update`, `BasalMonster.dropRiver/outRiver` |

## Bölüm, ekonomi ve kayıt

- Tek oyunculu bölüm planı kod tarafından bölüm numarasından üretiliyor. Grup başına adetler ve sonraki grupların başlama zamanı bölümle artabiliyor. Tekil düşman aralığının tabanı bölümle düşüyor ve tabana ulaştığında sabitleniyor. Formasyon devredeyken tekil akış bekliyor. Düşman canı ve hızı bölümden ayrıca ölçekleniyor. (`MissionData.getMission`, `Mission.noFormUpdate/formUpdate`, `BasalMonster.init`.)
- Savaş içindeki öldürme altınından ayrı bir sonuç ödülü var. Tek oyunculu zafer ödülü bölüm ve öldürme sayısına bağlı, boss bölümlerinde daha yüksek. Yenilginin de ödül dalı var. Deneyim eşikleri aşılınca artan miktar sonraki seviyeye taşınıyor. Başarı ve beceri deneyim bonusları ayrı hesaplanıyor. (`BasalMonster.beHit`, `Stats.reset`, `XpData.getMaxXp`.)
- Yükseltme ekranı taban fiyat ve seviyeye bağlı artışı hesaplıyor, ödemeyi altın veya ikinci para birimine yönlendiriyor ve yeni seviyeyi kaydediyor. Bazı araştırmalar başka araştırmaların eşiklerine bağlı. Yaylar oyuncu seviyesiyle açılıyor. Edinilen seviye ile takılı yay/büyü seçimi ayrı kaydediliyor. (`ItemCost`, `ItemZone.unlockCheck`, `ItemZone.equipBow`, `EquipZone.reset`, `ItemParam`, `Save`.)
- Yerel bölüm ve çevrimiçi karşılaştırma farklı doğurma ve sonuç yollarına sahip. Çevrimiçi dal için oyuncu hareketlerini değil, atış, büyü, mana ve sur hasarı gibi zamanlı oyun olaylarını kaydeden ve yeniden oynatan istemci akışı var. Karşılaştırmada hayatta kalma süresi ve savaş seviyesi kullanılıyor. Sunucunun eşleştirme ve sonuç kurallarının tamamı APK'dan görülemiyor. (`MainGame.needRec/isRep`, `Mission.onlineUpdate`, `Bow.update`, `Wall.update`, `Stats.reset`, `report` sınıfları.)

Başarılar savaş ve büyü kullanımındaki sayaçlara bağlı. İstemcide ayrı ödül çarkı ve ödül kayıtları da var. (`AchvMng`, `AchvData`, `TurnTable`, `TurnTableData`.)

## Çevrimdışı emülatör doğrulaması

İlk yerel bölümde ok basılı tutularak atıldı. Sol sahnedeki sura sağdan yaklaşan düşmanlar, atış sonrası öldürme altını ve hasar sonrası düşman can çubuğu görüntülendi. Ateş simgesinden sürüklerken alan halkası ve hedef vurgusu göründü. Bırakınca mana azaldı. Savaş yenilgiyle sonuçlandı. Sonuç ekranındaki öldürme, deneyim ve bonus alanlarından yükseltme ekranına dönüldü. Ekran kanıtları `runtime-held-arrow.png`, `runtime-target-preview.png`, `runtime-mana-spent.png`, `runtime-round-end.png` ve `runtime-after-round.png`.

İleri bölüm ve boss kombinasyonları koddan okundu. Bu oynanış denemesi ilk bölüm ve yenilgi sonrası akışı kapsadı.
