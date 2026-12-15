# Implement Anonymous GET Roles Endpoint

## Objective
Implement a read-only `GET /api/roles/public` endpoint returning all role IDs and names (`SELECT Id, Name FROM Roles ORDER BY Name;`) wrapped in `{"success": true, "data": [...]}` without requiring a JWT token in `Development`/`Testing` or when explicitly opted in via `CYCLE_ENABLE_PUBLIC_ROLES=true` (disabled by default on deployed `Production`), while preserving `GET /api/misc/roles` and `POST /api/users` authorization.
