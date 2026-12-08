TABLE A: file x method (pass 2 vs pass 1; ID bit-identical; H+n = n extra head samples; DIFF = other; len = pass2 minus pass1 samples)
| file | init_pad | 71 method: prefix, seek 0, raw | 102 method: full+drain, seek 0, s16 | full, no drain, raw | prefix, seek to first pkt pts | full+drain, seek to first pkt pts |
|---|---|---|---|---|---|---|
| s102_aac.m4a | 0 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+0 |
| s102_aac.mkv | 1024 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+1024 |
| s102_ac3.ac3 | 0 | ID | ID | ID | ID | ID |
| s102_ac3.mkv | 256 | H+256 len-1280 | H+256 len+256 | H+256 len+256 | H+256 len-1280 | H+256 len+256 |
| s102_eac3.eac3 | 0 | ID | ID | ID | ID | ID |
| s102_eac3.mkv | 256 | H+256 len-1280 | H+256 len+256 | H+256 len+256 | H+256 len-1280 | H+256 len+256 |
| s102_mp3.mkv | 1105 | H+1105 len-47 | H+1105 len+1105 | H+1105 len+1105 | H+1105 len-47 | H+1105 len+1105 |
| s102_mp3.mp3 | 0 | ID | ID | ID | ID | ID |
| s102_opus.mkv | 312 | H+312 len-648 | H+312 len+312 | H+312 len+312 | H+312 len-648 | H+312 len+312 |
| s102_opus.ogg | 312 | H+312 len-648 | H+312 len+312 | H+312 len+312 | H+312 len-648 | H+312 len+312 |
| s71_aac_m4a.m4a | 0 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+0 |
| s71_aac_mka.mka | 1024 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+1024 |
| s71_ac3.ac3 | 0 | ID | ID | ID | ID | ID |
| s71_ac3.mkv | 0 | ID | ID | ID | ID | ID |
| s71_eac3.eac3 | 0 | ID | ID | ID | ID | ID |
| s71_eac3.mkv | 0 | ID | ID | ID | ID | ID |
| s71_mp3.mkv | 0 | ID | ID | ID | ID | ID |
| s71_mp3.mp3 | 0 | ID | ID | ID | ID | ID |
| s71_opus_mka.mka | 312 | DIFF len-648 | DIFF len-648 | DIFF len-648 | H+312 len-648 | H+312 len+312 |
| s71_opus_ogg.ogg | 312 | H+312 len-648 | H+312 len+312 | H+312 len+312 | H+312 len-648 | H+312 len+312 |
| s71d_aac.mkv | 1024 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+0 | DIFF len+1024 |
| s71d_ac3.mkv | 256 | DIFF len+256 | DIFF len-1280 | DIFF len-1280 | H+256 len+256 | H+256 len+256 |
| s71d_eac3.mkv | 256 | DIFF len+256 | DIFF len-1280 | DIFF len-1280 | H+256 len+256 | H+256 len+256 |
| s71d_mp3.mkv | 1105 | H-47 len-47 | H-47 len-47 | H-47 len-47 | H+1105 len-47 | H+1105 len+1105 |
| s71d_opus.mkv | 312 | DIFF len-648 | DIFF len-648 | DIFF len-648 | H+312 len-648 | H+312 len+312 |
| noise3_ac3.mkv | 256 | H+256 len-1280 | H+256 len+256 | H+256 len+256 | H+256 len-1280 | H+256 len+256 |
| noise3_mp3.mkv | 1105 | H+1105 len-47 | H+1105 len+1105 | H+1105 len+1105 | H+1105 len-47 | H+1105 len+1105 |
| sine6_ac3.mkv | 256 | DIFF len+256 | DIFF len-1280 | DIFF len-1280 | H+256 len+256 | H+256 len+256 |
| sine6_mp3.mkv | 1105 | H-47 len-47 | H-47 len-47 | H-47 len-47 | H+1105 len-47 | H+1105 len+1105 |

TABLE B: one variable at a time, from the 102 method (full+drain, seek 0, s16) toward the 71 method; files with initial_padding > 0
| variant | s102_mp3.mkv | s102_ac3.mkv | s102_opus.mkv | s102_mp3.mp3 | s102_ac3.ac3 |
|---|---|---|---|---|---|
| prefix/zero/raw | H+1105 len-47 | H+256 len-1280 | H+312 len-648 | ID | ID |
| prefix/start_time/raw | H+1105 len-47 | H+256 len-1280 | H+312 len-648 | ID | ID |
| prefix/firstpkt/raw | H+1105 len-47 | H+256 len-1280 | H+312 len-648 | ID | ID |
| full_nodrain/zero/raw | H+1105 len+1105 | H+256 len+256 | H+312 len+312 | ID | ID |
| full_nodrain/start_time/raw | H+1105 len+1105 | H+256 len+256 | H+312 len+312 | ID | ID |
| full_nodrain/firstpkt/raw | H+1105 len+1105 | H+256 len+256 | H+312 len+312 | ID | ID |
| full_drain/zero/raw | H+1105 len+1105 | H+256 len+256 | H+312 len+312 | ID | ID |
| full_drain/start_time/raw | H+1105 len+1105 | H+256 len+256 | H+312 len+312 | ID | ID |
| full_drain/firstpkt/raw | H+1105 len+1105 | H+256 len+256 | H+312 len+312 | ID | ID |
| prefix/zero/fwd/raw | H-47 len-47 | DIFF len-1280 | DIFF len-648 | ID | ID |
| prefix/zero/s16 | H+1105 len-47 | H+256 len-1280 | H+312 len-648 | ID | ID |
| prefix/reopen/raw | ID | ID | ID | ID | ID |
| full_drain/zero/fwd/raw | H-47 len-47 | DIFF len-1280 | DIFF len-648 | ID | ID |
| full_drain/zero/s16 | H+1105 len+1105 | H+256 len+256 | H+312 len+312 | ID | ID |
| full_drain/reopen/raw | ID | ID | ID | ID | ID |
| full_drain/reopen/s16 | ID | ID | ID | ID | ID |
