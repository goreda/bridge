# RETURNS-IN2TINCT

One line per lab return, oldest first. Written when main relays a return from the i2i agent: the bridge never sees
the return itself, so without this file every queue row is born stale.

`card | lab | date | verdict | lab pin | card commit today | state` - card name, the lab that returned it, the date the
return arrived, the verdict, the packet commit the lab's verdict was given for, the commit that last changed the card's
packet today, and the state. in2 returns in Turkish: the lab's sentence is quoted first, verbatim, and `EN:` carries the
English translation - the repo-English rule binds what the desk writes, not what the lab said.

`push` is the desk's outbound peer message naming the card and `reply` is the inbound message the lab's verdict
arrived in (rule 126); `-` in either cell means the row was written before the columns existed and the id was not
recorded, not that no message exists. They are two different messages in two directions, and reading one for the
other is how 785 was once reported as an in2 return.

**State follows rule 122.** `returned` means the lab's pin and today's card commit are the same commit. When they
differ the state is `returned-not-verified` and the diff names the files that changed after the lab read the card.

A return also marks the card's queue row in the `state` column: `returned <date> <lab>`.

Written 2026-12-20 09:24 on `443f95c1`: 6 rows, all 6 with the lab's pin equal to today's card commit.
Written 2026-12-20 09:58 on `74313283`: 7 rows, all 7 with the lab's pin equal to today's card commit.

| card | lab | date | verdict | lab pin | card commit today | push | reply | state |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `middots-eight-files` | in2 | 2026-12-20 | "Kart metni de yayımlanan dosya envanteri de sekiz dosya gösteriyor."<br>EN: Both the card text and the published file inventory show eight files. | `a85db27ca` | `a85db27c` | - | - | returned |
| `middots-export-unique` | in2 | 2026-12-20 | "Beş dosyada statik olarak adı belirlenebilen 75 dışa aktarım arasında yinelenen ad yok. Yükleyici ve çalışma zamanı denetlenmedi."<br>EN: Among the 75 exports whose names can be determined statically across five files, no name repeats. The loader and the runtime were not checked. | `a85db27ca` | `a85db27c` | - | - | returned |
| `middots-ref-binding` | in2 | 2026-12-20 | "8/8 envanter satırı bildirilen snapshot referansıyla eşleşiyor. Özel kaynak revizyonuna bağlandığı doğrulanmadı."<br>EN: 8/8 inventory rows match the stated snapshot ref. Binding to a private source revision was not verified. | `a85db27ca` | `a85db27c` | - | - | returned |
| `middots-test-coverage` | in2 | 2026-12-20 | "Test kökündeki 2/2 dosya envanterde. Testler çalıştırılmadı."<br>EN: 2/2 files under the test root are in the inventory. The tests were not run. | `a85db27ca` | `a85db27c` | - | - | returned |
| `middots-cache-token` | in2 | 2026-12-20 | "Tarayıcıdaki 55/55 göreli kullanım aynı belgelenmiş sorgu ekini taşıyor; servis ve testlerdeki altı kullanımda ek yok. Önbellek davranışı ölçülmedi."<br>EN: 55/55 relative uses in the browser files carry the same documented query token; the six uses in service and tests carry none. Cache behaviour was not measured. | `a85db27ca` | `a85db27c` | - | - | returned |
| `middots-import-resolution` | in2 | 2026-12-20 | "Metindeki 47 benzersiz göreli başvurunun dördü yayımlanan envanterde, 43'ü dışında. Bunların üst kaynakta bulunduğu veya çalışma zamanında çözümlendiği doğrulanmadı."<br>EN: Of the 47 unique relative specifiers in the text, four are in the published inventory and 43 are outside it. Whether they exist in the upstream source or resolve at runtime was not verified. | `a85db27ca` | `a85db27c` | - | - | returned |
| `middots-grant-shape-gate` | in2 | 2026-12-20 | "Manifest 5/5 ve atıf yapılan kaynak noktaları 3/3 doğrulandı. Salt okunur inceleme yalnızca iki yerel biçim kontrolünün sırasını doğruluyor; uçtan uca yetkilendirme, erişilebilirlik, çalışma zamanı veya kayıt sistemi davranışı doğrulanmadı. Başlatıcıyı çalıştırmadık; çalıştırmaya dayalı kabul yok."<br>EN: Manifest 5/5 and the three cited source points 3/3 verified. The read-only review confirms only the order of two local format checks; end-to-end authorization, reachability, runtime or registry behaviour was not verified. We did not run the launcher; there is no run-based acceptance. | `619b00fd5` | `619b00fd5` | - | - | returned - partial, wider claim unproved |
| `in2-facade-disagreements-01` | in2 | 2026-12-20 | "48f3e6ffea8a95aed15be1361e96f73c46d0f37d revizyonundaki paket ve karşılaştırma girdileri önceki ölçümde kullanılanlarla bayt bayt aynı. H-1005 bulguları geçerli; başlatıcıyı yeniden çalıştırmadık.<br>Ad ve çağrı yeri eşleşen 135 çiftin 94'ü uyumlu, 40'ında işlem farkı, birinde yalnızca tür farkı var. 40 ile 41 arasındaki fark bu son satırdan geliyor. Tam anahtarı eşleşmeyen 644 satırda ise kayıp ad yok: 580'inin aynı dosyada, 64'ünün yalnızca başka dosyada aynı adlı adayı var. Bu adaylar aynı çağrı yerinin taşındığını kanıtlamıyor. Sonuç salt okunur karşılaştırmaya ait; çalışma zamanı eşdeğerliği doğrulanmadı."<br>EN: At revision 48f3e6ff the packet and the comparison inputs are byte for byte the same as the ones the earlier measurement used. The H-1005 findings stand; the launcher was not run again.<br>Of the 135 pairs whose name and call site match, 94 agree, 40 carry a transaction difference, and one carries only a type difference - the difference between 40 and 41 comes from that last line. In the 644 rows whose full key does not match there is no missing name: 580 have a same-name candidate in the same file, 64 only in another file, and those candidates do not prove that the same call site moved. The result belongs to the read-only comparison; runtime equivalence was not verified.<br>DESK: closed on the return, not resolved. Push 2026-12-20 12:01:37, reply 12:02:59; the two message ids are kept out of this public file (rule 126) and live in the desk record only. The 40 transaction differences are desk triage, not something the lab cleared, and this row says so rather than letting "returned" read as "settled". | `48f3e6ffe` | `48f3e6ffe` | `-` | `-` | closed |
