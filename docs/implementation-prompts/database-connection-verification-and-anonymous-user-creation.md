# Database Connection Verification and Anonymous User Creation

## Objective
1. Identify the active PostgreSQL database connection and verify it with read-only SQL queries.
2. Enable `POST /api/users` to accept anonymous requests in `Development` and `Testing` environments only, while preserving `Admin`-only authorization in `Staging` and `Production` and blocking anonymous assignment of privileged roles (`Admin`).
3. Resolve HTTP 500 caused by missing authentication context (`Guid.Empty` passed to `BeginTransactionWithActorAsync`).
4. Verify via automated tests against the isolated local test database (`cycle_maintenance_test`) and provide token-free cURL / Postman examples.
5. Preserve all security guards (`DbConnectionFactory.ValidateConnectionTarget`) and do not commit or push automatically.
