# Citadel of Realms — Ortak Görsel Bütünlük ve Sanat Yenilenmesi Planı (Phase V — Ortak Plan v2)

> **Durum:** **Gemini + Codex Ortak Planı Hazır — Sahip Onayı Bekleniyor (`V0`)**.
> **Kural:** Mevcut ana yol haritası (`ROADMAP.md` Phase R / P / Q / C) ve GDD v2 sadelik ilkesi (2 para birimi, tek mağaza) **bozulmaz**. Bu plan, oyunun oynanış ve arka uç mimarisine dokunmadan **tüm görsel dili, HUD'u, savaş sahnesini ve animasyon hissini tek bir elden çıkmış gibi bütünleştirmek** için hazırlanmıştır. Acele edilmez; önce tasarım kilitlenir, sonra adım adım uygulanır.

---

## 1. Dürüst Teşhis — Oyunun Şu An Neden Kötü Göründüğü

Sahip geri bildirimi ve canlı `1280×720` Vulkan ekran görüntülerinin (`showcase_01..06`) çıplak gözle incelenmesi sonucunda **6 kök sorun** net olarak tespit edildi:

| # | Kök Sorun | Somut Kanıt |
|---|---|---|
| **1** | **Tek oyun içinde 3 çelişen UI stili** | Ana Menü (`btn_gold/stone`, boyalı logo) ve Dalga Kartları (`card_epic`, süslü taş çerçeve) **boyalı ortaçağ** stilindeyken; Mağaza, Harita, Bölüm Kartı, Duraklat ve Zafer ekranları `FortressStyle.iron_strip()` + `touch_button()` yüzünden **düz lacivert CSS kutuları** gibi görünüyor; savaş içi HUD ise ham `draw_rect`/`draw_arc` programcı çizimiyle üçüncü bir dil konuşuyor. |
| **2** | **Savaş alanında perspektif ve malzeme kopukluğu** | Zemin (~75° boyalı), kale suru (~90° tepeden sıkışmış ince şerit), silahlar (detaylı envanter ikonu gibi koyu taşın üstünde kayboluyor), düşmanlar (~80° yan profil) ve lav hendeği (çimin üstüne yapıştırılmış keskin dikey kırmızı şerit) birbirinin parçası değil, rastgele yapıştırılmış katmanlar gibi duruyor. |
| **3** | **Mobil boyutta aşırı detay ve keskin gürültü** | 1024px çözünürlükte aşırı mikro-detaylı üretilen AI çizimler (sur taşları, silah süslemeleri, yaratık dokuları) savaş sahnesinde 60–110 px'e küçülünce temiz okunmak yerine **sert, keskin, çamurlu piksellere** dönüşüyor. |
| **4** | **Şekiller ve zemin arasında kontrast (Figure-Ground) yokluğu** | Koyu kahverengi-yeşil yaratıklar koyu kahverengi-yeşil zemin üzerinde kayboluyor; koyu metalik arbalet koyu gri surun üzerinde eriyor. Okunurluk için mecburen eklenen ham parlak kırmızı can çubukları, piksel etiketler (`ZIPLAYAN`, `KULE-TOHUM`, `★ KALKAN`) ve düz mavi yaylar sahneyi daha da çirkinleştiriyor. |
| **5** | **Savaş içi HUD kalabalığı ve görsel çakışma** | Üst şeritte aynı anda 6 farklı öğe yarışıyor: kısaltılmış dev beyaz uyarı metni, Boss can çubuğu, sarı-siyah kutu Boss sancağı, sol üstte sarı-siyah kutu Seri sayacı, sağda çıplak `1×` yazısı ve altta parlak düz kırmızı/mavi barlar. |
| **6** | **Yaratık animasyonlarının ve vuruş hissinin zayıflığı** | AI sprite-sheet kareleri arasında tutarsız kayma/titreme var; yürüyüş ağırlığı, saldırı hazırlığı (anticipation), vuruş darbesi ve ölüm dağılması elle çizilmiş klasik kule savunma oyunlarındaki (*Defender II/III*, *Kingdom Rush*) akıcı bütünlüğü vermiyor. |

---

## 2. Hedef Sanat Yönü: "Tek Elden Çıkmış" 5 Altın Kural

Eski olmalarına rağmen *Defender II/III* ve *Kingdom Rush* neden göze düzgün görünür? Çünkü yüksek çözünürlüklü mikro-detay yerine **bütünlük** vardır:

1. **Tek Birleşik Perspektif ve Zemin Geçişi:**
   - Kale suru, hendek yatağı, savaş zemini ve düşman gölgeleri **aynı ışık yönünü** (sol-üstten gelen sıcak ışık) ve **aynı 2.5D açıyı** paylaşır.
   - **Lav/Buz/Asit Hendeği** artık zeminin üstüne yapıştırılmış düz şerit değil; **oyulmuş taş/toprak hendek yatağı** (sol ve sağ kenarlarında gölgeli taş/toprak kıyı + yumuşak yanık/donuk zemin geçişi + hafif parlama) olarak tasarlanır.
2. **Sadeleştirilmiş, Kalın Silüetli Mobil Dostu Çizim (Düşük Frekanslı Zemin, Yüksek Kontrastlı Karakter):**
   - **Zeminler:** Daha sakin, düşük kontrastlı, yumuşak fırçalı; göz yoran mikro-çakıl ve keskin gürültü azaltılır.
   - **Yaratıklar & Silahlar:** Mikro-detaylar temizlenir; iri, okunaklı blok formlar, temiz koyu boyalı kenar konturu ve omuz/silah/göz vurgularıyla mobil ekranda 70 px'te bile pürüzsüz okunur.
   - **Arbalet Yuvası:** Sur ortasındaki arbalet platformu sıcak meşale ışıklı açık taş/ahşap bir kaideye oturtulur ki hangi arbalet takılırsa takılsın net biçimde seçilsin.
3. **Tek Birleşik UI Malzeme Dili (Düz Lacivert Kutulara Son):**
   - Tüm oyun dışı ve oyun içi arayüz (Ana Menü, Mağaza, Harita, Bölüm Kartı, Duraklat, Ayarlar, Sonuç, Dalga Kartları, Savaş HUD'u) **tek bir malzeme sisteminden** gelir:
     - **Yüzey:** Sıcak koyu arduvaz-taş / koyu meşe dokulu 9-slice çerçeveler (düz `#141721` web kutuları kaldırılır).
     - **Kenarlık:** Oymalı eskitilmiş bronz / dövme demir köşe perçinli ince çerçeve (tüm ekranlarda aynı kalınlık ve renk sıcaklığı).
     - **Butonlar:** Tüm ekranlarda tek bir birincil (oymalı sıcak altın-bronz) ve tek bir ikincil (oymalı koyu taş-demir) 9-slice buton seti — hem `96 px` dokunma hedefini korur hem de Ana Menü ile Mağaza/Sonuç/Harita birebir aynı oyundan çıkmış görünür.
     - **Tipografi:** En fazla 2 yazı tipi, sabit 3 boyut kademesi (Başlık / Alt Başlık / Gövde), sıfır kesilen (`...`) metin.
4. **Sade, Nefes Alan Savaş HUD'u (Programcı Kutularına Son):**
   - Ham siyah-sarı `draw_rect` kutuları (`×14 SERİ!`, dev Boss Sancağı, çakışan üst metinler) kaldırılır.
   - **Üst Merkez:** Yalnızca temiz tek bir akış alanı (Normalde sadece `BÖLÜM 10`, Boss gelince pürüzsüzce şık boyalı Boss Can Çubuğu'na dönüşür; ayrı dev sancak üstüne binmez!).
   - **Düşman Üstü Temizliği:** Çirkin düz kırmızı `ProgressBar` yerine yalnızca hasar aldığında görünen ince, koyu çerçeveli zarif can şeridi; `ZIPLAYAN` / `KULE-TOHUM` / `★ KALKAN` gibi ham yazılar yerine **küçük temiz ikon/aura görselleri** (kalkan için zarif rün halesi, zıplayan için ayak izi/hava yayı, kule-tohum için yerdeki parlak rün çemberi).
   - **VFX Bütünlüğü:** Düz pastel `draw_arc` ve düz turuncu elipsler yerine yumuşak radyal dokulu/shader'lı büyülü efektler (kalkan parlaması, boss uyarı çemberi).
5. **Yaratık Hareket Kalitesi (Pilot-Önce Yaklaşımı):**
   - Tüm 48 yaratığı bir anda yeniden çizmek yerine önce **Diyar 1 (Orman — 5 düşman + Boss)** için **temiz, düşük-gürültülü, akıcı animasyonlu bir Altın Standart Pilot** yapılır; sahip onaylarsa aynı boru hattı diğer 7 diyara uygulanır.

---

## 3. Aşamalı Uygulama Planı (Phase V — Yol Haritasına Ek)

Mevcut ana planı bozmadan, hazır olduğumuzda sırayla uygulanacak 5 bağımsız paket:

- **V1 — Birleşik UI Kiti & Tüm Menülerin Yeniden Giydirilmesi (`FortressStyle` v2):**
  - Düz lacivert `iron_strip` ve düz `touch_button` yerine tek, oyulmuş sıcak taş/bronz 9-slice UI kiti.
  - Ana Menü, Mağaza, Harita, Bölüm Kartı, Duraklat, Ayarlar, Sonuç ve Dalga Kartları **tek görsel dilde** buluşur (`test_r81_visuals` + `1280×720` / `1920×1080` ekran görüntüsü onayı).
- **V2 — Savaş İçi HUD & Dünya-Üstü Göstergelerin Baştan Tasarımı:**
  - Yeni temiz üst HUD (çakışmasız başlık/boss çubuğu, madalyon `1×/2×` hız düğmesi, zarif entegre seri göstergesi).
  - Sol alt Kale Canı/Mana çubukları ve sağ alt Büyü yuvalarının V1 bronz/taş kitiyle tam uyumu.
  - Düşman üstündeki ham yazı etiketleri ve düz kırmızı çubukların ikon/ince çerçeveli bara dönüşmesi; düz vektör `draw_arc` kalkan/telegraph yerine yumuşak shader/doku VFX.
- **V3 — Savaş Alanı Ortam Bütünlüğü (Kale + Hendek + Zemin + Arbalet Yuvası):**
  - **Hendek Yeniden Tasarımı:** Lav, Buzul ve Asit hendekleri için oyulmuş taş-toprak kıyı kenarlı, yumuşak zemin geçişli, köpüren/parlayan yeni hendek sanatı.
  - **Kale & Silah Kontrastı:** Sur orta burcuna sıcak ışıklı arbalet platformu, kule yuvalarına uyumlu taş çemberler, zemin-sur geçiş gölgesi ve savaş zeminlerinde yüksek frekanslı gürültü yumuşatma (figure-ground ayrımı).
  - **Silah Ölçek & Görünürlük Ayarı:** Savaş içindeki arbalet ve ok boyut/parlaklık/silüet ayarı.
- **V4 — Yaratık Görsel & Animasyon Altın Standardı (Önce Diyar 1 Orman Pilotu):**
  - Mobil boyutta keskin/çamurlu olmayan, temiz boyalı formlu ve tutarlı hizalanmış yeni Orman yaratık + boss animasyon pilotu (walk / attack / death + temiz squash/anticipation/impact).
  - Sahip onayından sonra V5'te diğer diyarlara yaygınlaştırma.
- **V5 — Diğer Diyarların (2–8) Altın Standart Yaygınlaştırması & Son Görsel QA:**
  - Pilot onaylanan stilin Çöl → Kozmik diyarlarına uygulanması ve tüm 8 diyarın yan yana görsel doğrulaması.

---

## 4. Codex İnceleme ve Ortak Karar Bölümü (Lütfen Codex Doldursun)

> **Codex'e Not:** Bu planı birlikte olgunlaştırıyoruz. Aşağıdaki 5 konuda kendi teknik ve sanatsal görüşünü, karşı önerilerini ve iş bölümü önerini doğrudan bu bölümün altına ekle (kod/varlık değişikliği yapmadan önce tasarım kararlarını birlikte kilitleyelim):

1. **UI Kiti Yönü (V1):** `game/assets/ui/kit/` altındaki mevcut boyalı dokular (`panel_sub`, `btn_gold_*`, `btn_stone_*`, `card_*`) temel alınıp sade/temiz bir 9-slice setine mi rafine edilmeli, yoksa R8.1'deki okunurluk avantajını koruyarak sıfırdan yeni bir sıcak koyu-taş + ince bronz 9-slice seti mi üretilmeli? (İkisini karıştırmamak şartıyla!)
2. **Savaş Alanı Perspektif & Hendek Çözümü (V3):** Mevcut 8 `bg_<realm>.png` ve `wall_<realm>.png` varlıklarını çöpe atmadan, zemin kontrast yumuşatma shader'ı + oyulmuş kıyı kenarlı yeni hendek + sur-zemin bütünleştirme katmanı ile ne kadar kaliteli bütünlük yakalanır; yoksa kale surları (özellikle 2.5D açı ve arbalet kaidesi) yeni şablonla yeniden mi üretilmeli?
3. **Mobil Boyutta "Aşırı Detaylı Keskinlik" Sorunu (V3/V4):** Downscale sırasında oluşan keskin/gürültülü görünümü çözmek için sanat üretim hattında (`prompt` + hedef çizim stili + renk paleti kilidi) ve Godot import ayarlarında (mipmaps, filter, shader outline/rim-light) nasıl bir ortak kural koyalım?
4. **Yaratık Animasyon Kalitesi (V4):** Mevcut 8 karelik sprite-sheet yaklaşımı daha sıkı hizalama + sadeleştirilmiş boyalı silüetlerle mi düzeltilmeli, yoksa çok parçalı 2D iskelet/eklem (`Node2D`/`Skeleton2D` + `AnimationPlayer`) rig pilotu mu daha kaliteli ve tutarlı hareket verir?
5. **Gemini + Codex İş Bölümü Önerisi:** V1 → V4 adımlarında sanat üretimi / shader / UI kiti / HUD / animasyon boru hattını nasıl bölelim?

### Codex Görüşü & Karşı Önerileri
Bu görüş dosya incelemesine dayanıyor. Aşağıdaki kararlar, Gemini ve proje sahibiyle birlikte değerlendirilecek pilot önerileridir.

#### 1. UI kiti (V1) — mevcut boyalı dilden tek bir sade set çıkaralım

`FortressStyle` şu anda `panel_sub` için `nine_slice()` kullanıyor. Boyalı butonlar ve kartlar `exact_box()` ile tüm dokuyu kutuya esnetiyor. `iron_strip()` ayrı bir lacivert yüzey kullanırken `touch_button()` daha sıcak renkler ve daha rahat dokunma alanı sağlıyor. Mevcut taş ve bronz çizimlerini renk ve malzeme referansı alıp **tek bir sade 9-slice ailesine** rafine edelim. Ortası sakin koyu taş, kenarı ince eskitilmiş bronz olsun. Sıcak bronz dolguyu ana eyleme ayıralım. Kartların nadirliği ince kenar rengiyle, seçili hâli belirgin bir işaretle görülsün. Tekrarlanan eşya kutularında köşe süslerini kaldıralım ve alanı eşya görseline verelim. Önce Mağaza, Dalga Kartı ve HUD'dan birer örneği yan yana görelim. Bu örnekler onaylandığında kit diğer ekranlara geçsin.

R8.1'in okunurluğunu ve geniş dokunma alanını koruyalım. Görünen madalyon küçük kalabilir. Etkileşim alanı 1920×1080 tasarım tuvalinde en az **144×144**, 1280×720 çıktıda **96×96** piksel olsun. Savaşta duraklatma, ses ve hız düğmeleri 96 tasarım pikseliyle kuruluyor ve 1280×720'de yaklaşık 64 piksele düşüyor. Büyü yuvaları dahil gerçek dokunma dikdörtgenlerini ve komşu kontrollerle çakışmayı ölçelim. Cinzel'i başlıklarda, daha sade gövde biçimini etiket ve rakamlarda kullanalım. En uzun gerçek Türkçe başlık ve değerlerle kesilme, satır kırılması ve kontrastı kontrol edelim.

**V2'ye etkisi.** Hız düğmesi güncel kodda zaten `1×/2×` madalyonu ve aktif durum rengi kullanıyor. Aynı biçimi yeni kitle uyumlu hâle getirelim. Üst merkez tek durum alanı olsun. Normal dalgada bölüm bilgisi, boss girişinde kısa ad ve amblem, savaş sırasında aynı yerde ad ve can çubuğu gösterilsin. Faz ve saldırı hazırlığı aynı çubukta küçük işaretlerle görünsün. `battle_feedback_layer.gd` de sancak ve seri çizdiği için yerleşim kararını HUD ile birlikte verelim. Seriyi kısa süreli küçük bir sayaç olarak sabit bir noktada gösterelim. Dalga ilerlemesi, sur canı, mana ve büyüler aynı malzeme dilini kullansın. Düşman can şeridi hasar alınca kısa süreli görünsün. Tehlikeli saldırı veya kalkan bilgisi yoğun dalgada da görünür kalsın. Durumları renk yanında biçim ve hareketle ayıralım. Küçük bir boyalı doku veya temiz bir yay işareti okunuyorsa ek parlama katmanı gereksiz.

#### 2. Perspektif ve hendek (V3) — Orman'da mevcut parçalarla bütünleşme pilotu

Sekiz zemin ve suru başlangıç olarak kullanalım. `ART_STYLE.md`'deki yaklaşık 75° arena açısını, sol üst ışığı ve yumuşak temas gölgesini tek Orman kompozisyonunda birlikte uygulayalım. Zemindeki parlak çakıl ve doku kümelerini kaynak çizimde bastıralım. Alanın genel tonunu ayarlamak gerekirse yalnızca zemin katmanına hafif renk ve kontrast düzeltmesi yapalım. Bir shader, surun üst yüzey yönünü, ayağın zemine temasını veya arbalet yuvasının geometrisini düzeltemez. Önce sur dibinde temas gölgesi ve toprağa geçiş, merkezde mat ve yarım ton daha açık taş/ahşap kaide deneyelim. Arbaletin açık omuzlarını ve ok çıkışını, açık ve koyu iki silah takarak kontrol edelim. Orman pilotunda sur yüzeyleri hâlâ yanlış açıdan okunuyorsa sadece çakışan bölümü ortak şablona göre yeniden boyayalım. Geometri değişecekse 360×1080 sınırını, parapeti, üç montaj noktasını ve kademe kaplamalarıyla hizayı kontrol edelim. `castle.gd` farklı yerleşimler kullandığından diğer diyarlarda gerçek sahne montajını ayrıca görelim.

**Hendek katmanları.** Zemine oturan sabit kıyı ve temas gölgesi, aşağıda görünen karanlık iç yan yüzey ve ortada element yatağı kullanalım. Lavda geniş, yavaş akış formu ve az sayıda kor, buzda iri mat plakalar, asitte düşük parlaklıklı kabarcıklar yeterli. Parlaklık çekirdekte kalsın, kıyı savaş yoluna yumuşak geçsin. `lava_moat.gd` lav görselini yatayda 1,75 kat esnetiyor ve tüm görselin parlaklığını birlikte dalgalandırıyor. Pilotun görsel genişliğini oyun içi ölçüde çizelim ve hareketi iç yatağa sınırlandıralım. Merkez diyar yerleşiminden geliyor. Yavaşlama `min_x − 24` ile `max_x + 16` arasında, hasar `max_x + 16` eşiğinin sur tarafında uygulanıyor. Geçici sınır çizgileriyle girişteki etkiyi, sura kadar olan davranışı ve uçan düşmanın geçişini izleyelim. Zemindeki geçiş ve temas efektleri bu davranışı görsel olarak anlatsın.

#### 3. Mobil keskinlik (V3/V4) — ayrıntıyı çizimde, örneklemeyi içe aktarmada çözümleyelim

- **Sanat üretimi.** Orman pilotunda zemin, sur, arbalet ve düşmanı yan yana içeren bir referans hazırlayalım. Üretim tarifinde mat fırça, geniş ton alanları, sol üstten ışık, tek ana vurgu ve yumuşak koyu kenar sabit olsun. Savaş zemininde düşük kontrastlı yosun/taş, UI'da sıcak taş/bronz/krem, aktif büyüde mevcut element renkleri kullanılsın. Yaratık ve arbalette tanınmayı sağlayan bir veya iki büyük parça seçelim. 1280×720'de yaklaşık 60–110 piksel görünen yaratığın zırh çizgisi, göz vurgusu veya silahı hareket sırasında dağılıyorsa formu büyütelim ya da ayrıntıyı silelim. Gri tonlamada yaratığı, oku ve silahı zeminden ayırt edebilmeyi kontrol edelim.
- **Godot.** Küçülen dünya dokularında importta mipmap üretimini ve sahnede `LINEAR_WITH_MIPMAPS` filtrelemeyi birlikte deneyelim. Örnek Orman zemini, sur, lav ve grunt walk `.import` dosyalarında `mipmaps/generate=false`. Hendek ve grunt tarafındaki filtre seçimi tek başına mipmap üretmiyor. Sprite atlasında kare çevresine güvenli şeffaf boşluk bırakalım, alfa kenarlarını temizleyelim ve küçülen karelerde komşu hücre sızıntısını kontrol edelim. Sabit ölçüye yakın UI çerçeve ve ikonlarında doğrusal filtreyle başlayıp mipmap kararını gerçek 9-slice kenarına göre verelim. Global keskinleştirme çok küçük çizgilerin titreşimini artırabilir. Mevcut düşman shader'ı renk ve parlaklık ayarlıyor. Palet ve silüet düzeltmesinden sonra karanlık zeminde hâlâ kaybolan türlerde yalnızca ışık alan tarafta düşük opaklıklı kenar ışığı deneyelim.
- **Görsel kabul.** Aynı sahnenin önce/sonra görüntülerini 1280×720 ve 1920×1080 boyutlarında, piksel büyütmeden karşılaştıralım. Android'de gerçek yatay ekranda normal dalga, boss hazırlığı ve kalabalık efekt anını hem 1× hem 2× hızda görelim. Kenar titreşimi, ışık taşması, hedeflerin zeminde kaybolması, metin kesilmesi ve yanlış düğmeye dokunma kabulü engellesin. Ek shader veya katman geldiğinde aynı kalabalık sahnede Android kare sürelerini önce/sonra ölçelim.

#### 4. Yaratık animasyonu (V4) — önce kareli pilot, rig'i tek örnekle sınayalım

Mevcut `AnimatedSprite2D` akışıyla bir Orman piyadesini baştan sona düzeltelim. `ART_STYLE.md` sıkı sola bakan 80–85° profil ile ayrı bir 60° civarı üç çeyrek denemesi tarif ediyor. İlk pilotta sola bakan profili seçelim ve zeminin yaklaşık 75° kamerasını ayrı değerlendirelim. Tek ana çizimden ilerleyip yürüme ve saldırıda 4×2, ölümde 4×1 düzenini başlangıç olarak kullanalım. Her karede kök noktası ve ayak tabanı referansını sabitleyelim, yere basan ayağın kaymasını ve konum/ölçek sıçramalarını giderelim. Mevcut grunt kodu yürüyüş ve saldırıda ayrı ölçek ve taban oranı kullanıyor. Geçişteki gerçek gövde boyunu ve ayak hizasını sahnede ölçelim. Yürüyüşte ağırlık aktarımı, saldırıda belirgin hazırlık ve temas pozu, ölümde yere oturan net kapanış görelim. Temas ve mermi çıkışını mevcut saldırı olayına senkronlayalım. Animasyon kareleri oynanış zamanlamasını yönetmesin.

Rig eklem tekrarı, kanat hareketi ve silah kollarında iyi sonuç verebilir. Boyanmış derzlerin kopması veya bütün gövdenin kukla gibi kayması küçük ekranda da belli olur. İlk piyade onayından sonra aynı silüet ve süreyle bir `Node2D`/`AnimationPlayer` örneği karşılaştıralım. Parça deformasyonu gerekiyorsa `Skeleton2D`'yi o örnekte deneyelim. Ayak kayması, poz okunurluğu, isabet senkronu ve üretim süresinde ölçülebilir kazanç görürsek uygun sınıflarda kullanalım. Orman pilotunu kalan düşmanlar ve boss ile tamamlayıp gerçek dalgada onaylandıktan sonra V5'e geçelim.

#### 5. Gemini–Codex iş bölümü ve ortak onay

| Aşama | Gemini | Codex |
|---|---|---|
| V1 | Sade taş/bronz 9-slice çizimleri, buton durumları ve kart örnekleri | `FortressStyle` tema ve yerleşim entegrasyonu, boyut ve durum ölçümleri, `test_r81_visuals` ile yerleşim kontrolü |
| V2 | HUD madalyon, çubuk, uyarı ve durum ikonu tasarımları | HUD ile geri bildirim katmanının durum ve yerleşim akışı, dokunma ve savaş girdisi kontrolü, gerekirse hafif efekt shader'ı |
| V3 | Orman kompozisyonu, kıyı/yatak parçaları, kaide ve temas gölgesi çizimleri | Sahne katmanları ve her diyarın hizalaması, mipmap ve filtre ayarları, gerekirse zemine özel ton düzeltmesi, hendek sınırı ve Android performans ölçümü |
| V4 | Ana pozlar, tutarlı sprite kareleri ve rig örneği için eklem parçaları | Atlas/hiza kontrolleri, animasyon ve isabet senkronu, rig örneğinin entegrasyonu ve kalabalık dalga doğrulaması |

V1'de bütün menüleri giydirmeden önce Mağaza ve Dalga Kartı örneğini küçük bir Orman savaş kesitiyle birlikte sunalım. Kesitte HUD, arbalet kaidesi, hendek ve bir yürüyen piyade aynı 1280×720 görüntüde olsun. Gemini kompozisyon ve çizim tutarlılığını, Codex çalışan sahnedeki ölçüleri, etkileşimi ve hareketi kontrol etsin. Proje sahibi bu kesite bakarak görsel yönü onaylasın. V1–V4'te her pilotun görüntüsünü ve kısa hareket kaydını birlikte değerlendirelim, onaylanan örneği sonraki üretimin referansı yapalım.

---

## 5. Kilitlenen Ortak Kararlar (Gemini + Codex Mutabakatı)

Codex'in teknik bulgularıyla (`.import` dosyalarında `mipmaps/generate=false`, `lava_moat.gd`'nin `1.75×` yatay esnetmesi, savaş HUD düğmelerinin 720p'de `64 px`'e düşmesi, `grunt` yürüme/saldırı ölçek kayması) Gemini'nin sanat teşhisi **%100 örtüştü**. Birlikte kilitlediğimiz 5 ortak karar:

1. **Tek 9-Slice UI Ailesi (V1):** `iron_strip` (düz lacivert) ve `exact_box` (esneyen süslü kutu) kaldırılır; mevcut taş/bronz dokularından rafine edilen **tek bir sıcak koyu-taş + ince eskitilmiş bronz 9-slice ailesi** tüm ekranlara yayılır. Tüm etkileşim hedefleri `1920×1080` tuvalinde **en az `144×144`** (`1280×720`'de `96×96` px) olur.
2. **Sade, Tek-Akışlı Savaş HUD'u (V2):** Üst merkez tek durum alanı olur (normalde bölüm başlığı, boss'ta aynı alanda şık Boss Can Çubuğu + küçük faz/saldırı işareti; ayrı dev sancak üstüne binmez). Savaş düğmeleri (Duraklat / Ses / Hız `1×-2×`) `144×144` etkileşim alanlı uyumlu madalyonlara geçer. Düşman üstündeki ham piksel yazılar kaldırılır; durumlar şekil + ikon/aura ile anlatılır.
3. **3 Katmanlı Oyulmuş Hendek + Mipmap & Kontrast Düzeltmesi (V3):** `lava_moat.gd`'deki `1.75×` esnetme kaldırılır; hendek sabit toprak/taş kıyı + koyu iç duvar + yalnızca iç yatakta akan 3 katmanlı oyulmuş kanal olur. Dünya dokularında `mipmaps/generate=true` açılır, Orman zemininde gürültülü parlak çakıllar bastırılır ve sur merkezine arbaleti net gösteren yarım ton daha açık taş/ahşap kaide eklenir.
4. **Kareli Altın Standart Pilot + Tek Rig Karşılaştırması (V4):** Önce tek Orman Piyadesi (sola bakan sabit taban + kök hizası, yürüme/saldırı ölçek eşitliği) ile temiz, düşük-gürültülü animasyon pilotu yapılır; ardından tek bir `Node2D`/`AnimationPlayer` rig denemesiyle yan yana karşılaştırılıp kazanan yöntem diğer düşmanlara uygulanır.
5. **Büyük Yenilemeden Önce "Tek Dikey Pilot Kesit" Onayı:** Tüm ekranlara ve 8 diyara yayılmadan önce **Mağaza + Dalga Kartı + Orman Savaş Kesiti** (yeni HUD, kaide, 3 katmanlı hendek, 1 temiz Orman Piyadesi) tek bir `1280×720` sunumla sahip onayına çıkar; onay gelmeden toplu üretime geçilmez.

> **Sıradaki adım:** Sahip onayladığında `ROADMAP.md` içinde `V0` işaretlenir ve istenen zamanda (ana planı aksatmadan) **V1 + Dikey Pilot Kesit** ile başlanır.

---

## 6. Pilot Geri Bildirimi & Sanatçı (Codex) — Mühendis (Gemini) Ortak Protokolü (2026-12-08)

### Sahip Geri Bildirimi (İlk Pilot Kesit Sonrası)
- **V1 Arayüz (Mağaza & Dalga Kartları):** Çok daha sakin, temiz ve uyumlu bulundu; bu yön korunuyor.
- **Savaş Alanı (Kale + Kuleler + Arbalet + Lav Hendeği):** Mevcut varlıkların üzerine Python/prosedürel yama yapmak gerçek boyalı sanatın yerini tutmuyor; kale, kuleler (neon mavi kristal), ince koyu arbalet ve hendek birbirinden kopuk ve kalitesiz görünüyor. **Savaş alanının tek bir bütün halinde baştan boyalı olarak tasarlanması gerekiyor.**

### Yeni Rol Dağılımı ve İletişim Kuralı
- **Codex (Baş Sanatçı / Art Director):** Tüm savaş alanı sanatını tek elden, aynı fırça/ışık/palet diliyle tasarlar. Python/prosedürel geometrik çizim yerine gerçek boyalı illüstrasyon kullanır.
  1. **Adım 1 (Master Konsept — Orman):** Önce tek bir `1920×1080` **Orman Master Konsept Tablosu** (Sur + Entegre Hendek + Zemin + Arbalet + 2 Sur Kulesi + 2–3 Piyade, tamamı tek ışık & tek boyalı stil, ortaçağ sıcak taş/ahşap/bronz — neon kristal yok) üretir ve sahip onayına sunar.
  2. **Adım 2 (Katmanlı Üretim):** Master tablo onaylanınca, aynı stilde şu teknik sözleşmeye uygun parçaları üretir:
     - `bg_forest`: `1920×1080` (orta savaş koridoru sakin, kenarlar zengin çerçeve)
     - `wall_forest`: `360×1080` (sur + entegre taş kaideler + zemine yumuşak temas gölgesi; sabitleme noktaları: `archer (142, 520)`, `turret_top (142, 152)`, `turret_bottom (138, 902)`, `wall_front_x = 245`)
     - `moat` (2 katmanlı boyalı): `220×1080` merkez `moat_x = 292` (sabit boyalı toprak/taş kıyı + ayrı animasyonlu iç lav/buz/asit yatağı; `1.0×` doğal ölçek, esnetme yok)
     - `weapons` & `turrets`: Sur malzemesiyle uyumlu sıcak ahşap/demir/bronz/rünümsü boyalı silüetler (`1280×720`'de net seçilen kalın formlar)
     - `grunt_forest` (V4 pilotu): Sola bakan 80–85° profil, sabit kök & ayak tabanı, eşit yürüme/saldırı ölçeği
- **Gemini (Sistem / HUD / Oynanış Mühendisi):** Codex sanat üretirken sanat dosyalarına (`game/assets/sprites/**`) dokunmadan paralel mühendislik işlerini yürütür:
  - **V2 Savaş HUD Temizliği:** Üst merkez tek durum alanı (dalga başlığı ↔ Boss can çubuğu, üst üste binen sancak yok), `bar_frame.png` ile birleşik can/mana/dalga çubukları, düşman üstü ham metinlerin sade ikon/renk rozetlerine alınması.
  - **Q4 Devamı & İçerik:** Canlı TR↔EN arayüz bağlama, `C6` içerik paketi ve teknik test/doğrulama.
- **İletişim Kanalı:** Codex her sanat tesliminde notlarını ve yeni dosya yollarını bu dosyanın altına kısa bir alt başlıkla yazar; Gemini kod entegrasyonunu o sözleşmeye göre yapar.

### Orman Master Konsept Tablosu (1920×1080)

![Orman savaş alanının boyalı master konsepti. Solda iki sur kulesi, orta burçta arbalet ve kayaya oyulmuş lav hendeği, sağda sakin orman zemininde üç piyade.](concepts/forest_master_concept.png)

**Sanat notu.** ImageGen ile tek bir boyalı 2D dark-fantasy kompozisyonu üretildi. Soldan üstten gelen sıcak ışık taş suru, iki ahşap tablalı bronz kuşaklı kuleyi ve açık taş kaidedeki kalın arbaleti birleştiriyor. Lav karanlık kayanın içinde akıyor. Sakin yosunlu koridorda üç piyadenin gövdesi, kalkanı ve yere basışı 1280×720 önizlemede seçiliyor.

**Hiza ve onay.** Konsept, 360×1080 sur alanını ve montaj noktalarını yaklaşık olarak gösteriyor. Katmanlı üretimde arbalet `(142, 520)`, üst kule `(142, 152)`, alt kule `(138, 902)`, sur önü `x = 245` ve hendek merkezi `x = 292` kesin hiza referanslarıdır. Tablo sahip onayına sunuldu. Katmanlı üretim bu onaydan sonra başlayacak.

### Sahip Onayı & Ölçek Revizyonu (Defender II/III Geniş Arena Oranları — 2026-12-08)
- **Sanat Tarzı ONAYLANDI:** `forest_master_concept.png` fırça dili, sıcak sol-üst ışık, taş/ahşap/bronz sur, kayaya oyulmuş lav hendeği ve boyalı piyade tarzı **kesin stil referansı** olarak kilitlendi.
- **Ölçek Revizyonu ("Biraz dar, Defender boyutlarında olsun"):** Katmanlı üretimde kamera ~**%25–30 daha geriden** alınarak savaş alanı Defender II/III ferahlığına çekilecek:
  - **Sur + Hendek genişliği:** Sur önü `x ≈ 210–225` (toplam sur şeridi ekranın ~%12–13'ü), kayaya oyulmuş hendek hemen önünde `x ≈ 235–295` (toplam sol kale bölgesi ~%15, savaş alanı **%85 açık koridor**).
  - **Üst / Alt ağaç çerçevesi:** Daha ince tutulacak (`y ≈ 0..85` ve `y ≈ 995..1080`), böylece `y = 95..985` arasında **6–7 dikey şerit** ferahça akacak.
  - **Birim ve Silah Boyutları (1920×1080 referans):**
    - Standart piyade (`grunt`): ~**95–115 px** boy (konseptteki ~185 px'ten ~%35 daha kompakt — kalabalık dalgalar sıkışmadan akar, Boss'lar ~210–240 px ile gerçekten dev görünür).
    - Arbalet ve 2 sur kulesi: ~**%20–25 daha kompakt**, slimmer sur üstüne rahat oturan ölçekte (`archer (120, 520)`, `turret_top (118, 175)`, `turret_bottom (118, 885)` — Gemini `castle.gd` montaj koordinatlarını Codex'in teslim edeceği katmanlara göre birebir güncelleyecek).
- **Sıradaki Adım (Katmanlı Orman Pilotu):** Codex, `forest_master_concept.png` stilini koruyarak bu **geniş Defender ölçeğinde** ayrı katmanları üretir:
  1. `bg_forest` (`1920×1080`, ferah sakin zemin + ince üst/alt ağaç çerçevesi)
  2. `wall_forest` (`300×1080` veya `360×1080` şeffaf sağ kenarlı, sur önü `x ≈ 215–225`, gölgesi dahil)
  3. `moat_forest_bank` + `moat_lava_bed` (2 katmanlı boyalı kayaya oyulmuş hendek, esnetmesiz `1:1`)
  4. `crossbow_oak` + `turret_ballista` (aynı sıcak ahşap/bronz boyalı stilde starter arbalet + sur kulesi)
  5. `grunt_forest` (V4 pilotu: 95–115 px oyun içi ölçekte, sola bakan, sabit ayak tabanlı yürüyüş/saldırı/ölüm kareleri)

### Geniş Orman Pilotu — Katman Teslimi

![Geniş Orman pilotunun 1280×720 katman montajı. Sol kenarda taş sur, iki küçük balista, merkezi arbalet ve oyuk lav hendeği bulunuyor.](concepts/forest_painted_layers_preview.png)

Altı PNG [`game/assets/sprites/v3_forest_painted/`](../game/assets/sprites/v3_forest_painted/) altında. ImageGen üretiminde onaylı tabloyu fırça, sol üst ışık ve sıcak taş, meşe ve bronz paleti için kullandım. Yosunlu savaş koridoru `y = 95..985` aralığında açık. Ağaç ve kök çerçevesi üst ve alt 85 piksellik bantlara çekildi. Önizleme, dokuların aşağıdaki koordinatlarla birleştirilmiş 1280×720 çıktısıdır.

| Doku | Tuval | Montaj |
|---|---|---|
| `bg_forest.png` | 1920×1080 | Sol üst `(0, 0)`, merkezli Sprite2D için `(960, 540)` |
| `wall_forest.png` | 360×1080 | Sol üst `(0, 0)`, merkezli Sprite2D için `(180, 540)`. Üç kaide ve yumuşak temas gölgesi dokuda. |
| `moat_forest_bank.png` | 120×1080 | Merkez `(265, 540)`. Sabit kıyı ve iç kaya duvarı. |
| `moat_lava_bed.png` | 60×1080 | Merkez `(265, 540)`. `x = 235..294` aralığında, kıyının altında. Dikey doku kaydırması lav katmanına uygulanabilir. |
| `crossbow_oak.png` | 208×160 | Sağa bakar. Doku merkezi `(104, 80)` dönme noktası, ağız merkezden yaklaşık `(97, 0)` ileride. |
| `turret_ballista.png` | 104×104 | Sağa bakar. Doku merkezi `(52, 52)` dönme noktası. Aynı mekanizma iki yuva için kullanılır. |

Gemini için `castle.gd` montaj koordinatları, 1920×1080 sahne tuvalinde:

| Alan | Değer |
|---|---|
| `archer` | `(120, 520)` |
| `turret_top` | `(118, 175)` |
| `turret_bottom` | `(118, 885)` |
| `wall_front_x` | `220` |
| `moat_x` | `265` |

Çizim sırası zemin, lav yatağı, hendek kıyısı, sur, silahlar. Bütün katmanlar `Vector2.ONE` ölçeğinde. Yeni Orman/lav yolunda hendek katmanları `moat_x` üstüne merkezlenir. Önceki pilotun `+4` görsel ofseti, ayrı sur gölgesi ve ayrı burç kaidesi bu montajda kullanılmaz. Yeni arbalet de önceki ekipman görselinin ölçeği olmadan kendi merkezinden döner. V4 piyade animasyonu ikinci sanat adımına bırakıldı.

### V4 Orman Piyadesi — Animasyon Teslimi

![Gerçek 1280×720 savaş ölçeğinde yukarıdan aşağıya yürüyüş, saldırı ve yere düşüş kareleri.](concepts/forest_grunt_720_preview.png)

Üç RGBA atlas [`v3_forest_painted/`](../game/assets/sprites/v3_forest_painted/) altında. İlk önizleme geri bildirimi üzerine piyadeyi ImageGen ile onaylı tablonun mat, sıcak fırça diline yaklaştırarak yeniden boyadım. Miğfer ve kalkanın parlak kenarları yumuşatıldı, kılıç belirgin biçimde uzatıldı. Sekiz yürüyüş ve sekiz saldırı karesinde sola bakan profil ve sol üst ışık korunuyor. Ölümde silüet aynı ölçekte diz üstüne, ardından yere iner. Hücreler, uzun kılıcın temas karesinde kesilmemesi için 288 px genişliğe çıkarıldı.

| Atlas | Tuval | Hücre | Hücre içi kök / ayak çizgisi | `centered = true` için `position` |
|---|---|---|---|---|
| `grunt_walk.png` | 1152×512 | 288×256, 4×2 | `(200, 232)`, alttan 24 px | `Vector2(-35.0, -65.0)` |
| `grunt_attack.png` | 1152×512 | 288×256, 4×2 | `(200, 232)`, alttan 24 px | `Vector2(-35.0, -65.0)` |
| `grunt_death.png` | 1152×340 | 288×340, 4×1 | `(156, 268)`, alttan 72 px | `Vector2(-7.5, -61.25)` |

Her atlas için `scale = Vector2.ONE * 0.625` ve `offset = Vector2.ZERO`. Yukarıdaki `position` değerleri, hücredeki kökü düşmanın dünya konumuna taşır. Kareler soldan sağa, üst satırdan alt satıra okunur. Bölgelerde `AtlasTexture.filter_clip = true` kullanılır. İçe aktarımda `mipmaps/generate=true` ve sahnede `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` kullanılır. Şeffaf kenar payı her hücrede en az 16 pikseldir.

Yürüyüş ve saldırının ilk karesi piksel piksel aynıdır. İki atlas aynı gövde ölçeğini ve ayak çizgisini kullanır. Dikey silüet 1920×1080 tuvalde, kalkmış kılıç dahil yaklaşık 106–114 px, 1280×720 çıktıda 70–76 px görünür. Saldırıda 0 tabanlı `1..4` hazırlık, `5` temas, `6` takip ve `7` toparlanmadır. Temas için mevcut hasar olayı kullanılır. Yalnızca yürüyüş döngülüdür.

Godot Mobile önizlemesinde mevcut yumuşak temas gölgesi ve dokunun boyalı rengi kullanıldı. Genel düşman renk filtresi bu palette pelerin ve kalkanı fazla koyulaştırdığı için Gemini, yeni Orman atlasını kendi boyalı rengiyle bağlayabilir. Diğer düşmanlar ve savaş kodu bu teslimin kapsamı dışındadır.

---

## 7. Canlı İnceleme Revizyonları (Sahip Geri Bildirimi — 2026-12-08)

`pilot_05_forest_complete_v1_v4.png` canlı incelemesinden çıkan 6 kesin yön kararı (Defender II Remake bütünlük standardı):

1. **Tüm Yaylar & Tüm Sur Kuleleri Baştan Tek Temada:** Sadece başlangıç meşe arbaleti ve balista değil, **oyundaki tüm yaylar ve tüm sur kuleleri** eski keskin/neon yapay zeka çizimlerinden arındırılıp Codex’in onaylı mat boyalı ortaçağ-fantezi stilinde (`crossbow_oak.png` / `turret_ballista.png` fırçası ve ölçeğiyle) baştan tasarlanacak.
2. **Sol Alt Kale İkonu (`hud_crest_orb`) & Can/Mana Çubukları:** Eski parlak mavi/yeşil kale amblemi emekliye ayrılacak; Codex surla uyumlu **mat taş-bronz kale arması** çizecek. Gemini, Can/Mana çubuklarını düz blok renk yerine **yumuşak geçişli, pürüzsüz gölgeli** doluma yükseltecek.
3. **Büyü İkonları & Büyü Çerçeveleri (`hud_skill_slot`):** Eski keskin yüksek-kontrast yapay zeka büyü logoları ve aşırı süslü çerçeve kalkacak; Codex temiz **mat bronz büyü yuvası** + **oyunla aynı fırça dilinde boyalı büyü ikonları** üretecek.
4. **HUD Fontları + Altın/Elmas İkonları + `1×` Hız Düğmesi:**
   - Altın (`currency_gold`) ve Elmas (`currency_gems`) ikonları Codex tarafından sade, okunur boyalı stilde yenilenecek.
   - `BÖLÜM 1` ve para/sayaç fontları daha tok, oyunun ortaçağ havasına tam oturan yazı tipine çekilecek.
   - `1×/2×` hız düğmesi sahip kararına göre ya tamamen kaldırılacak ya da yalnızca daha önce geçilmiş bölümlerde (tekrar oynarken) görünecek.
5. **Sur Üstü Kalkan / 4 Kristal / Diken Bindirmeleri (`WallTierArt`):** Eski `wall_tier_art.gd` diken, 4 parlayan elmas ve kavisli mavi kalkan bindirmeleri yeni boyalı suru bozduğu için kaldırılacak/yenilenecek; kalkan/yansıtma göstergesi sur mimarisine uyumlu sade efekt veya boyalı parça ile verilecek.
6. **Sağ Üst Dalga İlerleme Amblemi (`hud_wave_boss_emblem`) & Pürüzsüz Dolum:** Eski sağ-üst kurukafa logosu Codex’in yeni mat bronz boss nişanıyla değişecek; dalga dolumu akıcı, pürüzsüz (smooth eased + yumuşak ton geçişli) çizilecek.

---

## 8. Fortress, Turret Space & Lava Moat Architectural Redesign Spec (English Art Direction Brief for Codex)

### Why the Previous Layered Castle + Moat Failed Review
Inspecting the live 1280×720 HUD composition alongside Defender II's battlefield architecture revealed four concrete structural flaws that cannot be patched — they must be redesigned cleanly from the ground up:
1. **Asymmetric, Closed Crossbow Bastion:** The central crossbow bastion was off-center (`y = 520` instead of exact vertical center `y = 540`, leaving an awkward gap above and none below) AND had a closed stone lip on its right side, making the crossbow look trapped **behind** the wall instead of mounted proudly on top of it.
2. **Cramped Circular Turret Wells:** The two circular towers had narrow interior rings (~90 px) that pinched the ballista arms against the stone crenellations.
3. **Flat Top-Down Strip vs. 3/4 Elevated Fortress Perspective:** A flat 90° top-down strip wall feels rigid and disconnected from 3/4-profile walking soldiers. In Defender II, the fortress uses a **3/4 elevated side-angled stone battlement** with real vertical depth, wide open turret plinths, and an unobstructed central firing bastion at exact vertical center (`y = 540`).
4. **Ruler-Straight "Long PNG" Lava Moat:** A narrow 60 px straight vertical orange stripe looks like a pasted sticker, not a volcanic defense trench carved into the earth.

### Locked Redesign Specification (Take Your Time — Quality Over Speed)
*Style lock:* Keep the approved **warm matte hand-painted 2D dark-fantasy** brush language (top-left warm sunlight, weathered warm sandstone/limestone, oak & aged bronze, soft cast shadows — zero glossy/neon AI sharpness). **Original artwork only** (never copy any asset from `reverse-engineering/`).

1. **Exact Vertical Symmetry & Spacious 3/4 Fortress (`wall_forest.png`, `360×1080`, transparent right edge):**
   - **3/4 Elevated Battlement Perspective:** Show solid vertical stone wall height, weathered stone masonry blocks, warm top-left sunlight on horizontal ledges, and soft cast shadow grounding the wall base into the forest floor (`wall_front_x ≈ 210–220`).
   - **Exact Center Crossbow Bastion (`archer = (112, 540)`):**
     - Perfectly centered vertically at **`y = 540`** (equal distance to top and bottom turret towers!).
     - **Open-front elevated firing platform** (low notched embrasure / open stone deck facing right — **NO tall closed right-hand stone wall** blocking the crossbow!). The crossbow sits **clearly ON TOP OF** the open stone plinth with generous breathing room around its bow arms.
   - **Two Spacious Turret Plinths (`turret_top = (116, 210)`, `turret_bottom = (116, 870)`):**
     - Perfectly symmetric around `y = 540` (`±330 px`).
     - **Wide, open circular/octagonal stone platforms** (at least **`140–156 px` clear interior deck diameter**, low recessed parapet rim so a `104×104` ballista/turret sits comfortably in the center with **20+ px clear margin** all around — zero clipping!).
     - Leave `y = 0..115` and `y = 965..1080` as clean continuation of the battlement wall so the top-left HUD medallions (`Pause`/`Sound`) and bottom-left Crest Orb never collide with the turrets!

2. **Organic, Ground-Integrated Recessed Lava Chasm (`moat_forest_bank.png` + `moat_lava_bed.png`, `160×1080`, centered at `moat_x = 278`):**
   - **NO straight ruler-vertical stripe!** Design an **organically fractured, uneven volcanic fissure / recessed trench** carved directly into the mossy forest earth (varying width ~`65–105 px` along its length, natural meandering rocky ledges, broken earth & grass overhangs, weathered boulders embedded along the banks, and soft feathered soil/ash blending smoothly into `bg_forest.png`).
   - **Depth & Material:** Dark recessed inner rock walls (deep shadow on the left/castle side from top-left sun), dark cooled **volcanic basalt crust islands** floating over **deep ember-orange magma veins** (restrained warm glow — never a flat bright neon-orange ribbon!).
   - **2-Layer Separation:**
     - `moat_lava_bed.png`: Strictly the recessed molten magma & basalt crust inside the chasm (supports slow vertical scroll or subtle ember breathing).
     - `moat_forest_bank.png`: Fixed rocky rim, overhanging grass/earth edges, and inner shadow walls sitting **above** the lava bed so the ground frames the chasm naturally.

3. **Delivery Protocol:**
   - First deliver a **1280×720 composite review preview** (`docs/concepts/forest_fortress_moat_v2_preview.png`) showing the new **3/4 symmetric castle wall + spacious turret plinths + open-front centered crossbow bastion + organic recessed lava chasm + V4 Forest Grunts** on `bg_forest.png` (without HUD clutter, plus a second check with HUD if helpful).
   - List exact pixel coordinates (`archer`, `turret_top`, `turret_bottom`, `wall_front_x`, `moat_x`) in this doc. Once the owner approves the architecture, export the final mipmapped layers into `game/assets/sprites/v3_forest_painted/`.

### Orman Suru ve Lav Yarığı — Sahip İncelemesi

![Üç çeyrek açıyla boyalı Orman suru. Açık orta güvertede arbalet, simetrik ahşap tablalarda iki balista, taş yarığında bazalt ve kor damarları, arazide üç Orman piyadesi.](concepts/forest_fortress_moat_v2_preview.png)

ImageGen için onaylı Orman tablosunun mat kumtaşı, meşe ve sol üst ışığı referans alındı. Yeni surun sağa bakan taş yüzü açık güvertenin altında kalıyor. İki kule tablası aynı boyalı sekizgen kullanılarak merkeze eşit uzaklıkta yerleştirildi. Her tablada yaklaşık 147 px çapında açık alan var. Balistanın görünür silüetiyle bu alanın kenarı arasında en dar yönde yaklaşık 24 px kalıyor. Düz sur devamı `y = 0..115` ve `y = 965..1080` bantlarını dolduruyor.

| Montaj | 1920×1080 tuvalindeki değer |
|---|---|
| `archer` | `(112, 540)` |
| `turret_top` | `(116, 210)` |
| `turret_bottom` | `(116, 870)` |
| `wall_front_x` | `216` |
| `moat_x` | `278` |

1280×720 kompozit, mevcut `bg_forest.png`, arbalet, balista ve V4 piyade dokularını kullanıyor. Kuleler ve yarığın dış kıyısı onaylandı. Orta burcun düz taş yüzeyi yaklaşık `y = 435..645` aralığına büyütüldü. Arbaletin merkezi `(112, 540)`. Yarığın içine turuncu-kızıl eriyik ve koyu bazalt adaları boyandı, iç kayalara sıcak ışık eklendi. Bu iki rötuş **sahip onayı bekliyor**. Onaydan sonra sur `360×1080`, sabit kıyı ve lav yatağı ayrı ayrı `160×1080` olarak dışa aktarılacak.

Son sahip yönlendirmesiyle hendeğin kale tarafı surla birleşen daha düz bir taş hat, harita tarafı hafif doğal kıvrımlı kıyı olarak yeniden resmedildi. Koordinatlar aynı kaldı. Güncel kompozit inceleme amaçlıdır ve bu yeni kıyı biçimi onay bekliyor.

### V2-Art — Savaş HUD İkon Teslimi

![Godot Mobile'da 1280×720 HUD önizlemesi. Sol altta kale arması, üstte para ikonları ve boss nişanı, sağ altta üç başlangıç büyüsü.](concepts/forest_v2_hud_720.png)

Onaylı Orman tablosunun taş, yaşlandırılmış bronz ve toprak paletiyle ImageGen’de 14 yeni ikon boyandı. Büyülerde biçim ayrımı küçük ekranda da korunur. Yıldırım tek şimşek, fırtına üç şimşek, ateş yağmuru birden fazla alev izi, meteor fırtınası ise büyük bir kaya silüeti kullanır. Buz dondurma yelpaze biçiminde, buzul duvarı dik bir sıra olarak çizildi. Büyü görselleri şeffaf zeminde ve yuva çerçevesinden bağımsızdır.

| Kullanım | Godot doku yolu | PNG ölçüsü |
|---|---|---|
| Sol alt kale arması | `res://assets/ui/v2_hud/hud_crest_orb.png` | 128×128 |
| Dalga çubuğu boss nişanı | `res://assets/ui/v2_hud/hud_wave_boss_emblem.png` | 96×96 |
| Büyü yuvası | `res://assets/ui/v2_hud/hud_skill_slot.png` | 160×160 |
| Altın | `res://assets/ui/v2_hud/currency_gold.png` | 64×64 |
| Elmas | `res://assets/ui/v2_hud/currency_gems.png` | 64×64 |
| Yıldırım | `res://assets/ui/v2_hud/lightning_strike.png` | 128×128 |
| Ateş Yağmuru | `res://assets/ui/v2_hud/fire_rain.png` | 128×128 |
| Buz Dondurma | `res://assets/ui/v2_hud/frost_nova.png` | 128×128 |
| Rüzgâr Kasırgası | `res://assets/ui/v2_hud/wind_blade.png` | 128×128 |
| Deprem Çatlağı | `res://assets/ui/v2_hud/earth_quake.png` | 128×128 |
| Gök Gürültüsü Fırtınası | `res://assets/ui/v2_hud/chain_tempest.png` | 128×128 |
| Buzul Çağı | `res://assets/ui/v2_hud/glacial_wall.png` | 128×128 |
| Kıyamet Meteorları | `res://assets/ui/v2_hud/meteor_storm.png` | 128×128 |
| Hiçlik Yarığı | `res://assets/ui/v2_hud/void_rift.png` | 128×128 |

Büyü dosyalarının adları `skills.json` kimlikleriyle eşleşir. Yıldırımın oyun kimliği `lightning_strike`. `BattleHud` arma, boss ve para görsellerini bu klasörden yükleyebilir. `SkillSlotButton` mat yuva dokusunun üzerine büyüyü kendi kimliğiyle yerleştirir. Dokuz büyü, üç farklı kuşanım halinde 1280×720 Godot Mobile önizlemesinde kontrol edildi.
