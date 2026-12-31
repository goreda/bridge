# Product source removed from this tree

The owner's rule of 2026-12-25: product source does not travel in this public repository. Four files that carried it were
removed on 2026-12-31. Each line is the whole record of what was there - the identity stays, the bytes do not, and the
content is in the private record.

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
