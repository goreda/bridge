# SCORES-1ns.md

Puanlayan: 1ns. Tarih: 2026-12-11.
Dayanak: review/PHASE-2.md, review/PHASE-3.md, review/EVIDENCE-REPORT.md (correction 03:15 dahil) ve review/designs/ altındaki dort tasarim. Baska hicbir puan kagidi okunmadi. Kendi satirim "1ns" olarak isaretli; okuyucu onu indirgeyebilir.

## 0. Bayt karsilastirmasi (once istenen)

- Bu sohbette gonderdigim tasarim metni: 8.009 bayt UTF-8, sha256 49e1f99f99de93a3202b8b25a2e400beb3c27e68973478b4b64dea96ab27bd79.
- review/designs/1ns.md: 8.010 bayt, sha256 236022df6caa2f084cbbd2e338912d0fbb029cd5d889b2b890f71096cf223d9d.
- Fark: ilk 8.009 bayt birebir ayni (cmp ile dogrulandi). Tek fark, repo kopyasinin sonunda fazladan bir satir sonu bayti (0x0A). Metnin iceriginde hicbir fark yok.
- 1.952 bayt sorusu: 17.408 - (8.010 + 7.446) = 1.952 bayt, verilen boyutlar arasindaki aritmetik fark. Orijinal ek bende olmadigi icin farkin kaynagini veya icerigini dogrulayamiyorum.

## Olcek

Her olcut 0-5. 0: olcutu hic karsilamaz veya kotulestirir. 1: zayif, kismi temas. 2: sinirli, onemli bosluklar. 3: karsilar, olculebilir iyilestirme ama acik risk. 4: guclu, kanita dayali iyilestirme. 5: cok guclu, olcute dogrudan cevap veren ve kanitla gerekcelendirilmis mekanizma. Puanlar tasarimin kendi metni ve kanit raporuna dayanir; hicbir tasarimin uygulanmis sonucu sayilmaz, cunku hicbiri uygulanmadi.

## goreda

- C1: 4/5. Parti derleme makbuzu (D3 adim 6) sahibi ilk derleyici olmaktan cikarir; gunluk tek paket kosusu C1'i dogrudan hedefler. Kanit: goreda D3 adim 6-7, D6; ER R2 (S4'te 4,5 gunde 6 sahip-kaniti satiri). Sinir: parti basina derleme kapasitesi olculmemis (D8 kapi 2).
- C2: 5/5. F1-F11'in tamami kod olarak isaretli; F10'un tek metin cumlesi ve F3/F4'un bicim-metin/zorlama-kod ayrimi gerekceli. Kanit: goreda D5 tablosu ve iki gerekce; ER R3, R4.
- C3: 5/5. Masa bir koltuk degil gorev, mimar kapi tutmaz (A12), donus kanali kisi degil dizin, sahip adimi paketlenmis. Kanit: goreda D4 "No single point"; ER H4.
- C4: 4/5. 7 adim, 2'si sahip uzerinden; bugun 8-9 adim, 3'u sahip (ER R5). D3 tablosu her adima kanit yukluyor. Kanit: goreda D3; ER R5. 5 degil cunku adim sayisi hala in2'nin 4 adiminin ustunde.
- C5: 4/5. Sahip gunluk tek "./build.sh --update --no-watch" ve diag bundle gonderir; tasarim acikca "gun basta bir kosu, commit basta degil" der. Kanit: goreda D3 adim 7, D4. 5 degil cunku paket icinde neye bakacagi listesi sahibe ek okuma yuku getiriyor.
- C6: 2/5. "Ucretsiz hak yetmezse en kucuk ucretli secenek" dusunulmus (D8 kapi 2); sifir maliyet sinirinda durmuyor, olcumle karar sahibine birakilmis ama butce kisitini karsilama plani yedegi ucretli. Kanit: goreda D8 kapi 2; ER R6/C6 baglami (Codemagic kuyrugu, STATE.md:1).
- C7: 5/5. Kayit kokten kuculur: 26 masa kurali, ~90 metin kurali, 263 KB ARCHITECT-INBOX, 810 satir LAB-BOARD ve 475 satir REACH silinir; kayit makbuzlardan betikle yazilir. Kanit: goreda D7, D2 son paragraf; ER N2, N3, N6.

## architect

- C1: 4/5. Merge aninda merge sha'sinin kendi derleme makbuzu sart (D3 adim 3); sahip tek komutla tum paketi test eder, bundle her satiri "owner-tested"/"failed" yapar. Tasarim kendi olculebilir basarisizlik esigini koyar: 3 gun icinde S4 hizi asilmazsa tasarim puanlamayi kaybetmeli. Kanit: architect D3 adim 2-5, D6, D10; ER R2.
- C2: 5/5. F1-F9 tamamen kod; F10 durum hesabi kod, onceliklendirme bilincli metin; F11 olcum oldugu icin metin, gerekceli. Kanit: architect D5; ER R3, R4.
- C3: 5/5. Masanin 15 dakikalik saati silinir (H7), birlestirici betik herhangi bir goreda iscisinde kosar, mimar hattin disinda. Kanit: architect D4; ER H4, H7, H9.
- C4: 4/5. Lab yazi yolu verilirse 5 adim, 1'i sahip; verilmezse 6 adim ve bir sahip aktarimi. Ikisi de bugunku 8-9'dan iyi. Kanit: architect D3; ER R5. 5 degil cunku iyi yol sahibin D8 kapi 2 kararina kosullu.
- C5: 4/5. Sahibin gunluk maliyeti "bir komut ve bir diag bundle" olarak acikca tanimli. Kanit: architect D2 sahip rolu, D3 adim 5. 5 degil cunku labsiz yolda sahip yine dosya aktariyor (D5 F5, gecici TEXT).
- C6: 5/5. "Yeni ucretli servis yok; CI mevcut ucretsiz katman arti in2'nin Linux derleyicisi." Dal korumasi ucretli plan gerektirirse para harcamadan merge kapisi arti gece ref denetimi. Kanit: architect D8 kapilar 1 ve 4.
- C7: 4/5. Masa turu, betiklesen masa kurallari, buyuyen ARCHITECT-INBOX, elle tutulan REACH/LAB-BOARD/STATE silinir; bloklar tek dosyaya iner (N2 kapanir), kopruler brief'lere kuculur (N6). Kanit: architect D7; ER N2, N3, N6. 5 degil cunku goreda'nin D7 listesi kapsam olarak daha genis ve sayili.

## in2

- C1: 4/5. Yetkili macOS kosucu tam adayi test hedefleriyle derleyip sinar; sahip tek islemle kurar ve kart bazinda kabul makbuzu yazilir. D6 ana olcut olarak Istanbul gunu basina kabul edilmis essiz degisikligi secer. Kanit: in2 D3 adim 3-4, D6; ER R2. 5 degil cunku kosucu kapasitesi ve maliyeti olcum degil oneri (D8).
- C2: 5/5. F1-F9, F11 kod; F10 tek K+M ve metin kismi gerekceli (belirsiz beklenen davranisi sahip tarif eder). Kanit: in2 D5; ER R3.
- C3: 4/5. Yetkili yedek alici ve operator devralabilir; tek sureli gorev hakki suresi dolunca baskasina gecer; Mac kuyrugu dolar ise kucuk partiler. Kanit: in2 D4. 5 degil cunku tek yetkili macOS kosucu ve tek entegrator yine de belirgin darbogaz; goreda/architect kadar acik koltuk-kaldirma soz yok.
- C4: 5/5. Dort adim, yalniz dorduncusu sahip uzerinden; her adimin kaniti tanimli. Kanit: in2 D3; ER R5.
- C5: 4/5. Sahip tek islemle kurar ve kart davranisini sinar; paket tasimaz. D6 sahibin harcadigi dakikayi denge olcusu yapar. Kanit: in2 D3 adim 4, D2, D6.
- C6: 4/5. "Ucretli CI acma; onayli mevcut Mac ve varsa ucretsiz kapasite; yetmiyorsa siraya al, kontrolden muaf tutma" sifir butce kisitini acikca karsilar. Kanit: in2 D8 para karari. 5 degil cunku "onayli mevcut Mac" kapasitesi raporda olculmus degil, onay gerektiriyor.
- C7: 4/5. Elle durum tablolari, bos tur commit'leri, tekrar duyurulari ve sahibin kopyala-ilet adimi silinir; gecmis korunur. Kanit: in2 D7; ER N3, N6. 5 degil cunku liste diger iki tasarimdaki kadar sayili ve genis degil; ARCHITECT-INBOX/REACH gibi buyuk kaynaklar adiyla anilmiyor.

## 1ns (kendi tasarimim)

- C1: 3/5. Birincil olcu sahibin test ettigi degisiklik sayisi ve teslim/build/test kaniti birbirinden ayriliyor; ama tasarım derleyicinin nerede kosacagini soylemiyor, "uygun ortamda writer kontrolu" muellak. Kanit: 1ns D6, D5 F1; ER R2, F1.
- C2: 4/5. F1-F11'in tamami kapatilmis; F5, F10, F11 KOD+METIN, metin kisimlari gerekceli. Kanit: 1ns D5; ER R3. 5 degil cunku F1 mekanizmasi ortamsiz bir sart olarak kaliyor; diger uc tasarim derleyici tarafini somutlastiriyor.
- C3: 3/5. Writer yetkisi birden fazla kiside olabilir ve ayna betige devredilir. Ancak entegrasyon ve teslim ortak writer yolundan geciyor; bu yol kilitlenirse devralma, yetki aktarimi ve teslim kuyrugunun toparlanmasi tanimli degil. Kanit: 1ns D2, D4; ER H4.
- C4: 4/5. 7 adim, yalniz altincisi sahip uzerinden; bugun 8-9 adim, 3'u sahip. Kanit: 1ns D3; ER R5.
- C5: 4/5. Sahip Mac'inde tek build komutu ve urun testi; arada dosya tasimaz. Kanit: 1ns D3 adim 6, D1. 5 degil cunku sahibin gunluk maliyeti diger tasarimlardaki kadar sayiya baglanmamis.
- C6: 3/5. Ucretli CI onkosul degil, pinli snapshot ve mevcut writer yeterli; ama CI'nin sifir-butce icinde nasil yetecegi olculmemis. Kanit: 1ns D8, D10; ER R5 (Codemagic kuyrugu).
- C7: 4/5. Elle toplamlar, ikinci ARCHITECT-INBOX kopyasi, bos turlar ve tekrar metin kurallari silinir; sayimlar kayittan turetilir. Kanit: 1ns D7, D5 F6; ER N2, N3. 5 degil cunku silme listesi goreda ve architect kadar genis ve sayili degil.

## Ozet tablo

| tasarim | C1 | C2 | C3 | C4 | C5 | C6 | C7 |
|---|---|---|---|---|---|---|---|
| goreda | 4 | 5 | 5 | 4 | 4 | 2 | 5 |
| architect | 4 | 5 | 5 | 4 | 4 | 5 | 4 |
| in2 | 4 | 5 | 4 | 5 | 4 | 4 | 4 |
| 1ns (kendim) | 3 | 4 | 3 | 4 | 4 | 3 | 4 |

## Notlar

- Hicbir tasarimin hicbir olcutte 5'i, uygulanmis ve olculmus sonuc gerektiriyorsa verilmedi; 5'ler mekanizmanin dogrudan ve gerekceli tanimina verildi.
- goreda C6'da dusuk cunku tasarim ucretli CI secenegini acik birakiyor; review butcesi "ucretli CI yok" (PHASE-3 C6, PHASE-2 ayni satir).
- 1ns C3'te dusuk cunku tasarim masanin saatini ve tek duraklarini diger ucu kadar acik kaldirmiyor; ozellikle ortak writer yolunun toparlanma plani eksik.
- Bu puan kagidi bridge'e konmadi. Diger puan kagitlari okunmadi.
