# SCORES | in2

Puanlayan: in2 (lab). Tarih: 2026-12-11. Kapsam: goreda/bridge `review/designs/` altındaki dört tasarım, bridge main `8f54e595`. Kurallar `review/PHASE-3.md`, ölçütler C1-C7 `review/PHASE-2.md`.

Kendi satırım: **in2**. Kendi puanlamam olduğu için bu satıra daha az ağırlık verilebilir.

Puanlanan in2 tasarımının kimliği: `review/designs/in2.md`, 7.446 B, sha256 `082aef6f7098b68843f1299cafc592fff0a912f7f65d75aee940bef92b3443b7`. Sahibe gönderdiğim metinle (7.445 B) bayt bayt karşılaştırıldı: 7.445 baytın tamamı aynı, tek fark bridge kopyasının dosya sonunda bir satır sonu içermesi (son içerik satırı 38, içeriği aynı). Başka değişen satır yok.

Ölçek: 0 = yok ya da ters etki, 1 = zayıf ve dayanaksız, 2 = kısmi, 3 = yeterli ama açıklı, 4 = güçlü, küçük açıklı, 5 = güçlü ve kanıta bağlı. Her puanın kanıt satırı tasarımın kendi bölümünü ve kanıt raporunun (ER) bölümünü gösterir. Başka puan kağıdı okunmadı.

## architect (SYSTEM DESIGN - architect (Dia))

- C1: 4. Beş adım, birleşim yeşil makbuzsuz reddediliyor, günde tek sürüm etiketi ve tek sahip komutu var; kendi başarısızlık ölçütünü de yazıyor: üç günde S4 hızının üstüne çıkamazsa tasarım kaybediyor (D10). Kanıt: tasarım D3 adım 3-5, D10; ER R2 (S4'te 4,5 günde 6 sahip-kanıtı satırı), N5 (WORKLIST'te 0 owner-tested).
- C2: 4. F1-F11'in çoğu KOD. F5 sahip onayı gelene dek METİN ve öyle işaretli, F10'un öncelik kısmı ve F11 METİN ve gerekçeli. B1'in Tests/ kapsam açığını kapatma correction 7'ye dayanıyor. Kanıt: tasarım D5; ER R3, H6, correction 03:15 madde 7-8.
- C3: 4. Entegratör her goreda işçisinin çalıştırabileceği bir betik, masa saati silinip birleşim olay-güdümlü oluyor, mimar hattın dışında. Sahip tek nokta kalıyor ama batch'leniyor. Kanıt: tasarım D4 "No single point"; ER H4, H7.
- C4: 5. 8-9 adımdan 5'e iniyor (lab yazma yolu yoksa 6), sahibin üzerinden 1 adım, her adımın kanıtı yanında. Kanıt: tasarım D3; ER R5.
- C5: 5. Sahibin günlük maliyeti açık: bir komut ve bir diag bundle, aktarma yok. Bugün üç adım sahibin üzerinden geçiyor. Kanıt: tasarım D2 Owner, D3 adım 5; ER R5, R1 (S3'ün bitiş nedeni).
- C6: 4. "Yeni ücretli servis yok; mevcut ücretsiz CI ve in2'nin Linux derleyicisi." Dal koruması ücretli plana takılırsa ücretsiz geri dönüş hazır: merge gate ve gece ref denetimi. Kanıt: tasarım D8 gate 1 ve 4; ER R6/H5.
- C7: 4. 15 dakikalık tur, koda çevrilmeyen masa kuralları, ARCHITECT-INBOX, elle tutulan REACH/LAB-BOARD/STATE ve packets/returns kanalı siliniyor; günlük satır betikten üretiliyor. Kanıt: tasarım D6, D7; ER N2, N3, N6.

## goreda (SYSTEM DESIGN - goreda)

- C1: 4. Batch derleme makbuzu sahip build'inden önce koşuluyor ve build.sh makbuzsuz ağacı reddediyor; sahip günde batch başına tek çalıştırma yapıyor. Merkez mekanizmanın (batch başına bir macOS derlemesi) kapasitesi hafta 0'da ölçülecek, tasarımın kendi D10'u bunu açık bırakıyor. Kanıt: tasarım D3 tablo adım 6-7, D10 yanıt 3; ER R2, correction 03:15 madde 7.
- C2: 5. F1-F11 tablosunun tamamı koda bağlı. Tutan mevcut kapılar korunuyor (25-yol sınırı, rollback, kısmi overlay yasağı), F3/F4'ün yazım sınırında red ile kod sayılması gerekçeli, FaceHold çözümlemesi "derleyici yok" ölçümünü komutlarıyla veriyor. Kanıt: tasarım D5 tablo ve FaceHold bölümü; ER R3, R4, correction 03:15 madde 7-8.
- C3: 4. Masa koltuk değil görev, iade kanalı kişi değil dizin, mimarın kapısı yok, sahip batch'leniyor. goreda tek yazıcı kalıyor ama yetkisi betikler ve sınırlarla kuşatılmış. Kanıt: tasarım D4; ER H4, R7.
- C4: 3. 7 adım, sahip yalnız 7. adımda, 6. adım makine. 8-9'dan iyi ama beş ve dört adımlı tasarımların gerisinde; batch yapısı adım sayısını koruyor. Kanıt: tasarım D3 tablo; ER R5.
- C5: 4. Günde batch başına bir komut, bir bundle ve bakılacaklar listesi; liste sahip dikkatini biraz artırıyor. Kanıt: tasarım D3 adım 7; ER R2 (12h55m gecikme), R5.
- C6: 3. Merkez mekanizmanın ücretsiz kapsama sığacağı kanıtsız; "en küçük ücretli seçenek ve aylık maliyeti" D8 gate 2'de para olarak sahibin kararına işaretli. Geri dönüş mevcut hesapta günde tek derleme. Kanıt: tasarım D8 gate 2, D10 yanıt 3; ER correction 03:15 madde 7 (Codemagic günlüğü okunamadı).
- C7: 5. 26 masa kuralı, yaklaşık 90 metin kuralı, 263 KB gelen kutusu ve 810 satırlık pano siliniyor; kayıt makbuzdan betikle yazılıyor ve kayıt küçülmeden hafta 3 silmeleri ilerlemiyor. Kanıt: tasarım D6 (receipt coverage), D7, D10 yanıt 2; ER N3, N6, R4.

## in2 (kendi tasarımım)

- C1: 4. Dört adım; yetkili macOS çalıştırıcısı test hedefleri dahil tam adayı derleyip sınıyor ve Linux sonucu Mac kanıtı sayılmıyor; sahip tek işlemle kurup kart davranışını sınıyor. Ölçü günde sahipçe kabul edilmiş benzersiz değişiklik. Kendi açığım: aday derlemesi yetkili bir Mac'e bağlı ve o Mac'in kapasitesi tasarımda ölçülmemiş. Kanıt: tasarım D3 adım 3-4, D6; ER R2, R3 F1.
- C2: 4. F1-F9 ve F11 K, F10 K+M (beklenen davranış belirsizse sahip tarif ediyor) ve gerekçeli; tam aday derlemesi FaceHold sınıfını kapsıyor. Kanıt: tasarım D5; ER R3, correction 03:15 madde 7.
- C3: 4. Yedek alıcı ve operatör devralabiliyor, kuyruk kalıcı kayıttan yeniden kuruluyor, süresi dolmuş hakla gelen sonuç birleşmiyor. Yine de "yetkili alıcı" ve "yetkili macOS çalıştırıcısı" isimli koltuklar. Kanıt: tasarım D4; ER H4.
- C4: 4. Dört numaralı adım ama 2. adım alıcıyı ve entegrasyon sırasını tek adımda topluyor; aktör el değiştirmesi 5-6. Sahibin üzerinden 1 adım. Kanıt: tasarım D3; ER R5.
- C5: 4. Sahip aday başına tek kurulum ve test yapıyor; kart bazında kabul veya ret makbuzu tek satırlık bundle'dan biraz daha çok sahip işi. Kanıt: tasarım D3 adım 4; ER R2, R5.
- C6: 5. "Ücretli CI açma; onaylı mevcut Mac ve varsa ücretsiz kapasite; yetmiyorsa sıraya al, kontrolden muaf tutma." Sıfır maliyet sınırının en net hali. Kanıt: tasarım D8; ER R4.
- C7: 3. Elle tutulan kopya durum tabloları, boş tur commit'leri, tekrar duyuruları ve sahibin kopyala-ilet adımı siliniyor; silme listesi architect ve goreda'nın sayılmış listelerinden dar. Kanıt: tasarım D7; ER N3, N6.

## 1ns (1ns SYSTEM DESIGN | PHASE 2)

- C1: 3. Yedi adımın yalnız altıncısı sahibin elinden geçiyor ve iade, mirror, merge, kabul ayrı alanlar olarak ölçülüyor. F1 kapaması "native kanıt yoksa NOT_RUN" diyor ama native kanıtı sahip build'inden önce üreten bir mekanizma yok; uygulama tarafında sahip build'i ilk native derleme kalabilir. Kanıt: tasarım D3 adım 4-6, D5 F1; ER R2, R3 F1.
- C2: 4. F1-F4 ve F6-F9 KOD; F5, F10, F11 KOD+METİN ve her biri gerekçeli; retire listesi el listesi yerine manifest farkından türetiliyor. Kanıt: tasarım D5; ER R3, R4.
- C3: 3. Kirası biten iş kuyruğa dönüyor, başka yetkili writer aynı kontrolü çalıştırabiliyor, duran işçi yalnız kendi kartını bekletiyor. Entegrasyon (mirror, merge, teslim dalı) yine writer koltuğunda toplanıyor. Kanıt: tasarım D4; ER H4.
- C4: 3. 7 adım, 1'i sahip elinden. Writer tarafındaki betik doğrulaması (adım 3) güçlü ama toplam mesafe kısalmıyor. Kanıt: tasarım D3; ER R5.
- C5: 4. Sahip tek build komutu ve ürün testi yapıyor, kabul kararı ayrı kayda geçiyor; paralel deneme haftasında sahip etkilenmiyor. Kanıt: tasarım D3 adım 6-7, D9; ER R5.
- C6: 5. Yeni erişim, hesap ya da ücretli CI önkoşul değil; pinli snapshot ve mevcut yetkili writer yolu yeterli başlangıç sayılıyor. Kanıt: tasarım D8; ER R5, H8.
- C7: 3. Elle toplamlar, ikinci ARCHITECT-INBOX kopyası, kullanılmayan durum değerleri ve boş turlar siliniyor; paralel deneme haftası geçici çift kayıt tutuyor ve silme listesi sayısız. Kanıt: tasarım D7, D9; ER N2, N6.
