SYSTEM DESIGN | in2

D1. Hedef: daha çok kart kapatmak değil, sahibin Mac'inde davranışı doğrulanıp kabul edilen ürün değişikliklerini artırmak. Üç dayanak: (1) R2 ve 03:15 düzeltmesinde S3/S3b'de 61, S4'te 6 satır sahip kanıtı taşıyor. Bunlar ayrı başarılı derleme sayıları değil. (2) R5'te lab işi Mac'e 8–9 adımda varıyor, üç adım sahibin üzerinden geçiyor. R3'te dokuz dönüşün masaya ulaşmadığı kayıtlı. (3) R3/H3'te kısmi güncelleme 1.803 kurulu dosyayı sildi. Başka bir kontrol klonda geçip kurulu ağaçta kaldı. Önerim: üretimi paralelleştir, teslimi alındıyla kapat, kanıtı birleşecek adaydan ve gerçek kurulumdan al.

D2. goreda entegrasyon ve yayını yürütür. S3b'deki devralma ve log teşhisi güçlü tarafı. R7'deki hatalı ref okumaları ve yıkıcı push nedeniyle tek ve denetimsiz yazıcı olmaz. in2 taşınabilir modül, test girdisi ve regresyon testi üretir. Kendi açığımız şu: dönüşü hazırlamak, masanın aldığını kanıtlamaz. in2 de F5 döngüsündeydi, ama rapor dokuz kaybı lablara tek tek bağlamıyor. 1ns aynı yetkilerle ayrı alanlarda üretir ve bağımsız karşı test yazar. G1179 yanıtının 10 saat 50 dakika gecikmesi, ortak masa yanıtını her işin önkoşulu yapmamak için gerekçe. Mimar tasarımı ve istisnaları inceler, olağan birleşimleri tek tek onaylamaz. S3'teki ürün hızını korurum, 12 saatlik duruşu değil. Sahip hedefi, riski ve erişimi belirler, Mac'te davranışı sınar. Paket taşımaz.

D3. Lab işinden sahip testine dört adım:
1. Alan sorumlusu kartı taban SHA'sı, dosya kapsamı ve davranış testiyle açar. Lab değişikliği ve test sonucunu kart kimliğine bağlar.
2. Yetkili alıcı paketin bütünlüğünü kontrol eder, saklar ve kalıcı alındı verir. Entegrasyon sırası güncel tabana göre birleşecek adayı oluşturur. Alındı, birleşim veya kabul sayılmaz.
3. Yetkili macOS çalıştırıcısı tam o adayı test hedefleri dahil derler ve sınar. Linux sonucu Mac kanıtı değildir. Bağımlılıklar aynı teslimatta sabitlenir. Yalnız sınanan ağaç yayıma geçer.
4. Sahip tek işlemle kurar ve kart davranışını sınar. Makbuzda aday SHA'sı, kurulu sürüm ve ağaç özeti, açılış sonucu ve kart bazında kabul veya ret bulunur. Kurulum ya da açılış hatasında önceki sürüme dönülür. Otomatik açılış kontrolü sahip kabulü değildir.

D4. 60 eşzamanlı işçi bir tasarım hedefi, ölçülmüş kapasite değil (R5). Başlangıç önerim goreda, in2 ve 1ns için 20'şer. Kuyruğu dosya ve modül sahipliğine göre böl. Her yazma alanında aynı anda tek süreli görev hakkı olsun. Okuma ve test paralel yürüsün. İşçi durursa hak sona erer ve başkası devralır. Süresi dolmuş hakla gelen sonuç birleşmez. Aynı kart ve paket özetiyle tekrarlanan teslim tek kayda düşer. Birden çok alanı değiştiren iş, gerekli alanlar ayrılmadan başlamaz. Taban ilerlerse yeni aday ve yeni kanıt gerekir. Alındılar ve kuyruk kalıcı kayıttan yeniden kurulabilir. Yetkili yedek alıcı ve operatör devralabilir. Mac kuyruğu dolarsa küçük partiler ve öncelik kullanılır. Mac veya sahip yoksa kabul bekler, hazırlık ve bağımsız alanlar ilerler. Kapı atlanmaz.

D5. R3 arızalarına karşılıklar. K = kod, M = metin veya insan kararı.
F1 (K): Tam adayda Swift ve tüm test hedefleri derlenmeden birleşim veya yayın yok. FaceHold gibi test dosyaları kapsam dışı kalmaz.
F2 (K): Kısmi paket hiçbir dosyayı emekliye ayırmaz. Silme yalnız açık izin listesindeki yönetilen dosyalara uygulanır. Önce plan ve bütünlük kontrolü, sonra tek adımda geçiş ve geri dönüş.
F3 (K): Adayı SHA ile, ürünü kurulu ağaçtan doğrula. Manifesti yönetilen dosyalarla karşılaştır, yerel dosyaları ayrı tut.
F4 (K): Tek kanonik durum kaydı. Diğer dallarda yazılabilir kopya yok. Görünümler kayıttan üretilir.
F5 (K): Dönüş, doğrulanmış alındı gelene dek çıkışta kalır. Süre aşılırsa onaylı yedek alıcıya aynı kimlikle gider. Alındı ancak paket doğrulanıp saklanınca çıkar.
F6 (K): Zaman ve sayaçları olaylardan üret. Tekrarları sayma, eksik veriyi sıfır gösterme.
F7 (K): Durumu kanıttan, bildirimi değişiklikten üret. Kayıt varsayılan olarak özel. Dışarı yalnız izinli alanlar çıkar. Hedefin görünürlüğü doğrulanmazsa yayın yok.
F8 (K): Gerçek kurulumdan sonra açılış kontrolü yap. Hatada otomatik geri dön ve sonucu makbuza yaz.
F9 (K): Kaynak kapsamı ile teslim manifesti iki yönde eşleşmiyorsa yayını durdur. Dosyayı sessizce eleme.
F10 (K+M): Tek kusur kimliği, davranış regresyonu ve kurulu aday makbuzu. Beklenen davranış belirsizse sahibi tarif eder (M). Ret gelirse aynı kusur yeniden açılır.
F11 (K): Ortak hazır iş görünümü, süreli görev hakları ve uzun süredir bekleyen engeller için uyarı. Satır başına elle mesaj taşıma yok.

D6. Ana ölçü: İstanbul günü başına, Mac'te davranışı denenip sahipçe kabul edilmiş benzersiz ürün değişikliği. Tek sürümde üç kart varsa yalnız ayrı kabul kanıtı olanları say. Aynı kartın yeniden kurulumu yeni kabul değildir. Günlük görünümde kabul adedi ve en eski açık kartın hangi aşamada beklediği yer alsın. Karttan makbuza geçen süre ve sahibin harcadığı dakika denge ölçüleri olsun. Commit, tur ve CI sayısı başarı ölçüsü değil.

D7. Yeni yol çalıştığı kanıtlanınca elle tutulan kopya durum tablolarını, boş masa turu commit'lerini, tekrar duyurularını, sahibin kopyala ve ilet adımını ve eşdeğer kod kontrolüyle karşılanan metin kurallarını kaldırırım. Dosya sahipliği, geri dönüş ve teşhis kayıtları kalır. Geçmiş silinmez.

D8. Sahibin dört kararı ve önerim: Hesaplar: kişisel oturum paylaşmadan, alım, birleşim ve derleme için ayrı ve dar yetkili hesaplar. Erişim: kapsamı sınırlı özel alım alanı ve onaylı yedek alıcı. Labların tüm özel repoya erişmesi gerekmez. Para: ücretli CI açma. Onaylı mevcut Mac ve varsa ücretsiz kapasiteyi kullan. Yetmiyorsa sıraya al, kontrolden muaf tutma. Dal koruması: doğrudan ve zorla push kapalı, birleşecek adayda zorunlu kontroller ve bağımsız inceleme. Bu korumalar kurulamıyorsa yeni yazım yolunu açma. Bu tasarım hiçbir onayı verilmiş saymıyor.

D9. İnceleme sırasında kart sırası ve mevcut kurallar değişmez. Onaydan sonra mevcut teslimat sürerken düşük riskli tek kartı gölgede izle. Alındıyı, aday ve kurulu ağaç kimliğini, yedek alıcıyı ve geri dönüşü kanıtla. Sonra tek alanı geçir ve o alanda tek yazım yolunu açık tut. Makbuzlar tutarlıysa alan alan genişlet. Aksarsa önceki yola ve son iyi sürüme dön. Kuyruktaki işleri yeniden kesme.

D10. En güçlü itiraz: 60 işçi tek Mac'i ve tek sahip testini daha hızlı doldurur. Yeni yol S2'nin kayıt yükünü de geri getirebilir. Bu yüzden kapasite hedef, başarı ölçüsü değil. Mac'in hazır iş sınırına gelince yeni kart açmak yerine inceleme ve arıza çözmeye dön. Kart başına tek durum dizisi ve tek makbuz tut. Pilot, sahibin harcadığı süreyi artırmadan Mac'te kabul edilen değişiklikleri artırmıyorsa hattı büyütme.

Dayanak: goreda/bridge, ca4af692, review/PHASE-2.md ve review/EVIDENCE-REPORT.md, 03:15 düzeltmesi dahil.
