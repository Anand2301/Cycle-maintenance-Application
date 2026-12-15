# Enable Swagger for Local NeonProduction Launch Profile

## Objective
Enable Swagger UI and OpenAPI JSON for the local `NeonProduction` launch profile via an explicit opt-in (`CYCLE_ENABLE_SWAGGER=true`) restricted strictly to loopback listeners, while keeping Swagger disabled in deployed `Production` (including Render) and preserving all JWT, role, `/api/test*` gating, and `DbConnectionFactory` safety controls.
