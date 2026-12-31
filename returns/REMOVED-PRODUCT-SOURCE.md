# Product source removed from this tree

The owner's rule of 2026-12-25: product source does not travel in this public repository.

**Running total: 120 files removed, 2026-12-31.** The date splits into three passes, and the passes are what the numbers
mean: 4 files first (the ones a gate finally saw), then 72 in languages no gate listed (C++, GLSL), then 44 diffs decided
by their hunks. By the end of the second pass the file held 76 records; it now holds 120.

Each line is the whole record of what was there - the identity stays, the bytes do not, and the content is in the private
record.

```
return in2-170 | returns/in2-170/v3/main-maintip-reference.swift.txt | 24713 B | 385 satir | sha256=68320fb7d6fb2746598b13eb9d3886a5239aa2d52882860ecc55ea216d04354a | girdi: c0a3221b2 2026-12-10 13:17 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-52 | returns/in2-52/GorAVLogLines.visibility.diff | 3870 B | 81 satir | sha256=08eeb7e6241653dafbf3ccf442b2e21f96097caf73ffb35ca6070dec766461ac | girdi: 60e8c2df8 2026-12-08 15:41 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-95 | returns/in2-95/diffs/cue-main.swift.diff | 31126 B | 470 satir | sha256=51ca526fe7209633dd7f740161fbac1cdae94b0f37f69651fb22cf5dc27edac8 | girdi: 43bffcbcf 2026-12-09 07:05 | icerik ozel kayitta: LANDING-RECORD-private.md
packet w-0261 | packets/w-0261-strict-concurrency-test-hygiene/continuation-c8d3e29-20261104/logs/build-tests-ae35565a.log | 4527 B | 63 satir | sha256=98d53108bee0cd7f88f6c26490904114406f09e59afcbd2c6bb3bf975316982b | girdi: c1dca9619 2026-11-04 05:46 | icerik ozel kayitta: LANDING-RECORD-private.md
```


## 2026-12-31, second pass: 72 files in languages no gate listed

The first four were found because a gate finally asked what is in a file. These 72 were found the same way and are the
same class, one size larger: C++ and GLSL, the product's own languages, were in none of the three extension lists that
asked "is this code" - so 583,849 bytes of product source sat in this public tree with no gate naming them.

```
return 1ns-52 | returns/1ns-52/files/v8/wrappers/gorav/hushu_gorav.hpp | 2599 B | 60 satir | sha256=71f9a9e72f470ade0a4a464fc8efd121ae10cf562c81a2683d8e3121c02d74af | girdi: fa3660f41 2026-12-08 06:38:55 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/core/api.cpp | 2670 B | 77 satir | sha256=0d5192be4864091ca641a067d8b6e81ba1b9eba90a24586f5ea34f16ab28da51 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/core/chain.cpp | 3256 B | 80 satir | sha256=53399628acd05d600ddad1c7655207f832db4a0aabc3c9f80197232d06130d08 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/core/chain.hpp | 1929 B | 49 satir | sha256=5324874a31e8fbb15df786d0f923cc19eb8a9f4e6e9bfd3520a08004956b66c8 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/core/stage.hpp | 2745 B | 72 satir | sha256=bcd2d66a746b0e9a2919b3c08b1498b911f944e7dd366b2ec5f4237317b102b4 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/dsp/fft.cpp | 4141 B | 113 satir | sha256=431d1a6442260a87ba50b19617828d0ec413b5a764ba73649b51429779e40c3a | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/dsp/fft.hpp | 1134 B | 37 satir | sha256=00623a428c347f6ab606def338f402f857ed9f25f6233c36a3c74d3e64fd27f4 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/stages/hit_detect.cpp | 8414 B | 216 satir | sha256=c0720b77fb090a058f625385ed848317c477df274edb558e05f9488746a96b70 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/stages/hit_detect.hpp | 3987 B | 94 satir | sha256=ea611de1aa7539c5db6fafc5772c8de0071dda712da31784458de3a14f785187 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/src/stages/transient_restore_hd.cpp | 9545 B | 201 satir | sha256=54c24207d59b02a9e1e640aa7912d2b7a5ef9773691be970bd69bb367512f601 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/files/tests/cpp/test_noalloc.cpp | 4331 B | 90 satir | sha256=31c5a0ff04a448f346c7bbb695980297155ff23c95f184edb9ed8f59bebee030 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-55 | returns/1ns-55/tests/probe_block_size.cpp | 2529 B | 40 satir | sha256=ee4e5f3cdda4494d5bc2b899d44ead15ff3c2a4115bfe6d1c4100f1d21b38c5d | girdi: 3601a1b52 2026-12-08 06:55:54 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-55 | returns/1ns-55/tests/probe_common.hpp | 1204 B | 25 satir | sha256=c343855ce1460c46b56190c325ebeaf66eaf277ccb7032aea98b9fca3281231a | girdi: 3601a1b52 2026-12-08 06:55:54 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-55 | returns/1ns-55/tests/probe_pre_ms.cpp | 3915 B | 67 satir | sha256=092df5706728fbe7c81ae46a69c2b12cd867bdf3aaa566824bacbd466d628983 | girdi: 3601a1b52 2026-12-08 06:55:54 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-55 | returns/1ns-55/tests/probe_tr_alignment.cpp | 2254 B | 42 satir | sha256=b041c2e731ffdb361a2fd78e40f55b4cd0e3d41b4f4aa8c77e12013d93e910d7 | girdi: 3601a1b52 2026-12-08 06:55:54 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-56 | returns/1ns-56/files/src/core/chain.cpp | 5057 B | 111 satir | sha256=7dd5177e46ca44405c562125782fc218d95e58061a2f4b40afae780d3f84826e | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-56 | returns/1ns-56/files/src/core/chain.hpp | 2329 B | 55 satir | sha256=a0bf734eb8f90ddbd935747f30a97a5e110524f8fde3e1606080273ec3ecc134 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-56 | returns/1ns-56/files/tests/cpp/probe_common.hpp | 1204 B | 25 satir | sha256=c343855ce1460c46b56190c325ebeaf66eaf277ccb7032aea98b9fca3281231a | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-56 | returns/1ns-56/files/tests/cpp/probe_tr_alignment.cpp | 2254 B | 42 satir | sha256=b041c2e731ffdb361a2fd78e40f55b4cd0e3d41b4f4aa8c77e12013d93e910d7 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-56 | returns/1ns-56/files/tests/cpp/test_ref_alignment.cpp | 2882 B | 56 satir | sha256=ed311f3b71be31215783c45944b5094749a251a5c05945fff37fd74427510b48 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-57 | returns/1ns-57/files/tests/cpp/test_gorav_wrapper.cpp | 7399 B | 144 satir | sha256=b08902f1e5718e2e20ae4e706362c0c06fc502fbbedfcc3372d014757e68e46c | girdi: 483daab3a 2026-12-08 07:56:04 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-57 | returns/1ns-57/files/wrappers/gorav/hushu_gorav.hpp | 4759 B | 109 satir | sha256=78e397e5bda427204a8e441f38facf01c09e44530578a4cc6d0fcd4dd7f2b54c | girdi: 483daab3a 2026-12-08 07:56:04 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-58 | returns/1ns-58/probe_pre_ms_headloss.cpp | 7526 B | 121 satir | sha256=cb6a0c9e8eb8cf931d76ceab8c32c1fb1de65678bf217c3a873dc61e89a76508 | girdi: 483daab3a 2026-12-08 07:56:04 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-59 | returns/1ns-59/probes/probe_common.hpp | 1204 B | 25 satir | sha256=c343855ce1460c46b56190c325ebeaf66eaf277ccb7032aea98b9fca3281231a | girdi: 0af47d985 2026-12-08 08:24:22 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-59 | returns/1ns-59/probes/probe_pre_ms55_on_58.cpp | 6053 B | 102 satir | sha256=78b03804abf7406279870b3b8c2266dbd9e584f9da93104799972ecc2e1ddd62 | girdi: 0af47d985 2026-12-08 08:24:22 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-59 | returns/1ns-59/probes/probe_pre_ms_split.cpp | 8851 B | 157 satir | sha256=3cd56d6094b5b16359d46d9bc4079279f45e94d78c0f8a57eef43b0a2753611e | girdi: 0af47d985 2026-12-08 08:24:22 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-59 | returns/1ns-59/probes/signal_1ns58.hpp | 1643 B | 36 satir | sha256=9ed5733571b3368a8e7e3645030beb8fa2bd82eef4cd75692f0a73562a6833bb | girdi: 0af47d985 2026-12-08 08:24:22 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-60 | returns/1ns-60/diff_harness.cpp | 15350 B | 315 satir | sha256=a06ec146909931749589d7277520d4cf81e68f35abe5e28a4a64152b6d63c95e | girdi: c34606ec0 2026-12-08 08:58:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-60 | returns/1ns-60/test_api_edge.cpp | 1442 B | 34 satir | sha256=e39d0fdea73eefbec9ab1bafd901935b56592446482bb03a244951c78875ec6d | girdi: c34606ec0 2026-12-08 08:58:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-60 | returns/1ns-60/test_pushdet.cpp | 529 B | 13 satir | sha256=5f658785dbf81f64f8fc36c64c13d7bd1ea480e93f0b779cb1a3a94e3ddb2ccc | girdi: c34606ec0 2026-12-08 08:58:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-60 | returns/1ns-60/test_trailq.cpp | 990 B | 25 satir | sha256=7b4c1f92ddbd854853f37191724908055a12fd1dd0b327b6b7a03c8350d838fc | girdi: c34606ec0 2026-12-08 08:58:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-61 | returns/1ns-61/files/src/stages/transient_restore_hd.cpp | 10526 B | 219 satir | sha256=1ccd79db1446e1ee3792f4a8963b64ea7a80c558d56795864985eced07a6320b | girdi: c34606ec0 2026-12-08 08:58:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-61 | returns/1ns-61/files/tests/cpp/test_tr_pre_limit.cpp | 3073 B | 56 satir | sha256=ad17f209c21029ca4dba1740c5998c966a37bf7cc349f2f42dbf17ce9c25b9cb | girdi: c34606ec0 2026-12-08 08:58:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-61 | returns/1ns-61/logs/drv_pre_diff.cpp | 1668 B | 38 satir | sha256=9aadff7bcfb8df985552ac2f929dd1c97b7ef497f9ce1cbff979a4d7ce74865d | girdi: c34606ec0 2026-12-08 08:58:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-62 | returns/1ns-62/differential/diff_1ns62.cpp | 4010 B | 94 satir | sha256=d7493e7f2f7c8a95eb92f89c0d9f2f34e7c4bdf9655f813e0d806d85ff3aba18 | girdi: ba659de15 2026-12-08 09:29:00 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-62 | returns/1ns-62/files/test_tr_pre_limit.cpp | 4772 B | 83 satir | sha256=619ceef5a653d16d21d66d71289cf4209e5e1021ef883a11011456a8008a074f | girdi: ba659de15 2026-12-08 09:29:00 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-62 | returns/1ns-62/files/transient_restore_hd.cpp | 11875 B | 241 satir | sha256=7acd3e5bbf5c1428737e7cfc081d3542b73974be147200b2fd656f20d7f33539 | girdi: ba659de15 2026-12-08 09:29:00 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-62 | returns/1ns-62/measurement/probe_pre_ms_sr.cpp | 7096 B | 128 satir | sha256=f894d9e5a00eee515e1741bdcd2dba55588fb0e2e84ac739d234e2de758887e1 | girdi: ba659de15 2026-12-08 09:29:00 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-62 | returns/1ns-62/measurement/signal_58_sr.hpp | 1605 B | 35 satir | sha256=cfb4a876fec4d3a9e48a419345753db6b981642e60b23de771463db79dbe4c6a | girdi: ba659de15 2026-12-08 09:29:00 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-63 | returns/1ns-63/harness_1ns63.cpp | 16840 B | 329 satir | sha256=9572e951350fcbbb9b23d60e2b1ed2f58045186100ca7a0de344cf31125bde7e | girdi: 4395c36a7 2026-12-08 09:57:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-63 | returns/1ns-63/shiftcheck.cpp | 1946 B | 35 satir | sha256=79d5efbb08823c13b6576bc9ede65ab0ad31c5c716ba9f3c1dc67ce872994910 | girdi: 4395c36a7 2026-12-08 09:57:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-63 | returns/1ns-63/shiftloc.cpp | 1652 B | 26 satir | sha256=8d58daf3398103fe054aac7f59282dcd8a49fb3e074501f48ec1daabace2a419 | girdi: 4395c36a7 2026-12-08 09:57:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-64 | returns/1ns-64/diag_1ns64.cpp | 3340 B | 74 satir | sha256=b592bdb9531f3c8d235bf023616ca9a3b55ab124978f199dd33821de6c739fb6 | girdi: 4395c36a7 2026-12-08 09:57:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-64 | returns/1ns-64/trace_1ns64.cpp | 5971 B | 127 satir | sha256=140a43d88c2b1631f1df19c6414931ecaf127f0da8ba384a8f34605ec3c869d8 | girdi: 4395c36a7 2026-12-08 09:57:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-65 | returns/1ns-65/files/api.cpp | 3380 B | 90 satir | sha256=f0ec0923e772fcddc2326acd563b13e09967a07678128a2d4b5c802b5ee30cc8 | girdi: 99a202186 2026-12-08 10:29:27 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-65 | returns/1ns-65/files/hushu_gorav.hpp | 5033 B | 113 satir | sha256=3e7558a2a2d1157decba5840e6b17dc1f772f8e4e5e4d9907a2573c961cef082 | girdi: 99a202186 2026-12-08 10:29:27 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-65 | returns/1ns-65/files/test_nonfinite.cpp | 4886 B | 94 satir | sha256=5b32eb2fef602357688b3b6c06009bdd6610b37294cecaae820cdb9aa286299c | girdi: 99a202186 2026-12-08 10:29:27 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-66 | returns/1ns-66/harness_1ns66.cpp | 5356 B | 118 satir | sha256=66af7431f5f5cd18e38129cde485489c9272384d54fdaeb85b8558f460f663aa | girdi: 99a202186 2026-12-08 10:29:27 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-67 | returns/1ns-67/files/hit_detect.cpp | 8995 B | 225 satir | sha256=0332241dfe9171c5c9f63c8f8bc4bffedfe09ed5659e4ad650f24786b67f6d07 | girdi: 673288119 2026-12-08 11:30:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-67 | returns/1ns-67/files/test_block_carry.cpp | 6925 B | 138 satir | sha256=072b0954e51386d351528fa870ab577c3f35abfc64874a45ff01b9480f05f99d | girdi: 673288119 2026-12-08 11:30:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-67 | returns/1ns-67/files/transient_restore_hd.cpp | 12247 B | 247 satir | sha256=304224ea8ef138a6a58452539efe9363c8e915998bb5551c0538ca69c48dffb1 | girdi: 673288119 2026-12-08 11:30:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-67 | returns/1ns-67/harness_1ns67.cpp | 10329 B | 188 satir | sha256=c8fc961a311f93828b54a67760bf8def911fdd182de47002ca3ecc3d42f914b5 | girdi: 673288119 2026-12-08 11:30:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-68 | returns/1ns-68/files/api.cpp | 3725 B | 97 satir | sha256=d43aac3609dab074181b63e582cc71574b0a86babfcb073ff6d816768c6009c5 | girdi: 673288119 2026-12-08 11:30:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-68 | returns/1ns-68/files/stage.hpp | 3294 B | 81 satir | sha256=caaa6ea27f4445c5adf9f021b08002629a4aa5b7593865a400aad6f62f83132a | girdi: 673288119 2026-12-08 11:30:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-68 | returns/1ns-68/files/test_minblock.cpp | 1160 B | 22 satir | sha256=7a224e2e4ad8523ef034eb137279edd233c534bebc7f738dfbe96821fc442c52 | girdi: 673288119 2026-12-08 11:30:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-69 | returns/1ns-69/harness_1ns69.cpp | 6981 B | 142 satir | sha256=966d874298748ea962f0e57bcd2d824de4b174ce0ef46e1f9174c3e3e05f5ede | girdi: 606c5c935 2026-12-08 12:26:18 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-70 | returns/1ns-70/probe_1ns70.cpp | 3438 B | 57 satir | sha256=5b2116b9f500e7050afb69022b777c6aca9ad9c9f0346ff77ec06bc9b477e2ef | girdi: 606c5c935 2026-12-08 12:26:18 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-71 | returns/1ns-71/files/src/stages/hit_detect.cpp | 9297 B | 229 satir | sha256=303297ff613a3c1995b5fc8c101ae7270805a27ebacc63aa033aade97fdac80b | girdi: 87e914a0a 2026-12-08 15:23:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-71 | returns/1ns-71/files/src/stages/hit_detect.hpp | 4151 B | 97 satir | sha256=27c0e83b5702f6dd71bf7529d9c4b642bac247877827e7b97a11fd568a24b241 | girdi: 87e914a0a 2026-12-08 15:23:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-71 | returns/1ns-71/files/tests/cpp/test_schedule_invariance.cpp | 4805 B | 101 satir | sha256=c2410b2abe5370958be6c80dcf4b369dc10478b3857d1a8c6159f5d979f1d1f4 | girdi: 87e914a0a 2026-12-08 15:23:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-71 | returns/1ns-71/harness_1ns69.cpp | 6981 B | 142 satir | sha256=966d874298748ea962f0e57bcd2d824de4b174ce0ef46e1f9174c3e3e05f5ede | girdi: 87e914a0a 2026-12-08 15:23:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-71 | returns/1ns-71/harness_1ns71.cpp | 6686 B | 132 satir | sha256=9aa634ed227ae7c821aaaaaf7a1e33ebae999101d3a709604baf11d92c511c22 | girdi: 87e914a0a 2026-12-08 15:23:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-71 | returns/1ns-71/probe_delay.cpp | 501 B | 13 satir | sha256=5e4f5e7c6e3de42a192963f0164c5dbf1e6382d6349ff44813e81f824afca22c | girdi: 87e914a0a 2026-12-08 15:23:05 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-73 | returns/1ns-73/archive-1ns-68/tree/src/core/api.cpp | 3725 B | 97 satir | sha256=d43aac3609dab074181b63e582cc71574b0a86babfcb073ff6d816768c6009c5 | girdi: c877e684a 2026-12-08 12:53:52 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-73 | returns/1ns-73/archive-1ns-68/tree/src/core/stage.hpp | 3294 B | 81 satir | sha256=caaa6ea27f4445c5adf9f021b08002629a4aa5b7593865a400aad6f62f83132a | girdi: c877e684a 2026-12-08 12:53:52 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-73 | returns/1ns-73/archive-1ns-68/tree/tests/cpp/test_minblock.cpp | 1160 B | 22 satir | sha256=7a224e2e4ad8523ef034eb137279edd233c534bebc7f738dfbe96821fc442c52 | girdi: c877e684a 2026-12-08 12:53:52 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-2-v1 | returns/in2-2-v1/fixtures/extended.glsl | 39862 B | 916 satir | sha256=0fb97b85fe444e295f5c04cd0a79882376d0fa7fe3921d2ca94c39f2119f0fee | girdi: 660d51376 2026-12-06 18:20:31 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-2-v1 | returns/in2-2-v1/fixtures/pack.glsl | 49805 B | 1080 satir | sha256=b93be90f1b0b19c3c1efa529e560f554b6439d6fb3a367ecc427a7c0f78b8014 | girdi: 660d51376 2026-12-06 18:20:31 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-2-v2 | returns/in2-2-v2/fixtures/extended.glsl | 39862 B | 916 satir | sha256=0fb97b85fe444e295f5c04cd0a79882376d0fa7fe3921d2ca94c39f2119f0fee | girdi: 8325df3b9 2026-12-07 17:01:04 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-2-v2 | returns/in2-2-v2/fixtures/pack.glsl | 49805 B | 1080 satir | sha256=b93be90f1b0b19c3c1efa529e560f554b6439d6fb3a367ecc427a7c0f78b8014 | girdi: 8325df3b9 2026-12-07 17:01:04 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-2 | returns/in2-2/fixtures/extended.glsl | 39862 B | 916 satir | sha256=0fb97b85fe444e295f5c04cd0a79882376d0fa7fe3921d2ca94c39f2119f0fee | girdi: 0806c1223 2026-12-06 18:20:52 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-2 | returns/in2-2/fixtures/pack.glsl | 49805 B | 1080 satir | sha256=b93be90f1b0b19c3c1efa529e560f554b6439d6fb3a367ecc427a7c0f78b8014 | girdi: 0806c1223 2026-12-06 18:20:52 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
```

All four entered between 2026-11-04 and 2026-12-10, before the 2026-12-25 rule existed. The rule was not broken; it was
not applied backwards. That distinction is worth keeping: one is a lapse, the other is a scope.

Removing a file from this tree does not remove it from history. The commits named above still carry the bytes, and what to
do about that is the owner's decision (`todo-01MB2SEFTYABJ7YS5ZJ4YKSZWW`), not this file's.

## 2026-12-31, third pass: 44 diffs, decided by their hunks

These were classified by reading them, not by their names. A path test said four; the hunks said 44 - every one of them
carries product source lines (`func`, `class`, `#include`), against relative paths (`orig.swift`, `before/VTTParser.swift`)
that never name the product tree. The path is a hint; the hunk is the answer.

The consequence, stated because it is a design fact and not a side effect: **a return whose payload is product code
cannot live on the public bridge at all.** Such payloads go to the private side over i2i, under the owner's 25 Dec rule.
The bridge keeps returns as records and routing; the payload moves. Where a return directory is left with no content, the
row below says where its content is, and that row is the return's record.

```
return 1ns-201 | returns/1ns-201/Wireframe201.diff | 6249 B | 92 satir | sha256=762cb28787960abe5ba666736d17e814303004a1a21afac9c0a66c158ec56f0a | girdi: d41aa93e5 2026-12-10 12:00:33 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-201 | returns/1ns-201/round2-rebased/Wireframe201.diff | 6171 B | 92 satir | sha256=82cc5d4896cbfb015e3bb7bba0522d34b5754f0a8fc207d93b5d9404ccd38a4a | girdi: 16682cbc7 2026-12-10 12:42:58 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-52 | returns/1ns-52/diffs/v8-wrappers_gorav_hushu_gorav.hpp.diff | 276 B | 11 satir | sha256=ac95498d2c5f4b5bb84ed489a23a78641183a9016ecc46bc56369a6266cdc9dc | girdi: fa3660f41 2026-12-08 06:38:55 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/diffs/src_core_api.cpp.diff | 1577 B | 41 satir | sha256=8e1fe95af69dfd289f8df005a26f8bdfcbc08422c539ac50df584f861bf77659 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/diffs/src_core_chain.cpp.diff | 1673 B | 46 satir | sha256=6c6be91b3e9b0d314780276a2f9c57e3e2e396eef7502fd1adea3d6c467d2122 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/diffs/src_core_chain.hpp.diff | 1340 B | 30 satir | sha256=3e093dda0487d3216dca49468ac8677160ba4ab8a69538a414063d38a1eb6f38 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/diffs/src_core_stage.hpp.diff | 1458 B | 35 satir | sha256=ec96b1f210675acc9cfd514ffe59735598f8547086c4c344bc12e7cb8fbb9487 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/diffs/src_stages_hit_detect.cpp.diff | 7122 B | 169 satir | sha256=a1b5f613d31548f74301744b3afcaa80a869af69fb3088c1ef8af26f26748309 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/diffs/src_stages_hit_detect.hpp.diff | 2900 B | 68 satir | sha256=68fe2079ec406a6895eaa8bab070eb1a1295dae2c58b119b59e252bbdf1262a9 | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-54 | returns/1ns-54/diffs/src_stages_transient_restore_hd.cpp.diff | 6296 B | 129 satir | sha256=e7e5e2ccd4f3b6dfd06643b2942f56ba6b9e8f55be9c1af8dd1a24662ee265ce | girdi: ed33deb06 2026-12-08 07:31:09 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-57 | returns/1ns-57/diffs/hushu_gorav.hpp.diff | 4249 B | 95 satir | sha256=7cd9f855dac4b7335e8eee9abd29676b4e0e36d0f837b3f63b62847bea2f946e | girdi: 483daab3a 2026-12-08 07:56:04 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-61 | returns/1ns-61/diffs/transient_restore_hd.cpp.diff | 1717 B | 36 satir | sha256=6722962dff4fcb7cce98b8769528089a5470e8736436fc5257737057917da47e | girdi: c34606ec0 2026-12-08 08:58:50 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-65 | returns/1ns-65/rev7-to-rev8.diff | 10022 B | 187 satir | sha256=e1bd8d324824f4ce00a1e38b475596833366d76d2e4f1e2f50bae3bb2e7468ac | girdi: 99a202186 2026-12-08 10:29:27 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return 1ns-73 | returns/1ns-73/archive-1ns-68/1ns-68-vs-rev9.diff | 5161 B | 90 satir | sha256=c3e2ebc9e5fc45b1ce22ee4bb13e2cd7af38ff713083c069a2a30eaa41f08a76 | girdi: c877e684a 2026-12-08 12:53:52 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-152 | returns/in2-152/Wireframe152.diff | 4701 B | 62 satir | sha256=952bc2152faf4bf5b70969bb6498e5be85007bb54fcb0d8e58f44be782a8660a | girdi: 90ec8f25d 2026-12-10 03:30:06 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-53 | returns/in2-53/main.diff | 1397 B | 28 satir | sha256=9435ba8b412b5ff47204b600a3cd103b952072b16d9a1f5dd3ab4c4d27825c70 | girdi: 60e8c2df8 2026-12-08 15:41:20 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-61 | returns/in2-61/EmbeddedCuePacket.diff | 874 B | 12 satir | sha256=42aba704ed7f6eece8e02f2fea284f33d8962a88b2605d8e07def07267d0112d | girdi: 3fd6a163f 2026-12-08 18:13:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-62 | returns/in2-62/EmbeddedCuePacket.diff | 1165 B | 14 satir | sha256=0a0e1d2c4d702f31bfdf4f8f6bc52a569923bfa059d2ddefd96e2366433bbcd9 | girdi: 5210bd580 2026-12-08 18:45:28 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-63 | returns/in2-63/EmbeddedCuePacket.diff | 1032 B | 21 satir | sha256=b3c01d6f0ed33fb70aa606b7f729d1f458a16457ddb66082e5f29a74d8d5b9b2 | girdi: a22b14d1b 2026-12-08 19:31:14 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-64 | returns/in2-64/EmbeddedCuePacket.diff | 4625 B | 80 satir | sha256=02eafa50c74ae2f96551d233e84727f39421a9d4712fc88201f03397922da05c | girdi: c3d19d6bc 2026-12-08 19:46:49 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-65 | returns/in2-65/EmbeddedCuePacket.diff | 1012 B | 15 satir | sha256=bdf82cac89467a6fc1611b82de5b664269e29b40dc34f7a03513cc499483f4ec | girdi: 13e8fdeb5 2026-12-08 20:16:31 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-66 | returns/in2-66/PROPOSED-FIXES.diff | 1740 B | 31 satir | sha256=e88d0e2d3330ddcbd7b2cd5f77779020152e603159a3673787624fc9e71cb23f | girdi: 6a0613d52 2026-12-08 20:55:47 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-72 | returns/in2-72/SRTParser.diff | 1716 B | 28 satir | sha256=c18cce6415993ebdae2e247f747c65a954ee6a2eef031a36bec7a28fda60c6d9 | girdi: ffdb48957 2026-12-09 00:55:23 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-74 | returns/in2-74/SRTParser.diff | 2304 B | 36 satir | sha256=7b427e5e5983fbdfe3bd049b6c58d3eb54147c8f74b5142ddcbe9f566660afc0 | girdi: 7826fd42d 2026-12-09 01:25:30 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-83 | returns/in2-83/FIXES.diff | 5526 B | 112 satir | sha256=83145fd176447af9e931666179ace8f290c3a8ac2794c295ade90fa03f5d6411 | girdi: a172f1a47 2026-12-09 04:58:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-84 | returns/in2-84/PROPOSED-NOT-APPLIED.diff | 1159 B | 18 satir | sha256=b006625d9abc9326ad6d50f4cb2458ea002511178cf9d5fdd68ac7f7e28d7024 | girdi: a172f1a47 2026-12-09 04:58:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-85 | returns/in2-85/PROPOSED-NOT-APPLIED.diff | 1766 B | 27 satir | sha256=5980b832e78f83d8ca820c165a46c36e7b97424c0ade2c254a86b5184ab3c952 | girdi: a172f1a47 2026-12-09 04:58:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-86 | returns/in2-86/FIXES.diff | 2515 B | 45 satir | sha256=6d1658119d45063f7e59ab5c24553f07ba7cc78256fbb648ef1a655ad378f5aa | girdi: 10cae0f4b 2026-12-09 05:31:27 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-88 | returns/in2-88/PROPOSED-NOT-APPLIED.diff | 2259 B | 35 satir | sha256=4b332b184504fb1bc270e88c60f87c664b8cd99303fdd69dccb3eb9eae798e6e | girdi: 10cae0f4b 2026-12-09 05:31:27 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-89 | returns/in2-89/FIXES.diff | 2259 B | 35 satir | sha256=2d8acda948b249ff34bc86b8b8b795262c87b98c8065777a4c44a3d13ff4c5b3 | girdi: 60e1f2ccb 2026-12-09 06:01:30 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-89 | returns/in2-89/hunks/h1.diff | 1045 B | 18 satir | sha256=5aa10f75b0faf863c38f2872faecac751d3eee239edbc632508acf10e143036e | girdi: 60e1f2ccb 2026-12-09 06:01:30 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-89 | returns/in2-89/hunks/h2.diff | 864 B | 12 satir | sha256=96b42cf72921eb889cf3ac28efa449623bf2edbd5531f6057ead9cb4f20bc659 | girdi: 60e1f2ccb 2026-12-09 06:01:30 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-89 | returns/in2-89/hunks/h3.diff | 609 B | 11 satir | sha256=36d175de58d23dbb3eaa0423fb8b880e0909c6ee7c56747ef8690fc5d4c40ca6 | girdi: 60e1f2ccb 2026-12-09 06:01:30 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-90 | returns/in2-90/STACK.diff | 27868 B | 490 satir | sha256=4264bdcbeb30f6d31d5d4e7b6fd5976e6a8c86bca51d844507699c806602170d | girdi: f0a648c87 2026-12-09 06:38:12 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-91 | returns/in2-91/FIXES.diff | 3592 B | 63 satir | sha256=4651fb13b8e0363678a38e73b062fc88cb3135213ca2d8c9e7dbec8fc411c6b2 | girdi: 60e1f2ccb 2026-12-09 06:01:30 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-91 | returns/in2-91/hunks/h1.diff | 1039 B | 22 satir | sha256=f9ff8e65d2b2f4c85e751bf379dc6893642826b21eaea203c062de2d2617908e | girdi: 60e1f2ccb 2026-12-09 06:01:30 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-94 | returns/in2-94/STACK2.diff | 6560 B | 108 satir | sha256=3d5706c2ea6d1e1d73d0fd0177f11048f44b01a2a9ac5ed133fd32a1bf22508b | girdi: 43bffcbcf 2026-12-09 07:05:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-95 | returns/in2-95/diffs/ass.diff | 504 B | 12 satir | sha256=26b1070223938f00c9282fc3e102b2fd6b1c1a2d2c1f3570cfb8231e46d1fb6f | girdi: 43bffcbcf 2026-12-09 07:05:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-95 | returns/in2-95/diffs/ctl.diff | 964 B | 21 satir | sha256=f564cbad13e610c08d50ba0963f563b92c988e1eb4a96f58ffd1226500426913 | girdi: 43bffcbcf 2026-12-09 07:05:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-95 | returns/in2-95/diffs/plan.diff | 432 B | 12 satir | sha256=dcae3d668b887b0d9d0f36d70b1a4818967822b1e38c13a441142318fc9542a5 | girdi: 43bffcbcf 2026-12-09 07:05:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-95 | returns/in2-95/diffs/srt.diff | 517 B | 12 satir | sha256=5e5df8bba7c9f530fc60a3adfc38a499843012298def4d2c4f05475c3cd8d67d | girdi: 43bffcbcf 2026-12-09 07:05:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-95 | returns/in2-95/diffs/track.diff | 436 B | 12 satir | sha256=a8f00050d347efae5f1ca92c045a519b3a4319572e8f2edfbe990084ee3676b8 | girdi: 43bffcbcf 2026-12-09 07:05:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-95 | returns/in2-95/diffs/vtt-main.swift.diff | 1378 B | 23 satir | sha256=9c98172c70f206903041a5976bf4cd64849706eec0982fe83895f23ddfe09095 | girdi: 43bffcbcf 2026-12-09 07:05:16 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
return in2-97 | returns/in2-97/hunk-NB.diff | 706 B | 11 satir | sha256=be83e9edc099477900359d80ca007578306bf0388ac9d2d36771a124ccff6d7e | girdi: e1afda892 2026-12-09 07:36:24 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
```

## 2026-12-31, after the third pass: one file whose name said text and whose bytes were Swift

The three passes above each read a language list. This one was found by reading the content: a Swift
generator saved under a `.txt` name, which no extension list could see and the classifier saw on its head
bytes. 2,997 B of product source, removed in `01be70a99`.

```
return in2-69 | returns/in2-69/generator-shared.swift.txt | 2997 B | 44 satir | sha256=1f4da2ebadb2ef47c9332b6c4955467b52c9a9885c862f70aa542c7b65ed0d34 | girdi: fcd9c5ac2 2026-12-09 00:26:27 +0300 | icerik ozel kayitta: LANDING-RECORD-private.md
```
