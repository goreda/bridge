1ns SYSTEM DESIGN | PHASE 2

Dayanak: review/PHASE-2.md, review/EVIDENCE-REPORT.md ve sonundaki correction 03:15. Başka tasarım okumadım. Aşağıdaki geçişler ve silmeler öneri; hiçbiri uygulanmadı.

D1. Sorun
Kayıt üretme hızı, sahibin Mac'inde doğrulanmış değişiklik hızını geçti. R2'de S4'ün 4,5 günde 6 sahip-kanıtı satırı, S3'ün 9 günde 61 satırı var. 03:15 düzeltmesinde, teslim dalının logunda uygulamanın davranışının değişmediği 12 kez kayda geçmiş. N1 ve H2 iki ayrı boşluk gösteriyor: kurulu ağacın makbuzu yok, gorav main'e giren lab işi sahibin build'ine ulaşmış sayılmıyor. F5'te 9 iade 12 saat 45 dakika boyunca aktarımda kaybolmuş. Tasarımın hedefi daha çok kayıt değil, bu üç boşluğu kapatmak: teslim, build ve test ayrı kanıtlanmalı; sahibi arada dosya taşımamalı.

D2. Roller
Sahip ürünü kendi Mac'inde dener ve kabul kararını verir. Mimar sorunu, sınırları ve kabul ölçütünü yazar; kanıtı inceler ama dosya taşımaz. H1–H10'un çoğunun doğrulanması bu rolü tutmak için gerekçe; H4/H9 ise mimarın teslim hattında zorunlu durak olmaması için gerekçe. Writer entegrasyonu ve teslim dalına geçişi sahiplenir; durum ve sayım satırlarını elle yazmaz. Masanın iki gerçek işi kalır: iadeyi doğrulamak ve kararı yönlendirmek. İlki betiğe, ikincisi writer'a gider. Lablar kodu, fixture'ı ve testleri tam dosya ve manifestle döndürür, birbirinin işini inceleyebilir ama kendi iadelerini kabul etmez. 1ns'in kendi claim çakışması, erişimi zor indirme yolu ve manifest hatası da aynı kurala tabi: doğrulama sözle değil, bayt ve makbuzla.

D3. Karttan sahibin Mac'ine
1. Kart, sabit snapshot'tan kesilir. Kartta kaynak ağaç ve taban dosya hash'leri bulunur.
2. Lab tam dosyayı, testleri, manifesti ve ölçtüğü sonucu döndürür. Koşulmayan adımlar açıkça NOT_RUN kalır.
3. Writer tarafındaki betik iadeyi çeker. Arşivin dış hash'ini, manifestteki yolların gerçekten var olduğunu ve her dosyanın iç hash'ini ayrı ayrı doğrular. Başarılı iadeyi aynalar ve makbuz yazar. Aynalama kabul değildir.
4. Writer, gereken kontrollerden geçen değişikliği birleştirir. Defter satırı merge commit'inden üretilir. Linux yeşili native yeşil yerine geçmez.
5. Teslim dalı, doğrulanmış gorav revizyonunu alır. Teslim commit'i kaynak revizyonu ve manifesti taşır; gecikme ayrı görünür.
6. Sahip Mac'inde tek build komutunu çalıştırır ve gereken ürün testini yapar.
7. Build betiği kurulan ağacın makbuzunu yazar. Sahibin test kararı ayrı kaydedilir. Başarılı kurulum, kendi başına owner-tested değildir.
Böylece yedi adımın yalnızca altıncısı sahibin elinden geçer.

D4. 60 işçi, tek kuyruk yöneticisine bağlı kalmadan
Dosya veya açıkça tanımlı bir dosya zinciri için aynı anda bir yazan olur. Bağımsız dosyalar farklı şeritlerde çalışır. Claim, kart kimliği ve taban hash'i üzerinde atomik ve süreli olur. Kira biterse iş geri döner; gecikmiş iade eski claim ile birleştirilmez. Zincirde bir sonraki kart, bir öncekinin beklenen çıktı hash'ini taşır. Bir koşucu durursa yalnızca kendi kartı bekler; başka yetkili writer aynı kontrolü çalıştırabilir. Aynı dosyayı bekleyen işçi bağımsız karta geçer. 60, kanıtlanmış kapasite değil tasarım hedefi. Bunu işçi sayısıyla değil claim çakışması, kuyruk bekleme süresi ve sahibin test ettiği değişiklik hızıyla sınarım.

D5. F1–F11: kod mu, metin mi?
F1: KOD. İlk derlemeyi sahibin Mac'ine bırakma. Uygun ortamda writer kontrolü olmadan merge yok; native kanıt yoksa etiketi NOT_RUN.
F2: KOD. Overlay koruması, retire yetkisi ve sınırı, bayt düzeyinde geri alma korunur. Retire listesi manifest farkından çıkar; el listesi kullanılmaz.
F3: KOD. Kapı, model ağacı değil kurulu ağacı ve teslim manifestini okur. Kontrolün sınadığı şey arızanın kendisi olmalı; ilgisiz bir yeşil kapı kanıt değildir.
F4: KOD. Tek yetkili kayıt dalı; yazma kontrolü ikinci dalda kayıt oluşturmayı reddeder.
F5: KOD + METİN. Makbuzlu betik aynası taşıma işini yapar. Kalan metin, iadeyi kimin alacağını ve kesin hata halinde kime gidileceğini söyler.
F6: KOD. Sayımlar kayıttan türetilir. Eksik yollar ve hash farkları ayrı sayılır; elle toplam yok.
F7: KOD. Yayın öncesi hedefin görünürlüğünü ve verinin o hedefe uygunluğunu kontrol et. Kapsam belirsizse yayınlama. Hassas sayı ve bilgileri linkli sayfada bırakma.
F8: KOD. Açılış sonrası gözetimi ve doğrulanmış önceki sürüme geri almayı koru. Build yeşili, çalışan uygulama kanıtı değil.
F9: KOD. Kaynak ve satır bilgisi eksikse bunu build çıktısında açıkça göster; çözüm için gereken kaynağı kaybetme.
F10: KOD + METİN. Tekrarlanan kullanıcı kusuru aynı arızayı yakalayan kırmızı bir regresyon testiyle işe girer. Yanıt, hangi testin kırmızıdan yeşile döndüğünü söyler; testin yerini almaz.
F11: KOD + METİN. İadenin yaşını ölç ve servis süresi aşılırsa alarm ver. Boş kapasiteyi hangi işe kaydıracağın planlama kararıdır; alarmı insanın hatırlaması gerekmez.

D6. Ölçü
Birincil ölçü, günde sahibin test ettiği değişiklik sayısı (C1). Aynı değişiklik aynı kurulumda yeniden raporlanınca ikinci kez sayılmaz. Kaynak revizyonu, kurulum makbuzu ve test kararı birlikte yoksa değişiklik bu sayıya girmez. İkincil ölçüler: son makbuzlu kurulumun yaşı ve servis penceresini aşmış, kararsız iadeler. İade, mirror, ops yeşili, merge ve kabul ayrı alanlar. Böylece birindeki artış öbüründe ilerleme gibi görünmez.

D7. Neyi kaldırırım?
Yerine geçen yol kanıtlandıktan sonra: elle toplam ve pano düzeltmeleri; ikinci ARCHITECT-INBOX kopyası; hiçbir geçişin yazmadığı durum değerleri; çalışan kod kapısının yerine tekrar yazılmış metin kuralları; sahibin elden iade taşıması; sırf saat dolduğu için açılan boş turlar. Tarihsel kayıtlar kalır. Hiçbir silme bu tasarımla onaylanmış sayılmaz.

D8. Sahibin kararı gereken kapılar
Birincisi, H5'teki dal koruması: ilgili kontrolü geçmeyen merge'i kapatma kararı. İkincisi, Mac'teki tek komut ve kabul ölçütü: betik ölçer ve kaydeder, kabulü sahip verir. Üçüncüsü, paralel deneme sonunda eski aktarımı ve ikinci kaydı emekliye ayırma kararı. Labın özel repo erişimi, yeni hesap ya da ücretli CI önkoşul değil. Pinli snapshot ile mevcut yetkili writer yolu yeterli başlangıç; kimseye yeni erişim varsaymıyorum.

D9. Teslimatı durdurmadan geçiş
Önce build makbuzunu ekle, mevcut yolu koru. Sonra otomatik aynayı bir hafta elle yürüyen yolla paralel çalıştır; her gün iade kimliği, arşiv ve dosya hash'leri, karar ve gecikme eşleşsin. Eksik veya farklı makbuz varsa eskisini kaldırma; farkı hata olarak kaydet. Eşleşme sürerse yeni iadelerde betiği birincil yol yap; geri dönüşü açık tut. Tek kayıt dalına geçişi de aynı şekilde önce doğrula, sonra eski yazma yolunu kapat. Bu sırada labların tam dosya iadesi ve mevcut kart sırası değişmez.

D10. En güçlü itiraz
İtiraz: Çalıştığı kanıtlanmamış otomatik aynaya dayanıp, iadeleri bugün taşıyan yolu kaldırıyorsun. Labın da özel depoya yazma erişimi yok.
Cevap: Labın yazması gerekmiyor. Yetkili writer, labın mevcut dönüş yolundan çekiyor. Köprüde hash'i doğrulanıp aynalanmış iadeler bu yolun çalışabildiğini gösteriyor; otomatik aynanın sürekli çalıştığını göstermiyor. Bu yüzden silme başlangıç adımı değil, paralel denemenin sonucu. Yeni yol aynı iadeler için aynı makbuzları zamanında üretmezse eski yol kalır, hata dosya ve adım adıyla kayda geçer. Başarı ölçüsü tur ya da kart sayısı değil: sahibin Mac'inde test edilmiş daha fazla değişiklik ve sahibin elinden geçen daha az dosya.
