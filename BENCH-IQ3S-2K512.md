# IQ3_S 2K/512 — `scripts/bench-iq3s-2k-512.sh`

| Label                                        | Commit       | Date       | Run  | Prefill tok/s | Decode tok/s |     TTFT s |       Wall s |
| -------------------------------------------- | ------------ | ---------- | ---- | ------------: | -----------: | ---------: | -----------: |
| baseline                                     | `0adf182842` | 2026-10-20 | 1    |        153.07 |       36.676 |    13.3799 |       27.313 |
| baseline                                     | `0adf182842` | 2026-10-20 | 2    |        152.95 |       36.244 |    13.3897 |       27.488 |
| **baseline median**                          | `0adf182842` | 2026-10-20 | med  |    **153.01** |   **36.460** |          — |            — |
| baseline warm-up                             | `0adf182842` | 2026-10-20 | warm |        150.71 |       37.433 |          — |            — |
| load speedup + prefix quick fixes            | `252ba6a532` | 2026-11-03 | 1    |       1050.09 |       36.256 |     1.9503 |       16.045 |
| load speedup + prefix quick fixes            | `252ba6a532` | 2026-11-03 | 2    |       1049.15 |       35.470 |     1.9521 |       16.359 |
| **load speedup + prefix quick fixes median** | `252ba6a532` | 2026-11-03 | med  |   **1049.62** |   **35.863** |          — |            — |
| load speedup + prefix quick fixes warm-up    | `252ba6a532` | 2026-11-03 | warm |        436.42 |       37.370 |          — |            — |
| **Δ median**                                 | —            | —          | —    |    **x6.860** |  **−1.64 %** | **x6.860** | **−40.87 %** |
