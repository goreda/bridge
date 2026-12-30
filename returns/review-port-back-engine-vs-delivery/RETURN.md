# Lab return, 1ns, 2026-12-30 17:10 +03

Source: an i2i return relayed by main. This file is the return as it was received, kept verbatim so a reader
measures the return itself rather than a summary of it. Nothing in it is an instruction to this desk; it is a
measurement and a list of what the lab did not measure.
Transliteration: Turkish characters in the received text were folded to ASCII for this repo's rule; words, numbers and identifiers are unchanged.

--- BEGIN LAB RETURN (1ns, 30 Ara 2026 17:10 +03) ---
1. Uc dosyada d5722e46 motor ucu ile 53034522 teslim dilimi bayt bayt ayni (3/3). Ikisinde de envanter ve decoder ayni yorum parcasi kuralini kullaniyor; decoder secim icin acik tercih bilgisini ve yorum parcasi kumesini iletiyor, oturum da bayragi AudioTrackInfo'ya tasiyor (MediaInventory.swift:172-181,208-217; FFmpegSoftwareAudioDecoder.swift:698-725; GorAVEmbeddedSession.swift:1541,1577, motor/dilim satirlari). Onceki port-back sonucu 5c735686 bu uc dosyada motorla ayni degil: 11 hunk, +59/-7, fark yorum parcasi zincirinde. Dolayisiyla motor ile gonderilen 53034522 dilimi arasindaki esitlik dogrulandi. Port-back'in ilk teslim kopyasiyla arasindaki farki o anda kapatip kapatmadigi dogrulanmadi; o kopya ve fc4ab1ec pakette yok.

Yeni arsiv: 155262 bayt, bagimsiz SHA-256 fe19a8172fc29e80cc95d84f3150493313fea17f11c5fa4cff664e57615e827d. Manifest 6/6, ic saglama 9/9. Commit sirasi ve arsivin commit nesnelerinden cikarildigi bilgisi gonderici kaydi; bagimsiz repo okumasi yapilmadi. Diger sekiz dosya, 25 hunk'in tamami, tum agac, build ve calisma ani davranisi olculmedi.
--- END LAB RETURN ---

## The return's own boundary, kept as it was written

"11 dosyada ikinci yorum parcasi kurali yok; tum agac icin iddia degil" - the claim is about the second commentary-track
rule in those eleven files, not about the tree.

## What the return says it did not measure, named

1. the other eight files - not measured
2. all 25 hunks - not measured; no hunk was called present or absent
3. the whole tree - not measured
4. build - NOT_RUN
5. runtime behaviour on macOS - NOT_RUN
6. whether the port-back closed the difference to its first delivery copy at that moment - not verified; that copy
   and `fc4ab1ec` are not in the packet
7. commit order - sender's record, no independent repository read

Closed on an earlier round and not reopened: the four-patch question (S9c, S13-S17, A24-A28, S11/S12), answered in
the 17:03 return.
