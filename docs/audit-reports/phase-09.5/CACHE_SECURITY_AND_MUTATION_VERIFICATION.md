# Phase 09.5 — Cache Security & Mutation Verification

## 1. Scope & Race Condition Hardening (`SessionCacheService`)
- **Scope Key:** `${userId}:${role}:${facility}:${permissionsKey}` + monotonic `generation`.
- **Same-Key Replacement Race Fix:** Added per-entry `InFlightEntry.valid` flag and object-identity check (`this.inFlight.get(fullKey) === entry`) in `catchError` and `finalize`, plus `switchMap` suppression when `!entry.valid || this.generation !== requestGen`.
  - Prevents a stale in-flight request invalidated by `invalidatePrefix()` from overwriting a newer replacement entry's cache or deleting its active `inFlight` slot on `finalize`.
  - Prevents stale post-logout (`clearAll()`) or post-scope-change (`setScope()`) responses from emitting to new-session subscribers.
- **Storage Hygiene:** Zero PII or tokens persisted to `localStorage` or `sessionStorage` (`SessionCacheService` is strictly in-memory).
- **Auth Limitation Disclosed:** `AuthService` currently tracks a single `facility` string (alongside `userId` and `role`), and clears cache synchronously in `clearAuthState()` (`logout` / `handleSessionExpired`). Backend remains the sole authorization authority.

## 2. Verified Vitest Matrix (`phase094-optimization.spec.ts` — 11/11 specs, 91/91 total)
- Concurrent identical GET coalescing (`shareReplay(1)`), error eviction & retry, scope isolation (`userId`, `role`, `facility`, `permissionsKey`).
- Same-key replacement race (`invalidatePrefix` during in-flight request + replacement fetch).
- Logout / `clearAll()` suppressing stale in-flight emission and cache write.
- Bounded search `LRU=25` eviction (`q1` evicted on `q26`).
- Failed mutation (`409` on `createUser`) preserving existing caches; successful `User`/`Customer`/`Cycle`/`Ticket` mutations invalidating only targeted prefixes and dirty flags (`resendActivation` preserves caches).
