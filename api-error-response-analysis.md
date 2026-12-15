# .NET API – Comprehensive Error Response Analysis & Standardisation

## 1. Project Architecture Analysis

- **Framework & Runtime**: `.NET 10.0` (`net10.0`) Web API (`Cycle App/Cycle App/Cycle App.csproj`).
- **Endpoint Framework**: `FastEndpoints` (`8.2.0`) + `FastEndpoints.Swagger` (`8.2.0`).
- **Database Access**: `Dapper` (`2.1.79`) + `Npgsql` (`10.0.3`) connecting to PostgreSQL via `IDbConnectionFactory` / `DbConnectionFactory`.
- **Authentication & Security**: `Microsoft.AspNetCore.Authentication.JwtBearer` (`9.0.11`), `System.IdentityModel.Tokens.Jwt` (`8.22.0`), `Konscious.Security.Cryptography.Argon2` (`1.3.1`).
- **Email & Rate Limiting**: `MailKit` (`5.0.0`) for SMTP password reset emails; ASP.NET Core `AddRateLimiter` (`PasswordResetPolicy`, fixed window 10 requests / 15 minutes per path+IP).
- **Architecture Pattern**: Vertical Slice / Feature-folder architecture under `Features/` (`Authentication`, `Customers`, `Cycles`, `DashBoards`, `DemoRequests`, `Misc`, `Test`, `Tickets`, `Users`), supported by `Data/` and `Services/`.

---

## 2. Existing Error Handling Implementation

Prior to standardisation:
- **No global exception middleware**: Unhandled exceptions bubbled up to ASP.NET Core's default handler (returning empty `500` responses or raw exception output depending on environment).
- **No `UseStatusCodePages`**: Unmatched routes (`404`) and wrong HTTP methods (`405`) returned empty bodies.
- **No JWT Bearer events (`OnChallenge`, `OnForbidden`)**: Missing, invalid, or expired JWTs returned empty `401` / `403` responses with no JSON payload.
- **No Rate Limiter `OnRejected` handler**: `429 Too Many Requests` returned an empty body.
- **Default FastEndpoints error format**: Endpoints calling `AddError(...)` + `Send.ErrorsAsync(statusCode, ct)` and FluentValidation failures returned FastEndpoints' `{ statusCode, message, errors: { ... } }` dictionary rather than a unified envelope.
- **Empty `404` responses**: `DeleteUserEndpoint` and `UpdateUserEndpoint` called `Send.NotFoundAsync(ct)` with no response body.

---

## 3. Identified Error Handling Problems

1. **Inconsistent JSON structures**: Mix of FastEndpoints `errors` dictionary, empty bodies (`401`, `403`, `404`, `405`, `429`), and unhandled exceptions (`500`).
2. **Unhandled PostgreSQL / Npgsql exceptions**: Unique constraint violations (`23505` duplicate email/phone/serial), foreign key violations (`23503`), and invalid formats (`22P02`) crashed with `500` instead of `409 Conflict` or `400 Bad Request`.
3. **Missing field-level validation codes**: FluentValidation errors lacked machine-readable per-field error codes (e.g., `REQUIRED`, `INVALID_EMAIL`).
4. **Missing `traceId`, `timestamp`, and `path`**: Frontend (Angular) and support teams had no correlation ID in error payloads.
5. **Missing validators on update endpoints**: `UpdateUserRequest` and `UpdateTicketRequest` had no FluentValidation validators.
6. **Rethrown/unhandled DB exceptions**: `CreateTicketEndpoint` caught and rethrew exceptions; most other endpoints had no `try/catch` at all.

---

## 4. Endpoint-by-Endpoint Error Handling Inventory

| Endpoint | HTTP Method | Existing Error Handling | Expected Status | Implementation Status |
|---|---|---|---|---|
| `/api/auth/login` | POST | `AddError` + `Send.ErrorsAsync(401)` & FluentValidation | 400, 401, 500 | Implemented |
| `/api/auth/activate` | POST | `AddError` + `Send.ErrorsAsync(400)` & FluentValidation | 400, 500 | Implemented |
| `/api/auth/forgot-password` | POST | `AddError` + `Send.ErrorsAsync(500)` & FluentValidation & 429 | 400, 429, 500 | Implemented |
| `/api/auth/reset-password/{token}` | POST | `AddError` + `Send.ErrorsAsync(400/500)` & FluentValidation & 429 | 400, 429, 500 | Implemented |
| `/api/customers` | POST | FluentValidation only; unhandled DB exceptions | 400, 409, 500 | Implemented (global DB + validation) |
| `/api/cycles` | POST | FluentValidation only; unhandled DB exceptions | 400, 409, 500 | Implemented (global DB + validation) |
| `/api/cycles` | GET | None (unhandled DB exceptions) | 500 | Implemented (global middleware) |
| `/api/cycles/{CycleId}/service-info` | GET | `AddError` + `Send.ErrorsAsync(404)`; empty 401 | 400, 401, 404, 500 | Implemented |
| `/api/dashboard/summary` | GET | `AddError` + `Send.ErrorsAsync(403)`; empty 401 | 401, 403, 500 | Implemented |
| `/api/dashboard/tickets` | GET | `AddError` + `Send.ErrorsAsync(403)`; empty 401 | 401, 403, 500 | Implemented |
| `/api/demo-requests` | POST | FluentValidation only; unhandled DB exceptions | 400, 500 | Implemented (global DB + validation) |
| `/api/demo-requests` | GET | None (unhandled DB exceptions) | 500 | Implemented (global middleware) |
| `/api/misc/customers/{CustomerId}/cycles` | GET | Empty 401; unhandled DB exceptions | 400, 401, 500 | Implemented (global middleware) |
| `/api/misc/customers` | GET | Empty 401; unhandled DB exceptions | 401, 500 | Implemented (global middleware) |
| `/api/misc/cycles` | GET | Empty 401; unhandled DB exceptions | 401, 500 | Implemented (global middleware) |
| `/api/misc/groups` | GET | Empty 401; unhandled DB exceptions | 401, 500 | Implemented (global middleware) |
| `/api/misc/priorities` | GET | Empty 401; unhandled DB exceptions | 401, 500 | Implemented (global middleware) |
| `/api/misc/statuses` | GET | Empty 401; unhandled DB exceptions | 401, 500 | Implemented (global middleware) |
| `/api/misc/users` | GET | Empty 401; unhandled DB exceptions | 401, 500 | Implemented (global middleware) |
| `/api/misc/roles` | GET | Empty 401; unhandled DB exceptions | 401, 500 | Implemented (global middleware) |
| `/api/tickets` | POST | `AddError(400)` + rethrow `throw;` + FluentValidation | 400, 401, 500 | Implemented |
| `/api/tickets/assigned` | GET | Empty 401; unhandled DB exceptions | 401, 500 | Implemented (global middleware) |
| `/api/tickets/{TicketId}` | GET | `AddError(404)`; empty 401 | 400, 401, 404, 500 | Implemented |
| `/api/tickets` | GET | None (unhandled DB exceptions) | 500 | Implemented (global middleware) |
| `/api/tickets/{TicketId}` | PUT | `AddError(404)`; no validator; empty 401 | 400, 401, 404, 500 | Implemented (added validator + 404) |
| `/api/users` | POST | FluentValidation only; unhandled DB exceptions | 400, 409, 500 | Implemented (global DB + validation) |
| `/api/users` | GET | None (unhandled DB exceptions) | 500 | Implemented (global middleware) |
| `/api/users/{id}` | PUT | Empty `Send.NotFoundAsync()`; no validator | 400, 404, 409, 500 | Implemented (added validator + 400/404) |
| `/api/users/{id}` | DELETE | Empty `Send.NotFoundAsync()` | 400, 404, 409, 500 | Implemented (400/404 + FK 409) |
| `/api/test` | GET | None | 405, 500 | Implemented (global middleware) |
| `/api/test/authenticated` | GET | Empty 401 | 401, 500 | Implemented |
| `/api/test/database` | GET | None | 500 | Implemented (global middleware) |
| `/api/test/jwt` | GET | None | 500 | Implemented (global middleware) |
| `/api/test/password-hash` | GET | None | 500 | Implemented (global middleware) |
| `/api/test/password-hash-temp` | GET | None | 500 | Implemented (global middleware) |

---

## 5. Proposed Standard Error JSON Structure

Every non-2xx error response uses the unified `ApiErrorResponse` structure:

```json
{
  "success": false,
  "statusCode": 400,
  "error": {
    "code": "VALIDATION_ERROR",
    "type": "BadRequest",
    "message": "The provided request contains invalid information.",
    "details": [
      {
        "field": "email",
        "code": "INVALID_EMAIL",
        "message": "Please provide a valid email address."
      }
    ]
  },
  "traceId": "00-1d6794b70eca7af9f0b96d8c3eea9aa5-c0dd281ba5d86158-00",
  "timestamp": "2026-12-05T16:29:13.328462Z",
  "path": "/api/auth/login"
}
```

`error.details` is omitted when `null` or empty. `statusCode` in JSON always matches the HTTP response status code.

---

## 6. HTTP Status Code Mapping

| HTTP Status | `error.type` | Representative `error.code` Values | Applicable Scenarios |
|---|---|---|---|
| `400` | `BadRequest` | `VALIDATION_ERROR`, `INVALID_INPUT_FORMAT`, `INVALID_TOKEN`, `TOKEN_ALREADY_USED`, `TOKEN_EXPIRED`, `INVALID_REFERENCE`, `BAD_REQUEST` | FluentValidation failures, malformed JSON/GUIDs, invalid/expired/used activation or reset tokens, invalid FK references on insert/update |
| `401` | `Unauthorized` | `INVALID_CREDENTIALS`, `TOKEN_MISSING`, `INVALID_TOKEN`, `SESSION_EXPIRED`, `UNAUTHORIZED` | Invalid login credentials, missing/malformed/expired JWT |
| `403` | `Forbidden` | `FORBIDDEN` | Authenticated user lacks required role (`Admin`/`Employee`) for dashboard endpoints |
| `404` | `NotFound` | `ROUTE_NOT_FOUND`, `USER_NOT_FOUND`, `CYCLE_NOT_FOUND`, `TICKET_NOT_FOUND`, `NOT_FOUND` | Missing user, cycle, ticket, or unmatched API route |
| `405` | `MethodNotAllowed` | `METHOD_NOT_ALLOWED` | Unsupported HTTP method on an existing route |
| `409` | `Conflict` | `DUPLICATE_EMAIL`, `DUPLICATE_PHONE`, `DUPLICATE_SERIAL_NUMBER`, `RESOURCE_IN_USE`, `CONFLICT` | PostgreSQL unique constraint violations (`23505`) or delete FK restriction (`23503`) |
| `422` | `UnprocessableEntity` | *(Not applicable)* | Not required; existing validation and semantic checks map cleanly to `400` and `409` |
| `429` | `TooManyRequests` | `RATE_LIMIT_EXCEEDED` | `PasswordResetPolicy` rate limit exceeded (with `Retry-After` header) |
| `500` | `InternalServerError` | `INTERNAL_SERVER_ERROR`, `DATABASE_ERROR`, `EMAIL_DELIVERY_FAILED`, `CONFIGURATION_ERROR` | Unhandled exceptions, unexpected DB failures, SMTP failures, missing config |
| `503` | `ServiceUnavailable` | *(Not implemented separately)* | Unexpected DB/downstream outages return safe `500` with full server-side logging |

---

## 7. Files Modified and Their Changes

| File | Change Made | Reason |
|---|---|---|
| `Common/Errors/ApiErrorResponse.cs` | Created standard error DTOs (`ApiErrorResponse`, `ApiErrorBody`, `ApiErrorDetail`) | Single reusable error contract across the API |
| `Common/Errors/ErrorCodes.cs` | Created centralized error code constants | Consistent machine-readable error codes |
| `Common/Errors/ApiErrorFactory.cs` | Created response builder, validation mapper, and JSON writer | Avoids duplicating error construction |
| `Common/Errors/DatabaseExceptionMapper.cs` | Created PostgreSQL/Npgsql exception mapper | Maps `23505`/`23503`/`23502`/`23514`/`22P02` to safe 400/409/500 responses |
| `Common/Errors/EndpointErrorExtensions.cs` | Created `SendErrorAsync` endpoint extensions | Clean, consistent error emission in endpoints |
| `Common/Errors/GlobalExceptionMiddleware.cs` | Created global exception middleware | Catches unhandled exceptions, JSON/HTTP errors, and DB exceptions |
| `Program.cs` | Wired `GlobalExceptionMiddleware`, `UseStatusCodePages`, `JwtBearerEvents`, `OnRejected`, and FastEndpoints `ResponseBuilder` | Standardises pipeline-level 400/401/403/404/405/429/500 errors |
| `Features/Authentication/ActivateAccount/ActivateAccountEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(400)` with `SendErrorAsync` | Standard 400 token error codes & structure |
| `Features/Authentication/ForgotPassword/ForgotPasswordEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(500)` with `DatabaseExceptionMapper` + `SendErrorAsync` | Standard 500 config/DB/email error responses |
| `Features/Authentication/Login/LoginEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(401)` with `SendErrorAsync` | Standard 401 `INVALID_CREDENTIALS` response |
| `Features/Authentication/ResetPassword/ResetPasswordEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(400/500)` with `SendErrorAsync` + `DatabaseExceptionMapper` | Standard 400 token errors & safe DB error handling |
| `Features/Cycles/GetCycleServiceInfo/GetCycleServiceInfoEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(404)` with `SendErrorAsync` | Standard 404 `CYCLE_NOT_FOUND` response |
| `Features/DashBoards/GetSummary/GetDashboardSummaryEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(403)` with `SendErrorAsync` | Standard 403 `FORBIDDEN` response |
| `Features/DashBoards/GetTickets/GetDashboardTicketsEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(403)` with `SendErrorAsync` | Standard 403 `FORBIDDEN` response |
| `Features/Tickets/CreateTicket/CreateTicketEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(400)` with `SendErrorAsync` | Standard 400 `INVALID_REFERENCE` response |
| `Features/Tickets/GetTickets/GetTicketById.cs` | Replaced `AddError`/`Send.ErrorsAsync(404)` with `SendErrorAsync` | Standard 404 `TICKET_NOT_FOUND` response |
| `Features/Tickets/UpdateTicket/UpdateTicketEndpoint.cs` | Replaced `AddError`/`Send.ErrorsAsync(404)` with `SendErrorAsync` | Standard 404 `TICKET_NOT_FOUND` response |
| `Features/Tickets/UpdateTicket/UpdateTicketValidator.cs` | Created FluentValidation validator for `UpdateTicketRequest` | Field-level 400 validation on ticket updates |
| `Features/Users/Deleteuser/DeleteUserEndpoint.cs` | Replaced empty `Send.NotFoundAsync()` with `SendErrorAsync`; added `Guid.Empty` guard | Standard 400/404 responses for user deletion |
| `Features/Users/Updateuser/UpdateUserEndpoint.cs` | Replaced empty `Send.NotFoundAsync()` with `SendErrorAsync`; added `Guid.Empty` guard | Standard 400/404 responses for user updates |
| `Features/Users/Updateuser/UpdateUserValidator.cs` | Created FluentValidation validator for `UpdateUserRequest` | Field-level 400 validation on user updates |

---

## 8. Centralized Error Handling Architecture

1. **Middleware Layer (`GlobalExceptionMiddleware`)**: Registered immediately after `UseCors("Frontend")` so CORS headers are preserved on all error responses. Logs full exception details with `TraceId`, `Method`, and `Path`, and emits `ApiErrorResponse`.
2. **Status Code Layer (`UseStatusCodePages`)**: Converts any bare `404`, `405`, `401`, `403`, or `4xx/5xx` status codes without bodies into `ApiErrorResponse`.
3. **FastEndpoints Layer (`c.Errors.ResponseBuilder`)**: Routes all FluentValidation and serializer/binding errors through `ApiErrorFactory.FromValidationFailures`.
4. **Endpoint Layer (`EndpointErrorExtensions.SendErrorAsync`)**: Allows endpoints to return domain-specific `code`, `message`, and `details` in one call.

---

## 9. Validation Error Handling

`ApiErrorFactory.FromValidationFailures` maps FluentValidation `ValidationFailure` items to camelCase `field` names and standardized detail codes (`REQUIRED`, `INVALID_EMAIL`, `MIN_LENGTH_NOT_MET`, `MAX_LENGTH_EXCEEDED`, `INVALID_LENGTH`, `INVALID_FORMAT`, `VALIDATION_FAILED`), returning HTTP `400` with `error.code = "VALIDATION_ERROR"`.

---

## 10. Authentication and Authorization Error Handling

- **JWT Bearer `OnChallenge`**: Distinguishes `SecurityTokenExpiredException` (`SESSION_EXPIRED`), other token validation failures (`INVALID_TOKEN`), and missing `Authorization` header (`TOKEN_MISSING`), returning HTTP `401` with `ApiErrorResponse`.
- **JWT Bearer `OnForbidden` & Dashboard Role Checks**: Returns HTTP `403` with `error.code = "FORBIDDEN"`.
- **Login**: Returns HTTP `401` with `error.code = "INVALID_CREDENTIALS"` and generic message `"Invalid login credentials."` without revealing whether the email/phone exists or the account is inactive.

---

## 11. Database Error Handling

`DatabaseExceptionMapper` translates `PostgresException` SQL states:
- `23505` (UniqueViolation) → `409 Conflict` (`DUPLICATE_EMAIL`, `DUPLICATE_PHONE`, `DUPLICATE_SERIAL_NUMBER`, or `CONFLICT`).
- `23503` (ForeignKeyViolation) → `409 Conflict` (`RESOURCE_IN_USE`) when deleting a referenced record, or `400 Bad Request` (`INVALID_REFERENCE`) when inserting/updating with non-existent foreign keys.
- `23502` / `23514` / `22P02` → `400 Bad Request`.
- Other `NpgsqlException` / `TimeoutException` → `500 Internal Server Error` (`DATABASE_ERROR`) with no SQL, connection string, or constraint names exposed.

---

## 12. Security and Information Disclosure Review

- **No secrets or credentials**: Passwords, JWT secrets, SMTP credentials, and connection strings are never included in error payloads.
- **No stack traces or SQL**: `GlobalExceptionMiddleware` and `DatabaseExceptionMapper` return fixed, safe client-facing messages while logging full exception details server-side with `TraceId`.
- **No user enumeration**: `LoginEndpoint` returns a uniform `401 INVALID_CREDENTIALS` response; `ForgotPasswordEndpoint` continues to return `200 OK` with its generic message when an email is not found or inactive.

---

## 13. Testing Results

- **Build**: `NUGET_PACKAGES=/Users/shyamsv/.nuget/packages dotnet build --no-restore "./Cycle App/Cycle App.sln"` succeeded with `0 Error(s)` and `11 Warning(s)` (pre-existing `CS0108` warnings on nested `Response` classes).
- **Automated Test Suite**: No `.csproj` test project exists in the repository; verification was performed via live HTTP requests against the running API (`http://127.0.0.1:5099`).
- **Live HTTP Verification (11 scenarios executed, all passed)**:
  - `GET /api/test` → `200 OK` (`"cycle application is working"`)
  - `GET /api/test/authenticated` (no token) → `401` (`TOKEN_MISSING`)
  - `GET /api/test/authenticated` (invalid token) → `401` (`INVALID_TOKEN`)
  - `GET /api/test/jwt` + `GET /api/test/authenticated` (valid JWT) → `200 OK` (exact original JSON structure)
  - `GET /api/dashboard/summary` (valid JWT without role claim) → `403` (`FORBIDDEN`)
  - `POST /api/auth/login` (empty `{}`) → `400` (`VALIDATION_ERROR` with `details` for `login` and `password`)
  - `POST /api/auth/login` (malformed JSON `{bad`) → `400` (`VALIDATION_ERROR` with `serializerErrors` detail)
  - `GET /api/nonexistent` → `404` (`ROUTE_NOT_FOUND`)
  - `DELETE /api/test` → `405` (`METHOD_NOT_ALLOWED`)
  - `POST /api/auth/reset-password/badtoken` → `400` (`INVALID_TOKEN` with `token` detail)
  - `DELETE /api/users/00000000-0000-0000-0000-000000000000` → `400` (`INVALID_INPUT_FORMAT` with `id` detail)

---

## 14. Successful Response Regression Verification

- Verified `GET /api/test` and `GET /api/test/authenticated` returned their exact original `200 OK` payloads untouched.
- Confirmed by code inspection that no `Send.OkAsync` or `Send.NoContentAsync` payload, DTO property name, property type, or HTTP 2xx status code was modified in any endpoint.

---

## 15. Remaining Issues and Recommendations

1. **Requires further verification (live DB error paths)**: `409 Conflict` (`DUPLICATE_EMAIL`, `DUPLICATE_PHONE`, `DUPLICATE_SERIAL_NUMBER`, `RESOURCE_IN_USE`), `429 RATE_LIMIT_EXCEEDED`, and `500 DATABASE_ERROR` were not executed against the remote Neon PostgreSQL database during local verification to avoid mutating production/shared data.
2. **Pre-existing architecture observations (out of scope, not modified)**:
   - `JwtService.GenerateToken` does not emit a `ClaimTypes.Role` claim, which causes role-based endpoints (`GetDashboardSummaryEndpoint`, `GetDashboardTicketsEndpoint`) to return `403` for tokens generated by `LoginEndpoint` / `JwtTestEndpoint`.
   - Several endpoints (`CreateCustomer`, `CreateCycle`, `CreateUser`, `UpdateUser`, `DeleteUser`, `GetUsers`, `GetTickets`, `BookDemo`, `GetDemoRequests`) still have `AllowAnonymous()` marked as temporary for development.
   - `DeleteUserEndpoint` executes three `DELETE` statements without a database transaction.
   - An automated integration test project (`WebApplicationFactory<Program>`) is recommended for CI regression testing.
