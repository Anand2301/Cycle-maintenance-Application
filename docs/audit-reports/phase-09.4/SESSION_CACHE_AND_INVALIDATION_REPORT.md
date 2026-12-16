# Phase 09.4 — Session Cache & Invalidation Report

## 1. Architecture (`SessionCacheService`)
- **Storage:** In-memory `Map<string, CacheEntry>` + in-flight `Map<string, InFlightEntry>` (zero PII/tokens persisted to `localStorage`).
- **Scope Key:** `${userId || 'anon'}:${role.toLowerCase()}:${facility || 'default'}` combined with monotonic `generation` counter.
- **Concurrency & Error Safety:**
  - Simultaneous identical GETs share a single `shareReplay(1)` observable.
  - Errors or pre-completion cancellations remove the in-flight entry immediately (`catchError` + `finalize`) so retries succeed.
  - Responses arriving after `clearAll()` or `invalidatePrefix()` check `this.generation === requestGen` before writing to cache, preventing stale cross-session/post-invalidation repopulation.
- **Bounded Search Cache:** `MiscService.searchCustomers(query, limit)` uses `maxEntries: 25` LRU eviction keyed by normalized lowercase query + limit.

## 2. Synchronous Auth Lifecycle Clearing
- `AuthService.clearAuthState()` (called by `logout()` and `handleSessionExpired()`) invokes `this.sessionCache.clearAll()` synchronously before clearing tokens/navigating.
- `AuthService.handleAuthSuccess()` calls `this.sessionCache.setScope(userId, role, facility)` so role/identity changes never read prior-user cache entries.

## 3. Mutation Invalidation Matrix
| Mutation | Invalidated Caches / Dirty Flags |
|---|---|
| `User` create / update / delete | `users:directory`, `users:workload`, `misc:users` |
| `User` `resendActivation` | None (preserves directory & workload caches) |
| `Customer` create / update / delete | `misc:customersSearch`, `misc:customerCycles::{id}`, `dashboard:summary` (dirty) |
| `Cycle` create / update / delete | `misc:customerCycles`, `dashboard:summary` (dirty) |
| `Ticket` create / update / cancel | `users:workload`, `dashboard:summary` (dirty) |
| `Ticket` complete | `users:workload`, `dashboard:summary` (dirty), `serviceHistory` (dirty) |

*Evidence:* All cache behaviors verified in `src/app/services/phase094-optimization.spec.ts` (7/7 specs passing) and live Chrome DevTools navigation.
