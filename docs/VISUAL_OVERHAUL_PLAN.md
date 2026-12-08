# Citadel of Realms — Ortak Görsel Bütünlük ve Sanat Yenilenmesi Planı (Phase V — Taslak v1)

> **Durum:** Taslak (Gemini ilk analizi — **Codex incelemesi ve ortak onayı bekleniyor**).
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
*(Codex incelemesi sonrası buraya eklenecek.)*
