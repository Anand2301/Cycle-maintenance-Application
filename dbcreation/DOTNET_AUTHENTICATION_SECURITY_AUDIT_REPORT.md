# .NET Backend – Authentication, Password Reset & Endpoint Security Audit Report

**Project:** `Cycle App` (`.NET 10.0` / `FastEndpoints 8.2.0` / `Dapper 2.1.79` / `Npgsql 10.0.3`)  
**Repository Path:** `/Users/shyamsv/Desktop/c-api/Cycle App`  
**Audit Type:** Read-Only Static Code & Configuration Analysis  
**Audit Date:** 2026-11-18  

> **Scope & Confidentiality Note:** This investigation is strictly read-only. No source code, project files, database schemas, or configurations were modified, and no external network requests or emails were triggered. Sensitive credentials discovered in tracked configuration files (`appsettings.json`) have been **redacted** in this report.

---

## 1. Executive Summary

A complete read-only security and architectural audit of all **79 C# source files**, **33 FastEndpoints HTTP endpoints**, project dependencies, and configuration files in the `Cycle App` .NET backend revealed the following headline findings:

1. **Password Reset via Email Does Not Exist — But Is Highly Feasible:**  
   There are **no** forgot-password, reset-password, change-password, email-verification, or email-sending implementations anywhere in the codebase. However, the existing `UserTokens` database table (which already stores SHA-256 hashed tokens typed via a `TokenType` column with `ExpiresAt` and `UsedAt`), the `Argon2PasswordHasher` (`IPasswordHasher`), and the `AccountActivationService` pattern provide a strong reusable foundation. Adding password reset primarily requires introducing an email provider (SMTP/MailKit or an API provider such as SendGrid/Resend/SES), two new endpoints, rate limiting, and token-lifecycle hardening.
2. **`ActivateAccount` Is an Incomplete Account-Activation / Password-Set Flow — Not Password Reset:**  
   `Features/Authentication/ActivateAccount/` (`POST /api/auth/activate`) consumes a 24-hour single-use `AccountActivation` token from `UserTokens`, sets `Users.PasswordHash` (using Argon2id), and sets `Users.IsActive = TRUE`. However, it sends **no email** (`CreateUserEndpoint` prints the raw token to `Console.WriteLine`), and a logic bug in `CreateUserEndpoint.cs:77` already creates users with `IsActive = TRUE` and a hashed password—rendering activation bypassed at creation time while leaving an active 24-hour token logged to stdout.
3. **Critical Endpoint & Authentication Vulnerabilities Present:**  
   - **Unauthenticated JWT Forgery / Auth Bypass (CRITICAL):** `GET /api/test/jwt` (`Features/Test/jwt/JwtTestEndpoint.cs:15-34`) has `AllowAnonymous()` and mints a real, valid, 10-hour production-signed JWT for a hardcoded user account.
   - **Unauthenticated Administrative & PII Endpoints (CRITICAL):** **17 of 33 endpoints** declare `AllowAnonymous()`, including **all four User CRUD endpoints** (`POST/GET/PUT/DELETE /api/users`), `GET /api/tickets`, `GET /api/cycles`, `POST /api/cycles`, `POST /api/customers`, and `GET /api/demo-requests`.
   - **Broken Role-Based Authorization Across the Entire API (CRITICAL):** `JwtService.GenerateToken` (`Services/Authentication/JwtService.cs:26-54`) never emits a `Role` claim in the JWT, causing `CurrentUserService.Role` to always return `null`. As a result, `/api/dashboard/summary` and `/api/dashboard/tickets` **always return HTTP 403 Forbidden** (even for Admins/Employees), while `/api/cycles/{CycleId}/service-info` fails to restrict `Customer` users (leaking `CurrentService` data) and fails to return `PreviousServices` to `Admin` users.
   - **Hardcoded Production Secrets in Source Control (CRITICAL):** `appsettings.json` contains a live database connection string with embedded credentials and the production HS256 JWT signing secret.
4. **JWT Expiration Works Statically, With a Hardcoding Drift Risk and 5-Minute Default ClockSkew:**  
   `appsettings.json:12` configures `"ExpirationMinutes": 600` (**10 hours**). `JwtService.cs:49-50` calculates the JWT `exp` claim using `DateTime.UtcNow.AddMinutes(_jwtSettings.ExpirationMinutes)`, and `Program.cs:72` enforces `ValidateLifetime = true`. However, `LoginEndpoint.cs:129` **hardcodes** `DateTime.UtcNow.AddMinutes(600)` instead of reading `JwtSettings`, `ClockSkew` is left at the ASP.NET Core default of **5 minutes** (effective lifetime: **605 minutes**), and there is **no refresh-token or JWT revocation mechanism**.

---

## 2. Existing Authentication Architecture

### 2.1 Technology Stack & Dependencies

Verified from `Cycle App/Cycle App/Cycle App.csproj` (lines 1–21):

| Component | Package / Version | Purpose |
|---|---|---|
| Runtime | `.NET 10.0` (`net10.0`) | Web API host (`Microsoft.NET.Sdk.Web`) |
| Endpoint Framework | `FastEndpoints` `8.2.0` + `FastEndpoints.Swagger` `8.2.0` | Vertical-slice REPR endpoints & OpenAPI/Swagger |
| Data Access | `Dapper` `2.1.79` + `Npgsql` `10.0.3` | Raw SQL queries against PostgreSQL (no EF Core, no migrations in repo) |
| Password Hashing | `Konscious.Security.Cryptography.Argon2` `1.3.1` | Argon2id password hashing & verification |
| JWT Handling | `Microsoft.AspNetCore.Authentication.JwtBearer` `9.0.11` + `System.IdentityModel.Tokens.Jwt` `8.22.0` | JWT Bearer middleware & HS256 token generation |

### 2.2 Startup Pipeline & Dependency Injection

Verified from `Cycle App/Cycle App/Program.cs` (lines 11–116):

- **DI Registrations (`Program.cs:14-27`):**
  - `AddFastEndpoints().SwaggerDocument()` (L14–16) — registers FastEndpoints (which internally registers `IHttpContextAccessor`).
  - `AddSingleton<IDbConnectionFactory, DbConnectionFactory>()` (L19) — opens `NpgsqlConnection` using `ConnectionStrings:DefaultConnection` (`Data/DbConnectionFactory.cs:5-17`).
  - `AddScoped<IWhatsAppService, WhatsAppService>()` (L22) — URL builder for `https://wa.me/...` (`Services/WhatsApp/WhatsAppService.cs:5-12`).
  - `AddScoped<IPasswordHasher, Argon2PasswordHasher>()` (L23).
  - `AddScoped<IAccountActivationService, AccountActivationService>()` (L24).
  - `AddScoped<IJwtService, JwtService>()` (L25).
  - `AddScoped<ICurrentUserService, CurrentUserService>()` (L26).
- **JWT Configuration Binding & Fail-Fast Validation (`Program.cs:30-56`):**
  - Binds `appsettings.json` section `"Jwt"` to `IOptions<JwtSettings>` (`Services/Authentication/JwtSettings.cs:3-12`).
  - Validates at startup that `Jwt` section exists, `Secret` is non-empty and `>= 32` UTF-8 bytes, and `Issuer` & `Audience` are non-empty.
  - Note: Does **not** validate `ExpirationMinutes > 0`.
  - Logs `JWT Secret loaded` and `JWT Secret length` to stdout (`Program.cs:83-87`).
- **Authentication & Authorization Services (`Program.cs:59-89`):**
  - Registers `AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(...)` with symmetric HS256 signing key validation (`Program.cs:59-79`).
  - Registers `AddAuthorization()` with **no custom policies, roles, or fallback policy** (`Program.cs:89`).
- **CORS (`Program.cs:92-104`):**
  - Policy `"Frontend"` allows origins `http://localhost:4200` and `https://freewheeldashboard.netlify.app` with `AllowAnyHeader()` and `AllowAnyMethod()`.
- **HTTP Middleware Order (`Program.cs:109-115`):**
  1. `app.UseCors("Frontend")` (L109)
  2. `app.UseAuthentication()` (L110)
  3. `app.UseAuthorization()` (L111)
  4. `app.UseFastEndpoints()` (L113)
  5. `app.UseSwaggerGen()` (L114 — unconditionally enabled in all environments, including Production)
  - **Missing middleware:** No `UseHttpsRedirection()`, no `UseHsts()`, no `UseRateLimiter()`, no global exception handler / security headers middleware.

### 2.3 Component Interaction Flow

```mermaid
flowchart LR
    Client["Client (Angular / HTTP)"]
    CORS["CORS Middleware"]
    JWTMW["JwtBearer Auth Middleware\n(Program.cs:59-79)"]
    AuthzMW["Authorization Middleware\n(Program.cs:111)"]
    FE["FastEndpoints Router\n(Default: Require Auth unless AllowAnonymous)"]
    LoginEP["LoginEndpoint\nPOST /api/auth/login"]
    ActivateEP["ActivateAccountEndpoint\nPOST /api/auth/activate"]
    ProtectedEP["Protected Endpoints\n(Tickets, Misc, Dashboard, etc.)"]
    Argon2["Argon2PasswordHasher\n(IPasswordHasher)"]
    JwtSvc["JwtService\n(IJwtService)"]
    ActSvc["AccountActivationService\n(IAccountActivationService)"]
    CurrUser["CurrentUserService\n(ICurrentUserService)"]
    DB[("PostgreSQL (Neon)\nUsers, UserRoles, Roles,\nUserGroups, Groups, UserTokens")]

    Client --> CORS --> JWTMW --> AuthzMW --> FE
    FE -->|AllowAnonymous| LoginEP
    FE -->|AllowAnonymous| ActivateEP
    FE -->|Requires valid JWT| ProtectedEP
    LoginEP --> Argon2
    LoginEP --> JwtSvc
    LoginEP --> DB
    ActivateEP --> Argon2
    ActivateEP --> DB
    ProtectedEP --> CurrUser
    ProtectedEP --> DB
    ActSvc --> DB
```

### 2.4 Database Schema (Inferred from SQL Queries)

> **Confirmed Gap:** There are **no Entity Framework Core models, DbContext classes, SQL migration scripts, or schema DDL files** anywhere in the repository. All table and column references below are confirmed strictly from Dapper SQL queries in the C# source files.

| Table | Columns Referenced in Code | Where Referenced |
|---|---|---|
| `Users` | `Id`, `FirstName`, `LastName`, `Email`, `PhoneNumber`, `PasswordHash`, `IsActive`, `CreatedAt`, `UpdatedAt` | `LoginEndpoint.cs:38-49`, `CreateUserEndpoint.cs:60-87`, `ActivateAccountEndpoint.cs:105-111`, `GetUserEndpoint.cs:43-54`, `UpdateUserEndpoint.cs:56-73`, `DeleteUserEndpoint.cs:50-53` |
| `UserTokens` | `Id`, `UserId`, `TokenHash`, `TokenType`, `ExpiresAt`, `UsedAt` | `AccountActivationService.cs:31-46`, `ActivateAccountEndpoint.cs:57-66, 113-115` |
| `Roles` | `Id`, `Name`, `Description`, `IsActive` | `LoginEndpoint.cs:86-96`, `GetRolesEndpoint.cs:26-34`, `GetUserEndpoint.cs:62-72` |
| `UserRoles` | `Id`, `UserId`, `RoleId`, `CreatedAt` | `LoginEndpoint.cs:86-96`, `CreateUserEndpoint.cs:103-118`, `UpdateUserEndpoint.cs:98-124`, `DeleteUserEndpoint.cs:40-43` |
| `Groups` | `Id`, `Name`, `Description`, `IsActive` | `LoginEndpoint.cs:107-117`, `GetGroupsEndpoint.cs:26-34` |
| `UserGroups` | `Id`, `UserId`, `GroupId`, `CreatedAt` | `LoginEndpoint.cs:107-117`, `CreateUserEndpoint.cs:138-153`, `UpdateUserEndpoint.cs:139-165`, `DeleteUserEndpoint.cs:45-48` |
| `Customers`, `Cycles`, `Tickets`, `Statuses`, `Priorities`, `DemoRequests` | Domain tables (`Cycles.QrToken` noted in `CreateCycleEndpoint.cs:49` & `GetCyclesEndpoint.cs:38`) | Feature endpoints under `Features/` |

### 2.5 Token Types in the System

| Token Type | Status | Format / Storage | Purpose & Validation |
|---|---|---|---|
| **Login Access Token (JWT)** | **Exists** | Signed HS256 JWT (`sub`, `email`, `name`, `exp`, `iss`, `aud`); stateless (not stored in DB) | Authenticates API requests via `Authorization: Bearer <token>`. Validated by ASP.NET Core `JwtBearer` middleware (`Program.cs:59-79`). |
| **Account Activation Token** | **Exists** | 32 random bytes Base64-encoded; SHA-256 hash stored in `UserTokens` with `TokenType = 'AccountActivation'`, 24h TTL, `UsedAt` column | Consumed by `POST /api/auth/activate` to set password and set `IsActive = TRUE`. Validated via SHA-256 hash lookup in `UserTokens` (`ActivateAccountEndpoint.cs:38-98`). |
| **Cycle QR Token (`QrToken`)** | **Exists (Domain Data)** | Stored on `Cycles` table (`CreateCycleEndpoint.cs:49`, `GetCyclesEndpoint.cs:38`); likely DB-generated default | Non-auth domain identifier for bicycles; exposed publicly by `GET /api/cycles`. |
| **Password Reset Token** | **Missing** | None | Not implemented. Could reuse `UserTokens` with `TokenType = 'PasswordReset'`. |
| **Email Verification Token** | **Missing** | None | Not implemented. |
| **Refresh Token** | **Missing** | None | Not implemented. |

---

## 3. Password Reset – Existing Functionality

### 3.1 Solution-Wide Keyword Search Results

A case-insensitive search across all files in `/Users/shyamsv/Desktop/c-api/Cycle App` (excluding `bin/` and `obj/`) for every required term produced the following confirmed results:

| Search Term | Matches Found? | Exact Locations & Context |
|---|---|---|
| `ForgotPassword` | **No** | 0 matches |
| `ResetPassword` | **No** | 0 matches |
| `ChangePassword` | **No** | 0 matches |
| `UpdatePassword` | **No** | 0 matches |
| `PasswordReset` | **No** | 0 matches |
| `ResetToken` | **No** | 0 matches |
| `PasswordRecovery` | **No** | 0 matches |
| `EmailVerification` | **No** | 0 matches |
| `SendEmail` | **No** | 0 matches |
| `EmailService` | **No** | 0 matches |
| `SMTP` | **No** | 0 matches |
| `MailKit` | **No** | 0 matches |
| `SendGrid` | **No** | 0 matches |
| `VerificationToken` | **No** | 0 matches |
| `PasswordHasher` | **Yes** | `Services/Authentication/IPasswordHasher.cs:3`, `Services/Authentication/Argon2PasswordHasher.cs:7`, `Program.cs:23`, `LoginEndpoint.cs:12,17,21,76`, `ActivateAccountEndpoint.cs:14,18,21,102`, `CreateUserEndpoint.cs:13,18,22,57`, `Features/Test/PasswordHash/PasswordHashTestEndpoint.cs:9,27,30,35`, `Features/Authentication/Temp.cs:9,27` |

### 3.2 Direct Answers to Investigation Questions

| # | Question | Answer | Confirmed Evidence (File, Class, Method, Lines) |
|---|---|---|---|
| 1 | Is there an existing Forgot Password endpoint? | **No** | Only 3 endpoints exist under `Features/Authentication/`: `LoginEndpoint` (`POST /api/auth/login`), `ActivateAccountEndpoint` (`POST /api/auth/activate`), and `Temp.cs` (`GET /api/test/password-hash-temp`). |
| 2 | Is there an existing Reset Password endpoint? | **No** | None exists. `UpdateUserEndpoint` (`PUT /api/users/{id}`, `UpdateUserEndpoint.cs:56-73`) does not update `PasswordHash`. Only `CreateUserEndpoint.cs:57` and `ActivateAccountEndpoint.cs:102` write `PasswordHash`. |
| 3 | Can the application send emails? | **No** | No `System.Net.Mail`, `MailKit`, `SendGrid`, `HttpClient` email provider calls, or email templates exist anywhere in the solution (`Cycle App.csproj:11-19`, `Services/`). |
| 4 | Is an SMTP or third-party email provider already configured? | **No** | `appsettings.json` (L1–21) and `appsettings.Development.json` (L1–8) contain only `ConnectionStrings`, `WhatsApp`, `Jwt`, `Logging`, and `AllowedHosts`. No `appsettings.Production.json` exists. |
| 5 | Is there an existing email service that can be reused? | **No** | `Services/` contains only `Services/Authentication/` and `Services/WhatsApp/WhatsAppService.cs` (which only builds a `https://wa.me/` link string and performs no outbound messaging). |
| 6 | Is there an existing token-generation mechanism? | **Yes** | `AccountActivationService.CreateActivationTokenAsync` (`Services/Authentication/AccountActivationService.cs:18-59`) generates 32 cryptographically secure random bytes via `RandomNumberGenerator.GetBytes(32)` (L22) and hashes them with `SHA256.HashData` (L27). `JwtService.GenerateToken` (`Services/Authentication/JwtService.cs:26-54`) generates HS256 JWTs. |
| 7 | Is there an existing email verification mechanism? | **No** | No `EmailVerified` / `EmailConfirmed` column or email verification endpoint/service exists. `AccountActivation` is tied to account activation/initial password setup, not email ownership verification, and sends no email. |
| 8 | Does the project store temporary tokens in the database? | **Yes** | `UserTokens` table stores `UserId`, `TokenHash`, `TokenType`, `ExpiresAt`, and `UsedAt` (`AccountActivationService.cs:31-56`, `ActivateAccountEndpoint.cs:57-66, 113-115`). |
| 9 | Does the project support token expiration? | **Yes** | `AccountActivationService.cs:55` sets `ExpiresAt = DateTime.UtcNow.AddHours(24)` and `ActivateAccountEndpoint.cs:93` checks `if (tokenRecord.ExpiresAt <= DateTime.UtcNow)`. JWT expiration is handled via `JwtService.cs:49-50` and `Program.cs:72`. |
| 10 | Is there an existing mechanism to invalidate or consume tokens after use? | **Yes (Partial for `UserTokens`; No for JWT)** | `ActivateAccountEndpoint.cs:85` checks `if (tokenRecord.UsedAt.HasValue)` and `ActivateAccountEndpoint.cs:113-115` marks `UPDATE UserTokens SET UsedAt = NOW() WHERE Id = @TokenId`. However, this update is non-atomic (missing `AND UsedAt IS NULL`) and there is no mechanism to invalidate previously issued unused tokens for the same user or active JWTs. |

---

## 4. Password Reset – Implementation Feasibility

### 4.1 Overall Feasibility Verdict

**Feasibility: HIGH (Straightforward to implement within the existing architecture, with external email infrastructure as the main net-new addition).**

The current vertical-slice FastEndpoints + Dapper + PostgreSQL architecture already includes:
- A polymorphic `UserTokens` table with `TokenType`, `TokenHash`, `ExpiresAt`, and `UsedAt`.
- A production-grade Argon2id password hasher (`IPasswordHasher` / `Argon2PasswordHasher`).
- FluentValidation integrated via FastEndpoints (`Validator<TRequest>`).
- Standard `System.Security.Cryptography.RandomNumberGenerator` and `SHA256` patterns.

**What is missing and must be introduced:**
1. **Outbound Email Delivery (`IEmailService`):** Add an email provider (e.g., `MailKit` for SMTP, or an HTTP transactional email provider SDK such as SendGrid / Postmark / Resend / Amazon SES) plus strongly typed `EmailSettings` (loaded from environment variables / secret store, **not** committed to `appsettings.json`), and a configurable `FrontendBaseUrl` for building reset links.
2. **Two New Public Endpoints (under `Features/Authentication/`):**
   - `POST /api/auth/forgot-password` (`AllowAnonymous()`, rate-limited)
   - `POST /api/auth/reset-password` (`AllowAnonymous()`, rate-limited)
3. **Rate Limiting Middleware:** ASP.NET Core built-in `AddRateLimiter` / `UseRateLimiter` (available natively in `.NET 10.0`, zero extra NuGet packages required).
4. **Optional Session/JWT Invalidation Mechanism:** Because JWTs are currently stateless with a 10-hour lifetime, invalidating existing sessions on password reset requires either a `SecurityStamp` / `PasswordChangedAt` column check or a token revocation mechanism (see Section 11).

### 4.2 Feasibility Mapping Against the 15-Step Workflow

| Step | Workflow Requirement | Current Architecture Readiness |
|---|---|---|
| 1–2 | User enters email; frontend calls Forgot Password API | **Ready** — CORS already whitelists `http://localhost:4200` and `https://freewheeldashboard.netlify.app` (`Program.cs:96-100`). Needs new `POST /api/auth/forgot-password` endpoint + FluentValidation validator. |
| 3 | Backend verifies whether account exists | **Ready** — Dapper query on `Users` (`WHERE LOWER(Email) = LOWER(@Email) AND IsActive = TRUE`). Must always return a generic `200 OK` response regardless of account existence to prevent email enumeration. |
| 4 | Generate cryptographically secure, random, single-use reset token | **Ready** — Use `RandomNumberGenerator.GetBytes(32)` (256-bit entropy) as in `AccountActivationService.cs:22`, but encode with **Base64Url** (`System.Buffers.Text.Base64Url.EncodeToString` in .NET 9/10) instead of standard Base64 so `+`, `/`, `=` do not break URLs. |
| 5 | Store securely hashed token with expiration time | **Ready (Reusable Table)** — Reuse `UserTokens` with `TokenType = 'PasswordReset'`, `TokenHash = SHA-256(tokenBytes)`, and short TTL (recommended **15–30 minutes**, not 24 hours). Also invalidate any prior unused `PasswordReset` tokens for that `UserId` (`UPDATE UserTokens SET UsedAt = NOW() WHERE UserId = @UserId AND TokenType = 'PasswordReset' AND UsedAt IS NULL`). |
| 6 | Send password-reset link to registered email | **Net-New Component Required** — No email service or SMTP/API provider exists today. Requires `IEmailService` implementation + secrets config + `FrontendBaseUrl`. |
| 7–10 | User opens link; frontend form submits token & new password | **Ready** — Needs new `POST /api/auth/reset-password` endpoint + `ResetPasswordValidator` (confirm password match, password strength/length rules). |
| 11 | Backend validates token and expiration | **Ready** — Decode Base64Url token, compute SHA-256 hash, query `UserTokens WHERE TokenHash = @TokenHash AND TokenType = 'PasswordReset' AND UsedAt IS NULL AND ExpiresAt > NOW() AT TIME ZONE 'UTC'`. |
| 12 | Update password using existing password hasher | **Directly Reusable** — Call `IPasswordHasher.HashPassword(req.NewPassword)` (`Argon2PasswordHasher.cs:18-38`). |
| 13 | Invalidate the reset token | **Ready (Harden Atomicity)** — Execute inside an explicit `NpgsqlTransaction` using an atomic update: `UPDATE UserTokens SET UsedAt = @UtcNow WHERE Id = @TokenId AND UsedAt IS NULL`, verifying `rowsAffected == 1` before committing `UPDATE Users SET PasswordHash = @PasswordHash, UpdatedAt = @UtcNow WHERE Id = @UserId`. |
| 14 | Invalidate existing sessions / refresh tokens | **Architectural Gap** — No refresh tokens exist, and JWTs are stateless (`JwtService.cs:26-54`) with a 10-hour lifetime. To support post-reset session invalidation, add a `PasswordChangedAt` or `SecurityStamp` claim/column checked on authenticated requests (or shorten access token TTL + adopt refresh tokens). |
| 15 | Return confirmation to user | **Ready** — Return `200 OK` JSON response via FastEndpoints `Send.OkAsync(...)`, and optionally send a "Your password was changed" security alert email. |

### 4.3 Reuse Assessment of `Argon2PasswordHasher`

Verified from `Services/Authentication/Argon2PasswordHasher.cs` (lines 7–94):
- **Algorithm:** `Argon2id` via `Konscious.Security.Cryptography.Argon2` (`1.3.1`).
- **Parameters:** `SaltSize = 16` bytes (CSPRNG via `RandomNumberGenerator.GetBytes`), `HashSize = 32` bytes, `MemorySize = 65536` (64 MiB), `Iterations = 3`, `DegreeOfParallelism = 4`.
- **Storage Format:** Self-describing string `argon2id$v=1$m=65536$t=3$p=4$<base64Salt>$<base64Hash>` (L29–37).
- **Verification:** Uses `CryptographicOperations.FixedTimeEquals` (L67–69) for constant-time comparison.
- **Verdict:** **Yes — `Argon2PasswordHasher` (`IPasswordHasher`) is cryptographically strong, OWASP-aligned, and should be directly reused without modification for password reset.** (Minor future note: `DeriveHash` does not dispose `Argon2id` with `using`, which can be improved later to zero unmanaged/managed buffers promptly, and `VerifyPassword` assumes `passwordHash` is non-null—callers already guard or should guard against null).

### 4.4 Security Considerations & Recommendations for Password Reset

1. **Cryptographically Secure Token Generation:** Use 32 bytes (256 bits) from `RandomNumberGenerator.GetBytes(32)` encoded with URL-safe `Base64Url` (never `Guid.NewGuid()`, `Random`, or predictable values).
2. **Hashed Token Storage:** Store only `SHA-256(tokenBytes)` in `UserTokens.TokenHash` (matching `AccountActivationService.cs:26-27`). Never store or log plaintext reset tokens (unlike `CreateUserEndpoint.cs:184-185`, which logs raw activation tokens to console!).
3. **Single-Use & Atomic Consumption:** Enforce atomicity inside a DB transaction using `UPDATE UserTokens SET UsedAt = @Now WHERE Id = @Id AND UsedAt IS NULL` and abort if `affectedRows != 1`. Also invalidate any previous unused `PasswordReset` tokens when a new reset is requested or completed.
4. **Short Token Expiration:** Use **15–30 minutes** (`DateTime.UtcNow.AddMinutes(15)`) rather than the 24-hour window used for account activation. Ensure consistent UTC timestamps (avoid mixing C# `DateTime.UtcNow` with PostgreSQL `NOW()` if column types are `timestamp without time zone`).
5. **Email Enumeration Prevention:** `POST /api/auth/forgot-password` must always return the same HTTP `200 OK` and message (e.g., *"If an account with that email exists, a password reset link has been sent."*) for existing, non-existent, and inactive accounts. Dispatch email sending asynchronously or normalize response timing to reduce timing-based enumeration.
6. **Rate Limiting:** Configure ASP.NET Core `AddRateLimiter` per IP address AND per normalized email address (e.g., max 3–5 forgot-password requests per 15 minutes per email/IP, and strict limits on `/api/auth/reset-password` and `/api/auth/login`).
7. **Password Validation:** Enforce minimum length (at least 8–12 characters; `ActivateAccountValidator.cs:18-21` currently only checks 8–100 chars with no complexity/breached-password checks), confirmation password matching (`ConfirmPassword`), and maximum length (100–128 chars to prevent Argon2 DoS on huge inputs).
8. **Secure Email Links & Token Transport:** Construct links using a strictly configured `FrontendBaseUrl` (never derive the host from the incoming HTTP `Host` or `Origin` header, which enables Host Header Poisoning attacks). Prefer URL fragment (`#token=...`) or `Referrer-Policy: no-referrer` on the frontend reset page so tokens are not leaked via `Referer` headers or server access logs, and submit the token via JSON `POST` body (never `GET`).
9. **HTTPS Requirements:** Enforce HTTPS (`UseHttpsRedirection()`, HSTS in production, TLS termination at reverse proxy/Render/Fly/K8s) and ensure email reset links strictly use `https://`. Note that `Dockerfile:19` binds `http://+:10000` (typical behind a TLS-terminating proxy), so `UseForwardedHeaders()` should be configured if behind a reverse proxy.
10. **Preventing Unauthorized Password Changes:** Only update `Users.PasswordHash` for the `UserId` bound to the verified `UserTokens` row—never accept `UserId` or `Email` from the reset-password request body to determine whose password to change. Do not allow resetting passwords for inactive/disabled accounts unless explicitly intended by business policy (and never silently activate a suspended account via password reset!).
11. **Post-Reset Session Invalidation & Notification:** Invalidate existing active sessions/JWTs upon password change (via `SecurityStamp` / `PasswordChangedAt` claim check) and send a confirmation email notifying the user that their password was changed.

---

## 5. `ActivateAccount` Folder – Purpose and Execution Flow

### 5.1 Files Inspected

Located at `Cycle App/Cycle App/Features/Authentication/ActivateAccount/`:
1. `ActivateAccountEndpoint.cs` (lines 1–143)
2. `ActivateAccountRequest.cs` (lines 1–8)
3. `ActivateAccountResponse.cs` (lines 1–6)
4. `ActivateAccountValidator.cs` (lines 1–23)

Related supporting files:
5. `Services/Authentication/AccountActivationService.cs` (lines 1–60)
6. `Services/Authentication/IAccountActivationService.cs` (lines 1–8)
7. `Features/Users/Createuser/CreateUserEndpoint.cs` (lines 1–199)
8. `Program.cs` (line 24: `builder.Services.AddScoped<IAccountActivationService, AccountActivationService>();`)

### 5.2 Complete Execution Flow Trace

#### Phase A — Token Generation (During User Creation)
1. Caller sends `POST /api/users` (`CreateUserEndpoint.cs:28`, currently `AllowAnonymous()` at L32) with `FirstName`, `LastName`, `Email`, `PhoneNumber`, `Password`, `RoleIds`, `GroupIds`.
2. `CreateUserValidator` (`CreateUserValidator.cs:6-30`) validates fields—notably requiring `Password` (8–100 chars, L25–28) while allowing `Email` to be null/empty (L17–19).
3. `CreateUserEndpoint.HandleAsync` (`CreateUserEndpoint.cs:35-198`):
   - Opens `NpgsqlConnection` and starts a transaction (L42–51).
   - Hashes `req.Password` with `_passwordHasher.HashPassword(req.Password)` (L56–57).
   - Inserts into `Users` with **`IsActive = TRUE`** (L77 — contradicting the comment `// 2. Create inactive user` at L59!).
   - Inserts `RoleIds` into `UserRoles` (L103–135) and `GroupIds` into `UserGroups` (L138–170).
   - Commits the transaction (L174).
   - Calls `_accountActivationService.CreateActivationTokenAsync(user.Id, ct)` (L178–181).
4. `AccountActivationService.CreateActivationTokenAsync` (`AccountActivationService.cs:18-59`):
   - Generates 32 random bytes: `RandomNumberGenerator.GetBytes(32)` (L22).
   - Encodes raw token as standard Base64: `Convert.ToBase64String(tokenBytes)` (L24).
   - Computes hash: `Convert.ToBase64String(SHA256.HashData(tokenBytes))` (L26–27).
   - Inserts into `UserTokens` (`UserId`, `TokenHash`, `TokenType = "AccountActivation"`, `ExpiresAt = DateTime.UtcNow.AddHours(24)`) (L31–56).
   - Returns raw Base64 `token` string (L58).
5. `CreateUserEndpoint.cs:184-185`: **Does NOT send an email and does NOT construct a link.** Instead prints the raw token to stdout:
   `Console.WriteLine($"Activation token for user {user.Id}: {activationToken}");`
6. Returns `200 OK` with `CreateUserResponse` (without the token) (L188).

#### Phase B — Token Redemption & Account Activation
1. Caller sends `POST /api/auth/activate` (`ActivateAccountEndpoint.cs:26`, `AllowAnonymous()` at L27) with JSON body `{ "token": "...", "newPassword": "..." }` (`ActivateAccountRequest.cs:3-8`).
2. `ActivateAccountValidator` (`ActivateAccountValidator.cs:6-23`) enforces `Token` is non-empty and `NewPassword` is 8–100 chars.
3. `ActivateAccountEndpoint.HandleAsync` (`ActivateAccountEndpoint.cs:30-134`):
   - **Step 1 (L38–49):** Decodes `req.Token` via `Convert.FromBase64String(req.Token)`. Invalid Base64 returns `400 Bad Request` (`"Invalid activation token."`).
   - **Step 2 (L53–54):** Computes `tokenHash = Convert.ToBase64String(SHA256.HashData(tokenBytes))`.
   - **Step 3 (L57–74):** Queries `UserTokens` for `Id, UserId, ExpiresAt, UsedAt WHERE TokenHash = @TokenHash AND TokenType = 'AccountActivation'`.
   - **Step 4 (L77–82):** If `null`, returns `400` (`"Invalid activation token."`).
   - **Step 5 (L85–90):** If `tokenRecord.UsedAt.HasValue`, returns `400` (`"This activation token has already been used."`).
   - **Step 6 (L93–98):** If `tokenRecord.ExpiresAt <= DateTime.UtcNow`, returns `400` (`"This activation token has expired."`).
   - **Step 7 (L101–102):** Hashes `req.NewPassword` using `_passwordHasher.HashPassword(req.NewPassword)` (Argon2id).
   - **Step 8 (L105–125):** Executes two SQL statements in one `ExecuteAsync` call:
     - `UPDATE Users SET PasswordHash = @PasswordHash, IsActive = TRUE, UpdatedAt = NOW() WHERE Id = @UserId;`
     - `UPDATE UserTokens SET UsedAt = NOW() WHERE Id = @TokenId;`
   - **Step 9 (L128–133):** Returns `200 OK` with `{ "message": "Account activated successfully." }` (`ActivateAccountResponse.cs:3-6`).

### 5.3 Direct Answers to the 14 `ActivateAccount` Questions

| # | Question | Confirmed Answer |
|---|---|---|
| 1 | Why does the `ActivateAccount` folder exist? | To provide an onboarding endpoint (`POST /api/auth/activate`) allowing a newly created user to redeem a one-time activation token, set their password, and activate their account (`Users.IsActive = TRUE`). |
| 2 | What business functionality does it implement? | Admin-provisioned user onboarding/activation: validates an `AccountActivation` token, hashes and saves a new password, activates the user record, and marks the token consumed. |
| 3 | Is it responsible for activating newly registered users? | **Intended to be, yes**, for users created via `POST /api/users`. **However**, `CreateUserEndpoint.cs:77` currently inserts `IsActive = TRUE` (contradicting comment on L59) and already sets a password on creation, so users are active immediately even without calling `/api/auth/activate`. |
| 4 | Does it send an activation email? | **No.** Neither `ActivateAccountEndpoint`, `AccountActivationService`, nor `CreateUserEndpoint` sends any email. The raw token is only printed to console logs (`CreateUserEndpoint.cs:184-185`). |
| 5 | Does it generate an activation link? | **No.** Only the raw Base64 token string is generated (`AccountActivationService.cs:24`); no URL or link is constructed anywhere. |
| 6 | Does it generate or validate a token? | **Validates** in `ActivateAccountEndpoint.cs:38-98`; **generates** in `AccountActivationService.cs:18-59` (called by `CreateUserEndpoint.cs:179`). |
| 7 | Is the activation token stored in the database? | **Its SHA-256 hash is stored** (not the raw token) in `UserTokens.TokenHash` with `TokenType = 'AccountActivation'` (`AccountActivationService.cs:26-56`). |
| 8 | Does the token have an expiration time? | **Yes — 24 hours** from creation (`DateTime.UtcNow.AddHours(24)`, `AccountActivationService.cs:55`), checked via `tokenRecord.ExpiresAt <= DateTime.UtcNow` (`ActivateAccountEndpoint.cs:93`). |
| 9 | Is the activation token single-use? | **Intended to be single-use** via `UsedAt` check (L85) and `SET UsedAt = NOW()` (L114). However, because the `UPDATE` lacks `AND UsedAt IS NULL`, it has a minor TOCTOU race condition under concurrent requests. |
| 10 | What happens when the activation link is opened? | There is no backend `GET` activation link handler. The backend only exposes `POST /api/auth/activate` expecting JSON `{ token, newPassword }`. A frontend page would have to parse a token from its URL and submit it via `POST`. |
| 11 | What happens when the token is invalid or expired? | Returns HTTP `400 Bad Request` with FastEndpoints validation errors: `"Invalid activation token."` (L46, L79), `"This activation token has already been used."` (L87), or `"This activation token has expired."` (L95). |
| 12 | Does activation also create or update the user's password? | **Yes.** It hashes `req.NewPassword` with Argon2id and overwrites `Users.PasswordHash` (`ActivateAccountEndpoint.cs:101-111`). |
| 13 | Does it interact with the login or authentication system? | **Indirectly via the `Users` table.** `LoginEndpoint.cs:67` checks `if (!user.IsActive)` and `LoginEndpoint.cs:75-78` verifies `user.PasswordHash` with the same `IPasswordHasher`. Activation does **not** issue a JWT or log the user in automatically. |
| 14 | Can any of its existing functionality be reused for password reset? | **Yes (selectively):** the `UserTokens` table schema (`TokenType`, `TokenHash`, `ExpiresAt`, `UsedAt`), the 32-byte CSPRNG + SHA-256 hashing pattern, and `IPasswordHasher` (`Argon2PasswordHasher`). **Do NOT reuse `/api/auth/activate` itself** for password reset. |

### 5.4 Actual Differences: `ActivateAccount` vs. Password Reset

| Aspect | `ActivateAccount` (Existing) | Password Reset (Proposed) |
|---|---|---|
| **Initiator** | Admin creating a new user (`POST /api/users`) | End user who forgot their password (`POST /api/auth/forgot-password`) |
| **Account State Precondition** | Intended for `IsActive = FALSE` newly created accounts | Must target existing **`IsActive = TRUE`** accounts (must NOT reactivate suspended/deactivated users!) |
| **State Side Effects** | Sets `Users.IsActive = TRUE` **and** `PasswordHash` | Updates **only** `Users.PasswordHash` (+ `UpdatedAt` / `SecurityStamp`); must **never** flip `IsActive` |
| **`TokenType` Isolation** | `'AccountActivation'` | `'PasswordReset'` (strictly isolated so an activation token cannot reset a password and vice versa) |
| **Token TTL** | 24 hours (reasonable for onboarding invitation) | Short-lived: **15–30 minutes** |
| **Session Impact** | User has no prior active sessions | Must invalidate existing active sessions/tokens if supported |
| **Abuse Surface** | Admin-initiated (once `POST /api/users` is locked down) | Public unauthenticated endpoint — requires email enumeration prevention and strict rate limiting |

---

## 6. Endpoint-by-Endpoint Authentication Audit

### 6.1 How FastEndpoints Authentication Works in This Application

In `Program.cs` (lines 59–113):
- `AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(...)` sets JWT Bearer as the default authentication scheme.
- `app.UseAuthentication()`, `app.UseAuthorization()`, and `app.UseFastEndpoints()` are registered in the proper order.
- **FastEndpoints Default Security Posture:** Every FastEndpoints endpoint **requires an authenticated user (valid JWT Bearer token)** by default *unless* `AllowAnonymous()` is explicitly called in `Configure()`.
- **No endpoint in the entire solution** calls FastEndpoints' declarative `Roles(...)`, `Policies(...)`, `Permissions(...)`, `Claims(...)`, or `AuthSchemes(...)` methods.
- Only **3 endpoints** inspect `_currentUser.Role` manually inside `HandleAsync` — and **all 3 are broken** because `JwtService` never writes a `Role` claim into the JWT (see Section 8).

### 6.2 Complete Inventory of All 33 Discovered Endpoints

| # | Endpoint | HTTP Method | Authentication Required | Authorization/Role | Anonymous Access | Classification | Evidence (File & Line) |
|---|---|---|---|---|---|---|---|
| 1 | `/api/auth/login` | `POST` | No | Public | Yes | **PUBLIC** | `Features/Authentication/Login/LoginEndpoint.cs:25-29` (`AllowAnonymous()`) |
| 2 | `/api/auth/activate` | `POST` | No (Token in body) | Public | Yes | **PUBLIC** | `Features/Authentication/ActivateAccount/ActivateAccountEndpoint.cs:24-28` (`AllowAnonymous()`) |
| 3 | `/api/test/password-hash-temp` | `GET` | No | Public (Dev artifact) | Yes | **PUBLIC** | `Features/Authentication/Temp.cs:17-21` (`AllowAnonymous()`) |
| 4 | `/api/users` | `POST` | **No** | **None (Missing Admin check!)** | **Yes** | **PUBLIC** | `Features/Users/Createuser/CreateUserEndpoint.cs:26-33` (`AllowAnonymous()`, comment L30-31) |
| 5 | `/api/users` | `GET` | **No** | **None (Missing Admin check!)** | **Yes** | **PUBLIC** | `Features/Users/Getuser/GetUserEndpoint.cs:20-27` (`AllowAnonymous()`, comment L24-25) |
| 6 | `/api/users/{id}` | `PUT` | **No** | **None (Missing Admin check!)** | **Yes** | **PUBLIC** | `Features/Users/Updateuser/UpdateUserEndpoint.cs:21-28` (`AllowAnonymous()`, comment L25-26) |
| 7 | `/api/users/{id}` | `DELETE` | **No** | **None (Missing Admin check!)** | **Yes** | **PUBLIC** | `Features/Users/Deleteuser/DeleteUserEndpoint.cs:18-24` (`AllowAnonymous()`, comment L22) |
| 8 | `/api/customers` | `POST` | **No** | **None** | **Yes** | **PUBLIC** | `Features/Customers/CreateCustomer/CreateCustomerEndpoint.cs:19-23` (`AllowAnonymous()`) |
| 9 | `/api/cycles` | `POST` | **No** | **None** | **Yes** | **PUBLIC** | `Features/Cycles/CreateCycle/CreateCycleEndpoint.cs:19-23` (`AllowAnonymous()`) |
| 10 | `/api/cycles` | `GET` | **No** | **None** | **Yes** | **PUBLIC** | `Features/Cycles/GetCycle/GetCyclesEndpoint.cs:19-23` (`AllowAnonymous()`) |
| 11 | `/api/cycles/{CycleId}/service-info` | `GET` | Yes (JWT) | In-handler `_currentUser.Role` branching (`Customer`/`Employee`/`Admin`) — **BROKEN** | No | **AUTHENTICATED** *(broken role branching)* | `Features/Cycles/GetCycleServiceInfo/GetCycleServiceInfoEndpoint.cs:22-25, 83-171` |
| 12 | `/api/dashboard/summary` | `GET` | Yes (JWT) | In-handler `_currentUser.Role` (`Admin` or `Employee`, else 403) — **BROKEN (always 403)** | No | **ROLE-RESTRICTED** *(broken — always 403)* | `Features/DashBoards/GetSummary/GetDashboardSummaryEndpoint.cs:22-25, 32-35, 107-110, 158-162` |
| 13 | `/api/dashboard/tickets` | `GET` | Yes (JWT) | In-handler `_currentUser.Role` (`Admin` or `Employee`, else 403) — **BROKEN (always 403)** | No | **ROLE-RESTRICTED** *(broken — always 403)* | `Features/DashBoards/GetTickets/GetDashboardTicketsEndpoint.cs:22-25, 79-97` |
| 14 | `/api/demo-requests` | `POST` | No | Public (Lead form) | Yes | **PUBLIC** | `Features/DemoRequests/BookDemo/BookDemoEndpoint.cs:18-22` (`AllowAnonymous()`) |
| 15 | `/api/demo-requests` | `GET` | **No** | **None (Exposes all leads PII!)** | **Yes** | **PUBLIC** | `Features/DemoRequests/GetDemoRequests/GetDemoRequestsEndpoint.cs:19-23` (`AllowAnonymous()`) |
| 16 | `/api/tickets` | `POST` | Yes (JWT) | Any authenticated user (No role check) | No | **AUTHENTICATED** | `Features/Tickets/CreateTicket/CreateTicketEndpoint.cs:25-28` (no `AllowAnonymous()`) |
| 17 | `/api/tickets` | `GET` | **No** | **None (Exposes all tickets & PII!)** | **Yes** | **PUBLIC** | `Features/Tickets/GetTickets/GetTicketsEndpoint.cs:19-23` (`AllowAnonymous()`) |
| 18 | `/api/tickets/{TicketId}` | `GET` | Yes (JWT) | Any authenticated user (No role/IDOR check) | No | **AUTHENTICATED** | `Features/Tickets/GetTickets/GetTicketById.cs:19-22` (no `AllowAnonymous()`) |
| 19 | `/api/tickets/assigned` | `GET` | Yes (JWT) | Any authenticated user (Filtered by `AssigneeId = _currentUser.UserId`) | No | **AUTHENTICATED** | `Features/Tickets/GetAssignedTickets/GetAssignedTicketsEndpoint.cs:22-25, 72, 80` |
| 20 | `/api/tickets/{TicketId}` | `PUT` | Yes (JWT) | Any authenticated user (No role/ownership check) | No | **AUTHENTICATED** | `Features/Tickets/UpdateTicket/UpdateTicketEndpoint.cs:23-26` (no `AllowAnonymous()`) |
| 21 | `/api/misc/customers/{CustomerId}/cycles` | `GET` | Yes (JWT) | Any authenticated user (No role/IDOR check) | No | **AUTHENTICATED** | `Features/Misc/GetCustomerCycles/GetCustomerCyclesEndpoint.cs:19-22` |
| 22 | `/api/misc/customers` | `GET` | Yes (JWT) | Any authenticated user (No role check) | No | **AUTHENTICATED** | `Features/Misc/GetCustomers/GetCustomersEndpoint.cs:18-21` |
| 23 | `/api/misc/cycles` | `GET` | Yes (JWT) | Any authenticated user (No role check) | No | **AUTHENTICATED** | `Features/Misc/GetCycles/GetCyclesEndpoint.cs:17-20` |
| 24 | `/api/misc/groups` | `GET` | Yes (JWT) | Any authenticated user (No role check) | No | **AUTHENTICATED** | `Features/Misc/GetGroups/GetGroupsEndpoint.cs:17-20` |
| 25 | `/api/misc/priorities` | `GET` | Yes (JWT) | Any authenticated user (No role check) | No | **AUTHENTICATED** | `Features/Misc/GetPriorities/GetPrioritiesEndpoint.cs:18-21` |
| 26 | `/api/misc/statuses` | `GET` | Yes (JWT) | Any authenticated user (No role check) | No | **AUTHENTICATED** | `Features/Misc/GetStatuses/GetStatusesEndpoint.cs:18-21` |
| 27 | `/api/misc/users` | `GET` | Yes (JWT) | Any authenticated user (No role check) | No | **AUTHENTICATED** | `Features/Misc/GetUsers/GetUsersEndpoint.cs:18-21` |
| 28 | `/api/misc/roles` | `GET` | Yes (JWT) | Any authenticated user (No role check) | No | **AUTHENTICATED** | `Features/Misc/roles/GetRolesEndpoint.cs:17-20` |
| 29 | `/api/test` | `GET` | No | Public (Dev test) | Yes | **PUBLIC** | `Features/Test/TestEndpoint.cs:6-10` (`AllowAnonymous()`) |
| 30 | `/api/test/database` | `GET` | No | Public (Dev DB probe) | Yes | **PUBLIC** | `Features/Test/DatabaseTestEndpoint.cs:15-19` (`AllowAnonymous()`) |
| 31 | `/api/test/authenticated` | `GET` | Yes (JWT) | Any authenticated user | No | **AUTHENTICATED** | `Features/Test/AuthenticatedTestEndpoint.cs:9-12` |
| 32 | `/api/test/password-hash` | `GET` | No | Public (Dev test — Argon2 DoS) | Yes | **PUBLIC** | `Features/Test/PasswordHash/PasswordHashTestEndpoint.cs:17-21` (`AllowAnonymous()`) |
| 33 | `/api/test/jwt` | `GET` | **No** | **CRITICAL AUTH BYPASS — Mints valid JWT!** | **Yes** | **PUBLIC** | `Features/Test/jwt/JwtTestEndpoint.cs:15-34` (`AllowAnonymous()`) |

**Totals:** **33 Endpoints** = **17 PUBLIC** (`AllowAnonymous()`), **14 AUTHENTICATED**, **2 ROLE-RESTRICTED (in-handler, currently broken)**, **0 UNCLEAR**.

---

## 7. Public vs Protected Endpoints

### 7.1 Breakdown of the 17 Public Endpoints

- **Appropriately Public (3):**
  - `POST /api/auth/login`
  - `POST /api/auth/activate`
  - `POST /api/demo-requests` *(public lead capture; should add rate limiting/CAPTCHA)*
- **Improperly Public Business / Admin CRUD Endpoints (9 — CRITICAL/HIGH RISK):**
  - `POST /api/users`, `GET /api/users`, `PUT /api/users/{id}`, `DELETE /api/users/{id}` — Complete unauthenticated user & role takeover.
  - `GET /api/tickets` — Exposes all service tickets, customer names, phone numbers, emails, cycle serial numbers, assignee names, and descriptions.
  - `GET /api/demo-requests` — Exposes all customer demo leads (PII: name, phone, email, address).
  - `GET /api/cycles` — Exposes all bicycles, customer names, serial numbers, and `QrToken`s.
  - `POST /api/cycles` — Allows anonymous creation of bicycle records.
  - `POST /api/customers` — Allows anonymous creation of customer records.
- **Dangerous Development / Test Endpoints Left Active (5 — CRITICAL/MEDIUM RISK):**
  - `GET /api/test/jwt` — **CRITICAL:** Issues a valid signed JWT for a hardcoded user (`JwtTestEndpoint.cs:23-26`), defeating JWT authentication on all 16 protected endpoints!
  - `GET /api/test/password-hash` & `GET /api/test/password-hash-temp` — Unauthenticated Argon2id CPU/memory exhaustion vectors (64 MiB per hash; `/api/test/password-hash` runs Argon2id **3 times** per HTTP GET).
  - `GET /api/test/database` — Unauthenticated DB connectivity probe.
  - `GET /api/test` — Unauthenticated smoke test.

### 7.2 Answers to the 12 Endpoint Security Checks

| # | Check | Finding |
|---|---|---|
| 1 | Are all CRUD endpoints protected? | **No.** All 4 User CRUD endpoints (`POST/GET/PUT/DELETE /api/users`), `POST /api/customers`, `POST/GET /api/cycles`, `GET /api/tickets`, and `GET /api/demo-requests` have `AllowAnonymous()`. |
| 2 | Can users access protected endpoints without an Authorization header? | **Not directly** on the 16 protected endpoints (FastEndpoints returns `401 Unauthorized`), **EXCEPT** any attacker can first call `GET /api/test/jwt` anonymously to obtain a valid signed Bearer token and then access all 14 `AUTHENTICATED` endpoints! |
| 3 | Can users access endpoints with an invalid token? | **No** on the 16 protected endpoints (`ValidateIssuerSigningKey = true`, `ValidateIssuer = true`, `ValidateAudience = true` in `Program.cs:66-77` reject invalid signatures/tokens with `401`). On the 17 `AllowAnonymous()` endpoints, invalid/missing tokens are ignored. |
| 4 | Can users access endpoints with an expired token? | **No** once past the 5-minute default `ClockSkew` grace period (`ValidateLifetime = true` at `Program.cs:72`). Within 5 minutes after `exp`, expired tokens are still accepted due to default `ClockSkew`. |
| 5 | Are login and registration correctly configured as public endpoints? | `POST /api/auth/login` is correctly public (`AllowAnonymous()`). There is **no** public self-registration endpoint; `POST /api/users` is an admin user-provisioning endpoint (explicitly commented `// Later restrict this endpoint to Admin users.` at `CreateUserEndpoint.cs:31`) that is erroneously left public. |
| 6 | Are account activation endpoints public or protected? | `POST /api/auth/activate` is **public** (`AllowAnonymous()`, `ActivateAccountEndpoint.cs:27`), which is appropriate because unactivated users cannot obtain a JWT yet; authorization relies on the secret token in the request body. |
| 7 | Are password recovery endpoints designed to be public? | **Not yet implemented.** When added, `POST /api/auth/forgot-password` and `POST /api/auth/reset-password` must be public (`AllowAnonymous()`) with strict rate limiting and cryptographic token validation. |
| 8 | Are admin endpoints restricted to administrators? | **No.** All user management endpoints (`/api/users*`) are completely public (`AllowAnonymous()`). Dashboard endpoints attempt to check `_currentUser.Role == "Admin"`, which is broken due to missing JWT role claims. |
| 9 | Are employee endpoints restricted appropriately? | **No.** `POST /api/tickets`, `PUT /api/tickets/{TicketId}`, `GET /api/tickets/{TicketId}`, `GET /api/tickets/assigned`, and all `/api/misc/*` endpoints allow **any** authenticated user (including Customers) with zero role restrictions. |
| 10 | Are there endpoints that accidentally allow anonymous access? | **Yes — 14 endpoints** (`POST/GET/PUT/DELETE /api/users`, `POST /api/customers`, `POST/GET /api/cycles`, `GET /api/tickets`, `GET /api/demo-requests`, plus 5 `/api/test*` endpoints). Notably, `GET /api/tickets` is public while `GET /api/tickets/{TicketId}` is authenticated, and `GET /api/cycles` is public while `GET /api/misc/cycles` is authenticated—clear inconsistency. |
| 11 | Does the application use global authentication or endpoint-level authentication? | **Global default via FastEndpoints + endpoint-level opt-out.** `Program.cs:59-79, 110-113` configures global JWT Bearer authentication, FastEndpoints requires auth on every endpoint by default, and individual endpoints opt out with `AllowAnonymous()`. |
| 12 | Is authorization consistently applied across all endpoint groups? | **No.** Endpoint security is severely inconsistent even within the same feature folder (e.g., `GET /api/tickets` is `AllowAnonymous()` while `GET /api/tickets/{TicketId}`, `POST /api/tickets`, and `PUT /api/tickets/{TicketId}` require JWT; `GET /api/cycles` is `AllowAnonymous()` while `GET /api/misc/cycles` requires JWT). |

---

## 8. Role-Based Authorization Audit

### 8.1 Root-Cause Defect: Missing Role Claims in Issued JWTs

The codebase has a complete database model for RBAC (`Roles`, `UserRoles`, `Groups`, `UserGroups`), and `LoginEndpoint.cs:85-126` actively queries a user's roles and groups during login and returns them in `LoginResponse` (`LoginEndpoint.cs:146-147`).

**However, roles are NEVER added to the JWT:**
- `IJwtService.GenerateToken` (`Services/Authentication/IJwtService.cs:5-8`) accepts only `(Guid userId, string email, string firstName)`.
- `JwtService.GenerateToken` (`Services/Authentication/JwtService.cs:31-36`) creates **only three claims**:
  - `JwtRegisteredClaimNames.Sub` (`userId`)
  - `JwtRegisteredClaimNames.Email` (`email`)
  - `ClaimTypes.Name` (`firstName`)
- No `ClaimTypes.Role` or `"role"` claim is ever included.
- `CurrentUserService.Role` (`Services/Authentication/CurrentUserService.cs:42-46`) reads `User.FindFirst(ClaimTypes.Role)?.Value`, which therefore **ALWAYS evaluates to `null`**.
  - *(Additional design defect: `CurrentUserService.Role` returns a single `string?`, whereas `Users` have a many-to-many `UserRoles` table allowing multiple roles per user!)*

### 8.2 Runtime Impact on Role-Aware Endpoints

1. **`GET /api/dashboard/summary` (`GetDashboardSummaryEndpoint.cs:32-35, 107-110, 158-162`):**  
   Checks `_currentUser.Role == "Admin"` then `_currentUser.Role == "Employee"`. Since `_currentUser.Role` is always `null`, **every caller—including Admins and Employees—always receives HTTP `403 Forbidden`**.
2. **`GET /api/dashboard/tickets` (`GetDashboardTicketsEndpoint.cs:79-97`):**  
   Same defect: `isAdmin` and `isEmployee` are both always `false`, so **every caller always receives HTTP `403 Forbidden`**.
3. **`GET /api/cycles/{CycleId}/service-info` (`GetCycleServiceInfoEndpoint.cs:83-171`):**  
   - Check at L83 (`Role == "Customer"`) is **false** even for Customers -> **fails open**, falling through to L93–125 and leaking `CurrentService` (active repair ticket details) to Customers!
   - Check at L128 (`Role == "Employee"`) is **false**, and check at L138 (`Role == "Admin"`) is **false** -> **Admins never receive `PreviousServices` history!**
4. **Zero Declarative FastEndpoints RBAC:**  
   No endpoint uses FastEndpoints `Roles("Admin")` / `Policies(...)`, and `Program.cs:89` defines no authorization policies. Authorization in the frontend likely relies on `LoginResponse.Roles` (client-side UI hiding only), leaving backend APIs unguarded.

---

## 9. JWT Generation and Token Expiration

### 9.1 Configuration & Code Search Findings

Confirmed across all files in the solution:
- **`appsettings.json:8-13`:**
  ```json
  "Jwt": {
    "Secret": "[REDACTED - 64-byte string hardcoded in appsettings.json]",
    "Issuer": "CycleMaintenance",
    "Audience": "CycleMaintenanceClient",
    "ExpirationMinutes": 600
  }
  ```
- **`appsettings.Development.json`:** No `Jwt` override.
- **`appsettings.Production.json`:** Does not exist.
- **`Services/Authentication/JwtSettings.cs:3-12`:** Binds `Secret`, `Issuer`, `Audience`, `ExpirationMinutes` (`int`).
- **`Services/Authentication/JwtService.cs:26-54`:** Generates HS256 JWT using `JwtSecurityToken` and `JwtSecurityTokenHandler.WriteToken(token)`:
  - `issuer`: `_jwtSettings.Issuer` (`"CycleMaintenance"`)
  - `audience`: `_jwtSettings.Audience` (`"CycleMaintenanceClient"`)
  - `claims`: `sub`, `email`, `http://schemas.xmlsoap.org/ws/2005/05/identity/claims/name`
  - `notBefore`: not set (`null` — no `nbf` claim emitted)
  - `iat`: not explicitly set (no `iat` claim emitted)
  - `expires`: `DateTime.UtcNow.AddMinutes(_jwtSettings.ExpirationMinutes)` (L49–50) -> emits standard numeric Unix timestamp `exp` claim.
  - `signingCredentials`: `SymmetricSecurityKey(UTF8(Secret))` + `SecurityAlgorithms.HmacSha256` (L38–43).
- **`Features/Authentication/Login/LoginEndpoint.cs:128-148`:**
  - Line 129: `var expiresAt = DateTime.UtcNow.AddMinutes(600);` (**hardcoded `600`**, does NOT inject `IOptions<JwtSettings>`!).
  - Line 132: `var accessToken = _jwtService.GenerateToken(user.Id, user.Email!, user.FirstName);`
  - Line 142: Returns `ExpiresAt = expiresAt` in `LoginResponse`.

### 9.2 Direct Answers to the 19 JWT & Expiration Questions

| # | Question | Confirmed Answer & Evidence |
|---|---|---|
| 1 | Does the backend generate JWT tokens? | **Yes** (`JwtService.GenerateToken`, `Services/Authentication/JwtService.cs:26-54`). |
| 2 | Where is the JWT generated? | In `JwtService.GenerateToken` (`Services/Authentication/JwtService.cs:26-54`), invoked by `LoginEndpoint.HandleAsync` (`LoginEndpoint.cs:132`) and (improperly) by `JwtTestEndpoint.HandleAsync` (`JwtTestEndpoint.cs:23`). |
| 3 | What is the configured token expiration duration? | **`600` minutes (10 hours)** in `appsettings.json:12` (`"ExpirationMinutes": 600`). |
| 4 | Is expiration configured in minutes, hours, or another unit? | **Minutes** (`JwtSettings.ExpirationMinutes`, `JwtSettings.cs:11`, passed to `AddMinutes(...)` in `JwtService.cs:49-50`). |
| 5 | What is the actual expiration calculation? | `DateTime.UtcNow.AddMinutes(_jwtSettings.ExpirationMinutes)` in `JwtService.cs:49-50`. |
| 6 | Does the generated JWT contain an `exp` claim? | **Yes.** Passing `expires:` to `new JwtSecurityToken(...)` (`JwtService.cs:45-51`) automatically writes the standard `exp` claim (Unix epoch seconds, UTC). |
| 7 | Does the backend return `expiresAt` in its login response? | **Yes.** `LoginResponse.ExpiresAt` (`LoginResponse.cs:7`, populated at `LoginEndpoint.cs:129, 142`), serialized in JSON as `expiresAt` (FastEndpoints/System.Text.Json camelCase default). |
| 8 | Is `expiresAt` calculated independently from the JWT expiration? | **Yes — BUG / DRIFT RISK!** `LoginEndpoint.cs:129` hardcodes `DateTime.UtcNow.AddMinutes(600)` separately from `JwtService.cs:49-50` (`DateTime.UtcNow.AddMinutes(_jwtSettings.ExpirationMinutes)`). |
| 9 | Are both expiration values consistent? | **Only coincidentally today** because `appsettings.json:12` is also `600` (they differ by only milliseconds between the two `DateTime.UtcNow` calls, plus `exp` truncates sub-second precision). If `Jwt:ExpirationMinutes` is overridden via env var (e.g., `Jwt__ExpirationMinutes=60`), `LoginResponse.ExpiresAt` will **still return +600 minutes**, causing frontend/backend mismatch! |
| 10 | Does the backend validate token expiration on incoming requests? | **Yes.** `ValidateLifetime = true` in `Program.cs:72`. |
| 11 | Does JWT middleware reject expired tokens automatically? | **Yes**, once `CurrentUtcTime > exp + ClockSkew` (i.e., > 5 minutes past `exp`). |
| 12 | What happens when a user sends an expired JWT? | On protected endpoints, `JwtBearer` middleware fails authentication (`SecurityTokenExpiredException`) and returns **HTTP `401 Unauthorized`** with `WWW-Authenticate: Bearer error="invalid_token", error_description="The token expired at ..."`. On `AllowAnonymous()` endpoints, the expired token does not block access. |
| 13 | What happens when a JWT has an invalid signature? | `ValidateIssuerSigningKey = true` (`Program.cs:77`) rejects it with **HTTP `401 Unauthorized`** (`SecurityTokenInvalidSignatureException`) on protected endpoints. |
| 14 | Is `ClockSkew` configured? | **No.** `TokenValidationParameters.ClockSkew` is not set in `Program.cs:63-78`, so it inherits `TokenValidationParameters.DefaultClockSkew` = **5 minutes** (`TimeSpan.FromMinutes(5)`). |
| 15 | Is token expiration affected by UTC/IST conversion? | **No for JWT validation**, because both `JwtService.cs:49` (`DateTime.UtcNow`) and `JwtBearer` middleware validate `exp` in UTC Unix epoch seconds regardless of server or client timezone (UTC vs IST `+05:30`). `LoginResponse.ExpiresAt` has `DateTimeKind.Utc` and serializes with a `Z` suffix; frontend code must parse ISO-8601 UTC properly when displaying local IST time. *(Note: `ActivateAccountEndpoint.cs:93,110,114` mixes `DateTime.UtcNow` with PostgreSQL `NOW()`, which could be sensitive to DB column type `timestamp` vs `timestamptz`.)* |
| 16 | Is there any refresh-token implementation? | **No.** Zero refresh-token endpoints, services, DTOs, or DB queries exist. |
| 17 | Can users renew their token without logging in again? | **No.** Once expired (after 10 hours + 5 min clock skew), the user must re-authenticate via `POST /api/auth/login`. |
| 18 | Is there a mechanism to revoke or invalidate an already-issued JWT? | **No.** Tokens are purely stateless; there is no blocklist, revocation table, `jti` claim, or `SecurityStamp` check. |
| 19 | Does changing a user's password invalidate existing JWTs? | **No.** Updating `Users.PasswordHash` (e.g., via `/api/auth/activate` or a future reset-password flow) or even setting `Users.IsActive = FALSE` or deleting a user does **not** invalidate already-issued JWTs—they remain valid for up to **10 hours 5 minutes**! |

### 9.3 Expiration Calculation Analysis (`"ExpirationMinutes": 600`)

Confirmed configuration in `Cycle App/Cycle App/appsettings.json:12`: `"ExpirationMinutes": 600`.

- **What `600` represents:** `600` minutes = **10 hours** = `36,000` seconds.
- **Effective lifetime with default `ClockSkew`:** `600 + 5 = 605` minutes (**10 hours 5 minutes**).
- **Internal timezone:** **UTC** (`DateTime.UtcNow`).
- **Actual Implementation:**
  - `Services/Authentication/JwtService.cs:45-51`:
    ```csharp
    var token = new JwtSecurityToken(
        issuer: _jwtSettings.Issuer,
        audience: _jwtSettings.Audience,
        claims: claims,
        expires: DateTime.UtcNow.AddMinutes(_jwtSettings.ExpirationMinutes),
        signingCredentials: credentials);
    ```
  - `Features/Authentication/Login/LoginEndpoint.cs:129`:
    ```csharp
    var expiresAt = DateTime.UtcNow.AddMinutes(600);
    ```
- **Illustrative Example (clearly illustrative — not from a live request):**
  - Suppose a user logs in at **2026-11-18 14:30:00 UTC** (**2026-11-18 20:00:00 IST**).
  - `JwtService` computes `expires = 2026-11-18T14:30:00Z + 600 min = 2026-11-19T00:30:00Z` (**2026-11-19 06:00:00 IST**).
  - JWT `exp` claim is encoded as Unix epoch integer `1795048200` (seconds since `1970-01-01T00:00:00Z`).
  - `LoginEndpoint` returns `"expiresAt": "2026-11-19T00:30:00.0000000Z"` (ISO-8601 UTC).
  - Because `ClockSkew` defaults to 5 minutes, ASP.NET Core `JwtBearer` accepts the token until **2026-11-19 00:35:00 UTC** (**2026-11-19 06:05:00 IST**), and rejects it with `401 Unauthorized` at **00:35:01 UTC**.

---

## 10. JWT Validation and Expired Token Handling

Verified from `Cycle App/Cycle App/Program.cs:59-79`:

```csharp
builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters =
            new TokenValidationParameters
            {
                ValidateIssuer = true,
                ValidIssuer = jwtSettings.Issuer,
                ValidateAudience = true,
                ValidAudience = jwtSettings.Audience,
                ValidateLifetime = true,
                IssuerSigningKey = new SymmetricSecurityKey(
                    Encoding.UTF8.GetBytes(jwtSettings.Secret)),
                ValidateIssuerSigningKey = true
            };
    });
```

### Key Validation Observations
- **Strengths:** Enforces issuer (`CycleMaintenance`), audience (`CycleMaintenanceClient`), lifetime (`exp`), and HS256 symmetric signature (`>= 32` byte startup check at `Program.cs:45-49`).
- **Gaps:**
  1. `ClockSkew` is unconfigured (defaults to 5 minutes instead of `TimeSpan.Zero` or `TimeSpan.FromSeconds(30)`).
  2. `RequireExpirationTime` defaults to `true` and `RequireSignedTokens` defaults to `true` (safe defaults in IdentityModel 8.x), though `ValidAlgorithms = [SecurityAlgorithms.HmacSha256]` is not explicitly pinned.
  3. No `OnTokenValidated` event exists to check whether the user is still active (`Users.IsActive == true`) or whether their password/security stamp has changed since token issuance.
  4. `JwtService.GenerateToken` does not emit `jti` (unique token ID) or `iat` (issued-at timestamp), making per-token revocation or password-change timestamp comparison impossible without updating token generation.
  5. **Inbound Claim Mapping:** `MapInboundClaims` is left at default (`true`), so `sub` maps to `ClaimTypes.NameIdentifier` and `email` maps to `ClaimTypes.Email`, matching `CurrentUserService.cs:21,33` and `AuthenticatedTestEndpoint.cs:16-17`. However, `ClaimTypes.Role` is never present.

---

## 11. Refresh Token and Token Revocation Analysis

| Capability | Current Status | Technical Reality |
|---|---|---|
| **Refresh Tokens** | **Missing** | No refresh token generation, storage (`UserTokens` only has `AccountActivation`), rotation, reuse detection, or `/api/auth/refresh` endpoint. |
| **Logout / Token Revocation** | **Missing** | No `/api/auth/logout` endpoint, no revocation list (Redis/DB), no `jti` claim. |
| **Account Deactivation / Deletion Enforcement** | **Missing** | If an admin deactivates (`IsActive = FALSE`) or deletes a user via `/api/users/{id}`, the user's existing JWT remains valid for up to **10 hours 5 minutes**. |
| **Post-Password-Reset Session Invalidation** | **Missing** | Because access tokens live 10 hours and are stateless, resetting a compromised account's password will **not** kick out an attacker who already holds an active JWT until it naturally expires. |

**Recommended Architecture for Revocation / Session Control:**
- **Short-term (minimal schema change):** Shorten JWT `ExpirationMinutes` (e.g., 15–60 min), add `iat` + `SecurityStamp` (or `PasswordChangedAt`) to JWT claims, update `SecurityStamp` on password reset/deactivation/logout, and verify it in `JwtBearerEvents.OnTokenValidated` (cached briefly in memory/Redis).
- **Long-term (recommended):** Pair short-lived JWT access tokens (15 min) with opaque, SHA-256 hashed, single-use rotating **Refresh Tokens** stored in `UserTokens` (`TokenType = 'RefreshToken'`) with `RevokedAt` / token-family tracking.

---

## 12. Email Services and Token Management

### 12.1 Email Capabilities
- **Status:** **Completely Missing.**
- No NuGet packages (`MailKit`, `SendGrid`, `Amazon.SimpleEmail`, `Resend`, etc.) exist in `Cycle App.csproj:11-19`.
- No `IEmailService` or SMTP configuration exists in `Services/`, `Program.cs`, or `appsettings*.json`.
- `Services/WhatsApp/WhatsAppService.cs` is the only communication-adjacent service, and it merely URL-encodes a string into `https://wa.me/{PhoneNumber}?text={encodedmessage}`. (Note also a bug in `BookDemoEndpoint.cs:61`: it passes the literal placeholder `"SERVICE_CENTER_WHATSAPP_NUMBER"` instead of reading `WhatsApp:ServiceCenterNumber` from `appsettings.json:6`.)

### 12.2 Token Management (`UserTokens`)
- **Status:** **Partially Implemented (Foundation Exists).**
- **What works well:**
  - `AccountActivationService.cs:22-27` uses 256-bit CSPRNG (`RandomNumberGenerator.GetBytes(32)`) and stores only SHA-256 hashes (`TokenHash`) in `UserTokens`.
  - `UserTokens` already has a `TokenType` discriminator column (`"AccountActivation"`), `ExpiresAt`, and `UsedAt`.
- **Deficiencies to fix before reusing for Password Reset:**
  1. **Base64 vs Base64Url (`AccountActivationService.cs:24`):** Uses `Convert.ToBase64String`, which produces `+`, `/`, `=` characters that corrupt query-string URLs unless carefully percent-encoded. Switch to Base64Url for email links.
  2. **Non-Atomic Consumption (`ActivateAccountEndpoint.cs:85-115`):** Check-then-update lacks `AND UsedAt IS NULL` and an explicit transaction.
  3. **No Cleanup / Prior-Token Invalidation:** Requesting a new token does not invalidate prior unused tokens of the same type for the same user, and no background job purges expired tokens.
  4. **Clock Consistency:** Mixes application `DateTime.UtcNow` (`AccountActivationService.cs:55`, `ActivateAccountEndpoint.cs:93`) with DB `NOW()` (`ActivateAccountEndpoint.cs:110,114`). Standardize on UTC `DateTime.UtcNow` parameters or PostgreSQL `timestamptz` consistently.
  5. **Secret Token Logged to Stdout (`CreateUserEndpoint.cs:184-185`):** Plaintext activation tokens are printed via `Console.WriteLine`. Never log reset or activation tokens in production.

---

## 13. Security Risks and Potential Vulnerabilities

| Severity | Finding | Exact Location | Risk & Impact |
|---|---|---|---|
| **CRITICAL** | **Unauthenticated Production JWT Minting Endpoint** | `Features/Test/jwt/JwtTestEndpoint.cs:15-34` | `GET /api/test/jwt` has `AllowAnonymous()` and signs a valid 10-hour JWT using the production secret for a hardcoded user, completely bypassing authentication on all protected endpoints. |
| **CRITICAL** | **Unauthenticated User Management CRUD Endpoints** | `CreateUserEndpoint.cs:32`, `GetUserEndpoint.cs:26`, `UpdateUserEndpoint.cs:27`, `DeleteUserEndpoint.cs:23` | Any anonymous internet user can dump all users' PII, create arbitrary accounts with Admin roles, hijack existing accounts' emails/roles, or delete all users. |
| **CRITICAL** | **Hardcoded Production DB Credentials & JWT Secret in `appsettings.json`** | `Cycle App/Cycle App/appsettings.json:3,9` | Tracked in git; compromise of repo grants direct PostgreSQL superuser/owner access and ability to forge arbitrary JWTs for any user/role. Must be rotated immediately and moved to environment variables / secret manager. |
| **CRITICAL** | **Broken Role-Based Authorization (Missing Role Claims in JWT)** | `Services/Authentication/JwtService.cs:26-36`, `CurrentUserService.cs:42-46`, `GetDashboardSummaryEndpoint.cs:32-162`, `GetDashboardTicketsEndpoint.cs:79-97`, `GetCycleServiceInfoEndpoint.cs:83-171` | JWT never contains role claims. Dashboards always fail with `403`, and `GetCycleServiceInfoEndpoint` fails open for `Customer` users (leaking Employee-level `CurrentService` data) while breaking `Admin` history. |
| **HIGH** | **Unauthenticated Exposure of Tickets, Cycles, Customers & Demo Leads** | `GetTicketsEndpoint.cs:22`, `GetCyclesEndpoint.cs:22`, `GetDemoRequestsEndpoint.cs:22`, `CreateCycleEndpoint.cs:22`, `CreateCustomerEndpoint.cs:22` | Exposes customer names, phone numbers, emails, addresses, service descriptions, and cycle `QrToken` values publicly; allows anonymous data injection into `Customers` and `Cycles`. |
| **HIGH** | **Missing Authorization / IDOR on Protected Ticket & Misc Endpoints** | `GetTicketById.cs:19-22`, `UpdateTicketEndpoint.cs:23-26`, `CreateTicketEndpoint.cs:25-28`, `Features/Misc/*` | Any authenticated user (including a Customer) can read or modify any ticket, assign tickets, or list all customers, users, and cycles. |
| **HIGH** | **Activation Bypass & Plaintext Token Leakage in `CreateUserEndpoint`** | `CreateUserEndpoint.cs:77, 178-185` | Creates users with `IsActive = TRUE` (contradicting comment) while still creating a 24h activation token and printing the raw token to `Console.WriteLine`. Anyone reading logs within 24h can overwrite the active user's password via `/api/auth/activate`. |
| **HIGH** | **No Rate Limiting Anywhere (Brute Force & Argon2id DoS)** | `Program.cs`, `LoginEndpoint.cs`, `PasswordHashTestEndpoint.cs:20`, `Features/Authentication/Temp.cs:20` | No rate limiting on `/api/auth/login` or `/api/auth/activate`. Worse, two public test endpoints (`/api/test/password-hash` and `/api/test/password-hash-temp`) execute 64 MiB Argon2id hashing on every unauthenticated GET, enabling trivial memory/CPU exhaustion DoS. |
| **MEDIUM** | **Long-Lived Stateless JWT (10h + 5m ClockSkew) with No Revocation** | `appsettings.json:12`, `Program.cs:63-78`, `LoginEndpoint.cs:129` | Compromised tokens, deactivated accounts, or post-password-reset tokens remain valid for up to 605 minutes. Also `LoginEndpoint.cs:129` hardcodes `600`, creating config drift risk. |
| **MEDIUM** | **Swagger UI / OpenAPI Exposed Unconditionally** | `Program.cs:114` | `app.UseSwaggerGen()` runs in Production, advertising all endpoints (including `/api/test/jwt` and anonymous CRUD routes) to attackers. |
| **MEDIUM** | **No HTTPS Redirection / HSTS / Security Headers** | `Program.cs:108-115` | Relies entirely on external reverse proxy for TLS enforcement. |
| **MEDIUM** | **Timing-Based Email Enumeration on Login** | `LoginEndpoint.cs:59-83` | Non-existent/inactive emails return immediately (~1–5ms) while active emails execute Argon2id (~50–200ms). |
| **LOW** | **Non-Atomic Token Redemption & Non-Transactional User Deletion** | `ActivateAccountEndpoint.cs:85-115`, `DeleteUserEndpoint.cs:55-66` | TOCTOU window on `UserTokens.UsedAt`; `DeleteUserEndpoint` deletes `Users` before `UserRoles`/`UserGroups` outside a transaction. |
| **LOW** | **Duplicate Test Class & Unused/Hardcoded Values** | `Features/Authentication/Temp.cs:6`, `BookDemoEndpoint.cs:61`, `Program.cs:83-87` | Duplicate `PasswordHashTestEndpoint` class in `Features/Authentication/Temp.cs`; literal `"SERVICE_CENTER_WHATSAPP_NUMBER"` in `BookDemoEndpoint.cs:61`; startup console logging of JWT secret metadata. |

---

## 14. Reusable Existing Components

For implementing email-based Password Reset and hardening Authentication, the following existing components can be reused directly or extended cleanly:

| Component | File Path | Reusability Assessment |
|---|---|---|
| **`Argon2PasswordHasher` / `IPasswordHasher`** | `Services/Authentication/Argon2PasswordHasher.cs` | **Reuse as-is.** Strong Argon2id (64 MiB, 3 iterations, 4 lanes, 16B salt, constant-time verify). |
| **`UserTokens` Database Table** | Referenced in `AccountActivationService.cs:31-46` & `ActivateAccountEndpoint.cs:57-66` | **Reuse as-is** by inserting rows with `TokenType = 'PasswordReset'` (ensuring indexes on `TokenHash` and `(UserId, TokenType)` exist in PostgreSQL). |
| **CSPRNG + SHA-256 Token Hashing Pattern** | `Services/Authentication/AccountActivationService.cs:22-27` | **Generalize into a shared `IUserTokenService`** (supporting `AccountActivation` and `PasswordReset`, using **Base64Url** encoding, configurable TTL, prior-token invalidation, and atomic single-use redemption). |
| **`IDbConnectionFactory` / Dapper Pipeline** | `Data/DbConnectionFactory.cs` | **Reuse as-is** (use explicit `NpgsqlTransaction` for multi-statement token redemption + password update). |
| **FastEndpoints + FluentValidation Pattern** | `Features/Authentication/ActivateAccount/ActivateAccountValidator.cs` | **Reuse pattern** for `ForgotPasswordValidator` and `ResetPasswordValidator`. |
| **JWT Settings & Service** | `Services/Authentication/JwtSettings.cs`, `JwtService.cs` | **Extend** to include role claims (`ClaimTypes.Role`), `jti`, `iat`, optional `SecurityStamp`, and return `(Token, ExpiresAt)` from a single source of truth so `LoginEndpoint` stops hardcoding `600`. |

---

## 15. Recommended Improvements

### Priority 0 — Immediate Emergency Remediations (Before Any Public Deployment)
1. **Remove all test/temp endpoints from production builds** (`Features/Test/*` and `Features/Authentication/Temp.cs`) — especially **`GET /api/test/jwt`** (`JwtTestEndpoint.cs`) and the Argon2id hash endpoints.
2. **Rotate all exposed secrets immediately** (Neon PostgreSQL credentials and the JWT HS256 signing key in `appsettings.json`), purge them from git history if shared, and load them solely from environment variables / secret management (`UserSecrets` locally).
3. **Remove `AllowAnonymous()`** from all 9 improperly exposed business/admin endpoints (`POST/GET/PUT/DELETE /api/users`, `POST /api/customers`, `POST/GET /api/cycles`, `GET /api/tickets`, `GET /api/demo-requests`).
4. **Restrict Swagger (`app.UseSwaggerGen()`)** to `app.Environment.IsDevelopment()`.

### Priority 1 — Fix Authentication & RBAC Architecture
5. **Emit Role Claims in `JwtService.GenerateToken`:** Pass the user's active role names from `LoginEndpoint.cs:98-105` into `IJwtService.GenerateToken(...)` as multiple `ClaimTypes.Role` claims; update `ICurrentUserService` to expose `IReadOnlyList<string> Roles` and `bool IsInRole(string role)`.
6. **Enforce Declarative Endpoint-Level RBAC:** Add FastEndpoints `Roles("Admin")` on `/api/users*`, `Roles("Admin", "Employee")` on `/api/dashboard/*`, `/api/demo-requests` (`GET`), `/api/tickets*` management, and `/api/misc/*` administrative lookups, plus ownership checks (IDOR protection) for `Customer` endpoints.
7. **Fix `LoginEndpoint.cs:129` Expiration Drift & `ClockSkew`:** Return `(string AccessToken, DateTime ExpiresAt)` directly from `IJwtService.GenerateToken` using `_jwtSettings.ExpirationMinutes`, and set `ClockSkew = TimeSpan.Zero` (or 30 seconds) in `Program.cs:63-78`.
8. **Fix `CreateUserEndpoint.cs:77` Activation Bug:** Set `IsActive = FALSE` if email-based activation is intended, stop printing raw tokens to `Console.WriteLine`, and send the activation link via the new `IEmailService`.

### Priority 2 — Implement Email Service & Password Reset Safely
9. **Add `IEmailService`** backed by MailKit (SMTP) or a transactional email API (SendGrid/Resend/SES) with config via environment variables and an allowlisted `FrontendBaseUrl`.
10. **Implement `POST /api/auth/forgot-password` and `POST /api/auth/reset-password`** using a shared `UserTokens` service (`TokenType = 'PasswordReset'`, Base64Url 32-byte random tokens, SHA-256 hashed storage, 15–30 min TTL, atomic `UPDATE ... WHERE UsedAt IS NULL`, generic anti-enumeration responses, and `Argon2PasswordHasher`).
11. **Add ASP.NET Core Rate Limiting (`AddRateLimiter` / `UseRateLimiter`)** across `/api/auth/login`, `/api/auth/activate`, `/api/auth/forgot-password`, `/api/auth/reset-password`, and `/api/demo-requests`.
12. **Add Session/JWT Invalidation & Refresh Tokens:** Shorten JWT access token lifetime (e.g., 15–30 min), introduce `SecurityStamp` validation (or refresh token rotation in `UserTokens`) so password resets and account deactivations immediately revoke active sessions.
13. **Version-Control Database Schema:** Add repeatable SQL migrations (e.g., DbUp, FluentMigrator, or Flyway) to the repository so `Users`, `UserTokens`, indexes, and `timestamptz` column types are auditable and deterministic.

---

## 16. Final Findings and Conclusion

The `Cycle App` backend has a clean, modern vertical-slice structure (`FastEndpoints` + `Dapper` + `Argon2id` + `JwtBearer`) and already possesses core cryptographic building blocks (`Argon2PasswordHasher` and a typed, SHA-256-hashed `UserTokens` table) that make **implementing email-based password reset completely feasible** once an email delivery service is added.

However, the current codebase is **not production-ready from a security standpoint**. Leftover development shortcuts—most critically `GET /api/test/jwt` (unauthenticated JWT issuance), `AllowAnonymous()` on all user management and core read/write endpoints, hardcoded database and JWT secrets in `appsettings.json`, and the complete omission of role claims from generated JWTs—currently undermine authentication and authorization across the entire API. Addressing the Priority 0 and Priority 1 security defects should take immediate precedence alongside or ahead of introducing password reset.

### Final Summary Table

| Investigation Area | Status | Finding |
|---|---|---|
| **Forgot Password** | **Missing** | No endpoint, service, DTO, or handler exists anywhere in the solution. |
| **Reset Password** | **Missing** | No endpoint or service exists; `UpdateUserEndpoint` does not update `PasswordHash`. High feasibility using existing `UserTokens` + `Argon2PasswordHasher` once email delivery is added. |
| **Email Service** | **Missing** | No SMTP, MailKit, SendGrid, or email service/configuration exists (`Cycle App.csproj`, `Services/`, `appsettings.json`). Only `WhatsAppService` (URL builder) exists. |
| **ActivateAccount** | **Confirmed: Incomplete User Onboarding / Password-Set Flow** | `POST /api/auth/activate` validates a 24h SHA-256-hashed `AccountActivation` token in `UserTokens`, sets `Users.PasswordHash` (Argon2id) & `IsActive = TRUE`, and marks `UsedAt`. Sends no email (raw token logged via `Console.WriteLine` in `CreateUserEndpoint.cs:184-185`) and is bypassed because `CreateUserEndpoint.cs:77` inserts `IsActive = TRUE`. Distinct from password reset. |
| **JWT Generation** | **Exists (Incomplete Claims)** | Implemented in `JwtService.GenerateToken` (`Services/Authentication/JwtService.cs:26-54`) using HS256 (`sub`, `email`, `name`, `exp`, `iss`, `aud`). Omits `Role`, `jti`, and `iat` claims. Hardcoded secret in `appsettings.json:9`. |
| **JWT Expiration** | **Exists (600 Minutes / 10 Hours)** | Configured in `appsettings.json:12` as `"ExpirationMinutes": 600` (10 hours) using `DateTime.UtcNow.AddMinutes(...)` (`JwtService.cs:49-50`). `LoginEndpoint.cs:129` hardcodes `600` independently (drift risk). Default 5-minute `ClockSkew` extends effective lifetime to 605 minutes. |
| **JWT Validation** | **Exists** | Configured in `Program.cs:59-79` (`AddJwtBearer`) with `ValidateIssuer`, `ValidateAudience`, `ValidateLifetime`, and `ValidateIssuerSigningKey` all `true`. `ClockSkew` is not explicitly set (5 min default). |
| **Refresh Token** | **Missing** | No refresh-token generation, storage, endpoint, or JWT revocation mechanism exists. Password changes and account deactivations do not invalidate active JWTs. |
| **Endpoint Security** | **Insecure** | 17 of 33 endpoints have `AllowAnonymous()`, including all `/api/users*` CRUD endpoints, `GET /api/tickets`, `GET /api/cycles`, `GET /api/demo-requests`, `POST /api/customers`, `POST /api/cycles`, and **`GET /api/test/jwt`** (critical unauthenticated JWT minting bypass). |
| **Role-Based Authorization** | **Missing / Broken** | Zero endpoints use FastEndpoints `Roles()`/`Policies()`. The 3 endpoints manually checking `_currentUser.Role` (`GetDashboardSummaryEndpoint`, `GetDashboardTicketsEndpoint`, `GetCycleServiceInfoEndpoint`) are broken because JWTs contain no role claims (`CurrentUserService.Role` is always `null`). |
