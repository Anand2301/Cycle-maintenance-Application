# Phase 09.5 — Controlled Browser Performance Report

## 1. Benchmark Methodology & Comparability
- **Baseline:** Backend `b5aae4c` (`127.0.0.1:5289`) + Frontend `186ef06` (`127.0.0.1:4202`), Angular dev server.
- **Candidate:** Backend `640db4f` (`127.0.0.1:5288`) + Frontend `resetpassword` (`be1ea42` + 09.5B/09.5D fixes, `127.0.0.1:4201`), Angular dev server.
- **Dataset:** Identical frozen 09.3A snapshot (`150` non-deleted tickets, `55` cycles, `28` customers, `16` users) in `127.0.0.1:5436`.
- **Instrumentation:** Chrome Headless Shell (`152.0.7977.30`) via CDP (`Network.encodedDataLength` wire bytes + `PerformanceResourceTiming` + route-ready wall-clock timing across `10` comparable iterations per route). Raw sanitized evidence: [browser_benchmark_har.json](file:///Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application/docs/audit-reports/phase-09.5/evidence/browser_benchmark_har.json).

## 2. 10-Iteration Warm SPA Comparison (Baseline vs Candidate)
| Route | Base Reqs | Cand Reqs | Base Wire Bytes | Cand Wire Bytes | Base p50 / p95 (ms) | Cand p50 / p95 (ms) | Cand `NG0100` |
|---|---:|---:|---:|---:|---|---|---:|
| `/` | `6` | **`2`** | `103,199` | **`13,195`** (-87.2%) | `312.9` / `315.7` | `313.5` / `315.0` | `0` |
| `/services` | `7` | **`1`** | `104,147` | **`19,585`** (-81.2%) | `312.0` / `315.6` | `314.9` / `315.4` | `0` |
| `/services/new` | `6` | **`0`** | `7,947` | **`0`** (-100%) | `315.7` / `324.5` | `317.3` / `319.6` | `0` |
| `/customers` | `1` | **`1`** | `3,860` | `6,015` (+55.8% paged envelope) | `313.5` / `314.9` | `313.7` / `315.7` | `0` |
| `/customers/:id` | `2` | **`3`** | `96,604` | **`8,001`** (-91.7%) | `309.8` / `314.6` | `312.8` / `317.1` | `0` *(base 10)* |
| `/bicycles` | `2` | **`1`** | `25,190` | **`7,933`** (-68.5%) | `313.2` / `314.8` | `313.7` / `315.5` | `0` |
| `/bicycles/:id` | `2` | **`2`** | `96,953` | **`4,016`** (-95.9%) | `311.7` / `314.3` | `312.3` / `313.2` | `0` *(base 10)* |
| `/technicians` | `4` | **`0` warm** (`4` cold) | `104,821` | **`0` warm** (`10,148` cold) | `317.8` / `319.4` | `318.4` / `319.8` | `0` |
| `/technicians/:id` | `1` | **`1`** | `96,200` | **`19,606`** (-79.6%) | `310.3` / `314.2` | `312.6` / `314.2` | `0` *(base 10)* |
| `/service-history` | `1` | **`1`** | `242` | `242` | `308.8` / `311.7` | `310.0` / `311.0` | `0` |
| **Total (10 routes)** | **`32`** | **`12`** (**-62.5%**) | **`639,163`** | **`78,593`** (**-87.7%**) | — | — | **`0`** *(base 30)* |

- **Login (`POST /api/auth/login` + initial `/services`):** Reduced from **`8` requests** (Baseline) to **`5` requests** (Candidate).
- **Hard Reloads (Candidate, cold in-memory cache):** `/` = `2` GETs (`13,195 B`), `/services` = `4` GETs (`22,344 B`), `/technicians` = `4` GETs (`10,148 B`), all with `0` `NG0100`.
- **Service Form Dropdown Open:** `1` bounded GET (`/api/misc/customers?search=&limit=50`), `0` `NG0100`.
