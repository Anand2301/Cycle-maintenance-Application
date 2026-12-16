# Phase 09.4 — Frontend Test & Regression Report

## 1. Automated Test & Build Totals
| Command | Result | Details |
|---|---|---|
| `npx tsc --noEmit` | **PASS** | 0 errors |
| `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` | **PASS (87/87)** | 14 test files passed (80 existing/updated + 7 new in `src/app/services/phase094-optimization.spec.ts`) |
| `npm run build` | **PASS** | 0 errors (`dist/admin-cy`) |
| `dotnet test "Cycle App.sln" --verbosity minimal` (Backend unchanged) | **PASS (103/103)** | 0 failed, 0 skipped, 29s |

## 2. Requirement-to-Test Mapping (`phase094-optimization.spec.ts` & Updated Specs)
| Requirement | Test / Verification |
|---|---|
| Concurrent GET coalescing, error eviction & retry, scope isolation | `SessionCacheService: coalesces concurrent identical GETs, evicts errors for retry, and isolates scopes` |
| Logout / invalidation rejects late in-flight responses | `SessionCacheService: rejects late in-flight response after clearAll (logout)` |
| Bounded customer search (`search` + `limit=50`) & query cache | `MiscService: sends explicit bounded search & limit=50 and caches by query` |
| Paged tickets (`paged=true`, `pageSize=20`, filters) & completion invalidation | `TicketService: sends paged=true, pageSize=20, filters, and invalidates workload + dashboard on complete` |
| Paged cycles (`isActive=false` preserved, `null` omitted) | `CycleService: preserves false isActive and omits null isActive in paged query` |
| `resendActivation` does not invalidate directory/workload | `UserService: resendActivation does not invalidate users/workload caches` |
| Dashboard 2-GET budget, preset summary-only, 90/91-day validation | `ServiceDashboardComponent: issues exactly 2 initial GETs, validates 90/91 custom days, and fetches summary only on preset change` |
| `/bicycles` paged list + lazy non-admin bounded customer search | `bicycles-list.component.spec.ts` (7/7 passed) |
| `/technicians` `GET /api/users` + `GET /api/users/workload` + 03.2C lifecycle guards | `technicians-list.component.spec.ts` (16/16 passed) |

## 3. Security, Lifecycle & Config Hygiene
- Verified Technician role isolation in Chrome DevTools (`p093a_tech1@example.com`): `/services` loaded `43` caller-scoped tickets (vs `150` Admin) and issued `0` calls to `/api/users/workload`.
- Restored `/Users/shyamsv/Desktop/cycle/public/config.json` byte-for-byte (`git diff -- public/config.json` empty); stopped temporary `5288`, `4201`, and `5436` processes.
