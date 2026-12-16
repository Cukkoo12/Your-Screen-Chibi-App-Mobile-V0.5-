# SPEC.md – Final Projesi Spesifikasyonu

**BLP211 Mobil Programlama · Final Projesi**

| Alan | Bilgi |
| --- | --- |
| Ad Soyad | Muhammed Emin Özkanlı |
| Öğrenci No | 25380101039 |
| Uygulamanın adı | Your Screen Chibi |
| Sürüm | 1.0 |
| Tarih | 04.12.2026 |

---

## 1. Uygulamanın özeti

Your Screen Chibi, telefon ekranının üzerinde dolaşabilen, özel davranışlara ve animasyonlara sahip etkileşimli bir chibi karakteri ekleyen mobil uygulamadır. Anime ve chibi severler ile telefon ekranını kişiselleştirmek isteyen kullanıcılar tarafından kullanılır. Kullanıcıların günlük telefon kullanımı sırasında seçtikleri arka plan müzikleri, dokunma tepkileri ve eğlenceli karakter animasyonlarıyla sıradan ekran deneyimini daha canlı ve keyifli hâle getirmesini sağlar.

---

## 2. Kapsam

### 2.1 Zorunlu özellikler

1. Uygulamanın sunduğu arka plan müziği kullanıcının seçtiği bir müzikle değiştirilebilir, ses düzeyi ayarlanabilir ve isteğe bağlı olarak birden fazla müzik eklenebilir.
2. Ana ekrandan veya telefondan bir uygulama kaldırıldığında karakterin uygulamayı havada yakalayıp üzerindeki tozu silerek çöp kutusuna attığı özel animasyon çalışır.
3. Karakter, farklı göz ve ağız ifadelerini birleştirebilen ve 4 yönlü (ön, sağ, arka, sol) görünüme sahip 60/120 FPS akıcı 2D animasyonlarla hareket eder.
4. Telefonun kullanım durumuna göre (video izlerken veya oyun oynarken) karakter duruma uygun özel tepki animasyonları gösterir.
5. Karakter kullanıcı tarafından tutulabilir ve tutulduğu vücut parçasına (el, bacak, kafa veya gövde) bağlı olarak animasyonu değişir.

### 2.2 Vakit kalırsa

- PC (masaüstü) sürümü
- İlerideki sürümlerde farklı karakter modelleri
- Karakter için ses efektleri veya seslendirme

### 2.3 Kapsam dışı

- Kullanıcı girişi, üyelik sistemi veya bulut hesap senkronizasyonu yoktur.
- Çevrimiçi karakter mağazası veya uygulama içi satın alma yoktur.
- Çok oyunculu veya başka kullanıcıların ekranlarıyla ortak etkileşim özelliği yoktur.
- iOS sürümü kapsam dışıdır; uygulama yalnızca Android cihazlar için geliştirilir.

---

## 3. Ekranlar ve akış

| Ekran | Üzerinde ne var? | Buradan nereye gidilir? |
| --- | --- | --- |
| Ana Ekran | Chibi'yi ekrana getirme/kapatma düğmesi, sürüm bilgisi (1.0) ve ileride gelecek farklı karakter modelleri bölümü | Ayarlar ekranına (aktif karakter ve mevcut boyut bilgisi gönderilir), karakter/animasyon önizleme ekranına |
| Ayarlar | Chibi'nin davranış/hareketlilik değişiklik düğmeleri, karakter boyutu seçimi ve müzik ayarlarına geçiş düğmesi | Müzik ekranına (mevcut müzik listesi ve ses düzeyi gönderilir), geri okla Ana Ekran'a |
| Müzik | Arka plan müziğini değiştirme, ses düzeyini arttırıp azaltma ve birden fazla müzik ekleme/kaldırma ayarları | Değişiklikler uygulanıp geri okla Ayarlar ve Ana Ekran'a dönülür |

**Akış:** Ana Ekran → Ayarlar → Müzik → (geri) Ayarlar → (geri) Ana Ekran

---

## 4. Kullanıcı senaryoları

1. Kullanıcı bir video açar; sonuçta chibi karakteri ekranda kullanıcı ile birlikte izleme animasyonuna geçer.
2. Kullanıcı bir oyun oynar; sonuçta chibi karakteri kullanıcıya moral veren destekleyici animasyonlar gösterir.
3. Kullanıcı ana ekrandan veya telefondan bir uygulama kaldırır; sonuçta chibi düşen uygulamayı havada yakalar, üzerindeki tozu siler ve çöp kutusuna atar.
4. Kullanıcı telefonu sallar; sonuçta chibinin başı döner ve baş dönmesi ifadesi görünür.
5. Kullanıcı chibiye art arda çok fazla dokunur veya tutup sallar; sonuçta chibi sinirlenir ve kızgın yüz ifadesine geçer.
6. Kullanıcı karakteri elinden, bacağından, kafasından veya gövdesinden tutup bırakır; sonuçta tutulan bölgeye göre farklı animasyon oynar ve bırakıldığında havada düşerken yüz ifadesi korunur.
7. Kullanıcı Müzik ekranından arka plan müziğini değiştirip ses düzeyini ayarlar; sonuçta seçilen müzik yeni ses düzeyinde çalmaya başlar ve ayarlar saklanır.

---

## 5. Veri

| Bilgi | Alanları |
| --- | --- |
| Karakter Ayarları | seçili karakter adı, sürüm numarası, karakter boyutu, hareketlilik düzeyi, ekran üstü açık/kapalı durumu |
| Karakter Anlık Durumu | aktif görünüm yönü (ön, sağ, arka, sol), aktif animasyon durumu, göz ve kaş ifadesi, ağız ifadesi, tutulan vücut parçası |
| Müzik Ayarları | seçili arka plan müziği, eklenen müzik listesi, çoklu müzik oynatma tercihi, ses düzeyi, müzik modu |

**Veri nerede durur?** Cihazda kalıcı; çünkü kullanıcının seçtiği karakter boyutu, davranış tercihleri ve eklediği arka plan müzikleri uygulama kapatılıp açıldığında silinmemelidir. (Karakterin anlık konumu, yönü ve yüz ifadesi gibi canlı durum bilgileri ise yalnızca bellekte tutulur.)

---

## 6. Kısıtlar ve kurallar

- Flutter ile yazılacak; Android emülatör ve gerçek Android telefonda çalışacak.
- Kullanılacak ek paketler: `material_ui` (arayüz bileşenleri için), `cupertino_icons` (temel ikonlar için), `rive` (akıcı 60–120 FPS 2D karakter animasyonlarını oynatmak için), `shared_preferences` (ayarları cihazda kalıcı saklamak için), `audioplayers` (arka plan müziğini çalmak ve ses düzeyini kontrol etmek için), `file_picker` (kullanıcının cihazdan kendi müziğini seçebilmesi için).
- Bu belgede yazmayan özellik eklenmeyecek.
- Değişken ve sınıf adlarının dili: İngilizce.
- Karakter bir animasyon durumuna girip animasyon bittiğinde karakter görünümünde, eklemlerinde ve karakterin doğal animasyonlarında bozulma olmayacak; normal hareketlerine sorunsuz devam edecek.
- Karakter davranışları 4 yönlü (ön, sağ, arka, sol) olarak geçerli olacak; farklı bir yüz ifadesiyle dururken yan döndüğünde ve tutulup bırakıldıktan sonra havada düşerken yüz ifadesi aynı kalacak.
- Karakterin ekrana getirdiği platformlar ve nesneler (çöp kutusu vb.) görsel olarak gerçekçi ve tutarlı olacak, karakter havada oturur gibi hata oluşmayacak ve animasyon bitince getirilen nesneler ekrandan geri götürülecek.

---

## 7. Kabul ölçütleri

| No | Özellik | Adım | Beklenen sonuç |
| --- | --- | --- | --- |
| K1 | Müzik değiştirme ve ses ayarı | Ana Ekran'dan Ayarlar'a, oradan Müzik ekranına dokun; yeni bir arka plan müziği seç, ses düzeyini düşür ve uygulamayı kapatıp yeniden aç | Seçilen müzik belirlenen ses düzeyinde çalar ve uygulama yeniden açıldığında müzik tercihi korunur |
| K2 | Uygulama kaldırma animasyonu | Chibi ekranda açıkken telefonun ana ekranından bir uygulama simgesini kaldır (veya uygulamayı sil) | Chibi düşen uygulamayı havada yakalar, üzerindeki tozu siler, çöp kutusuna atar; nesne ekrandan kaybolur ve karakter bozulmadan normal dolaşmaya döner |
| K3 | 4 yönlü görünüm ve ifade koruma | Ana Ekran'dan chibiyi ekrana getir; karakter farklı bir yüz ifadesiyle dururken sağa (90°) veya sola (270°) dönmesini izle | Karakter 4 yönde akıcı şekilde görünür; yan döndüğünde aktif yüz ve ağız ifadesi değişmeden kalır |
| K4 | Parçaya göre tutma ve havada ifade | Chibiyi önce bacağından tutup kaldır ve bırak; ardından elinden tutup kaldır ve bırak | Bacağından tutulduğunda ters dönme, elinden tutulduğunda tutulan elin sabit kaldığı farklı animasyon oynar; bırakıldığında havada düşerken yüz ifadesi yere değene kadar aynı kalır |
| K5 | Video ve oyun tepkisi | Chibi ekranda açıkken cihazda bir video uygulaması aç; ardından bir oyun aç | Video sırasında izleme animasyonu, oyun sırasında kullanıcıya moral veren destek animasyonu görünür |
| K6 | Sallama ve aşırı dokunma tepkisi | Chibi ekrandayken telefonu salla; ardından chibiye art arda hızlıca dokun veya tutup salla | Telefon sallandığında baş dönmesi ifadesi ve animasyonu, art arda dokunma/sallamada kızgın yüz ifadesi görünür; tepki bitince karakter normal hâline bozulmadan döner |

---

## 8. Açık sorular ve varsayımlar

- Kullanıcının Android ayarlarından uygulama için "diğer uygulamaların üzerinde gösterim" iznini verdiği varsayıldı.
- Video izleme ve oyun oynama durumlarının cihazdaki aktif uygulama/medya bilgisine göre algılanacağı, algılanamayan uygulamalarda kullanıcının bu durumu Ayarlar ekranından elle seçebileceği varsayıldı.
- İlk sürümde tek bir ana karakter (v1.0) bulunacağı, farklı karakter modellerinin sonraki sürümlerde ekleneceği varsayıldı.
- Arka plan müziği seçiminde cihaz hafızasından ses dosyası seçme ile uygulama içi hazır parçalardan seçim yapma seçeneklerinden hangisinin varsayılan olacağına geliştirme aşamasında kesin karar verilecek; şimdilik varsayılan müzikle başlayıp kullanıcı seçimiyle değiştirilebilmesi planlandı.

---

## 9. Değişiklik günlüğü

| Sürüm | Tarih | Ne değişti? | Neden? |
| --- | --- | --- | --- |
| 1.0 | 04.12.2026 | İlk sürüm | - |
