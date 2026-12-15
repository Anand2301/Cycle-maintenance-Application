# Client Demo Guide — Local Demonstration Workflow

> **Important:** Use **isolated local databases (`cycle_maintenance_dev`) and synthetic demonstration accounts only**. Never connect a demo session to Neon production or send real customer emails.

---

## 1. Local Demo Startup Checklist

1. **Start Local PostgreSQL 16 (`127.0.0.1:5435`):**
   ```bash
   PG16_BIN="$(brew --prefix postgresql@16)/bin"
   "$PG16_BIN/pg_ctl" -D "$HOME/Library/Application Support/cycle-maintenance-pg16/data" \
     -l "$HOME/Library/Application Support/cycle-maintenance-pg16/logfile" \
     -o "-p 5435 -h 127.0.0.1" start
   "$PG16_BIN/pg_isready" -h 127.0.0.1 -p 5435
   ```
2. **(Optional) Local SMTP Sink (`127.0.0.1:2525`):**
   Use a local SMTP sink during demo if demonstrating password-reset or activation emails without external SMTP delivery.
3. **Start Backend API (`http://localhost:5277`):**
   ```bash
   cd "Cycle App/Cycle App"
   dotnet run --urls http://localhost:5277
   ```
   Verify `GET http://localhost:5277/health` returns `200 OK` (`{"status":"healthy"}`).
4. **Start Angular Frontend (`http://localhost:4200`):**
   Ensure local `public/config.json` points to `http://localhost:5277` (keep uncommitted for local dev):
   ```bash
   npm start
   ```

---

## 2. Recommended Client Demo Script

1. **Authentication & Security:**
   - Visit `http://localhost:4200/services` while logged out → confirm redirect to `/admin/login?returnUrl=%2Fservices`.
   - Submit invalid credentials → confirm `401`, `"Signing In..."` clears, and safe error banner appears.
   - Sign in as **Admin** (synthetic demo Admin account) → lands on `/services`; open `/dashboard` to show live summary metrics.
2. **Customer & Bicycle Registration:**
   - Navigate to `/customers` → register a new synthetic customer (`Name`, `PhoneNumber`, optional `Email`).
   - Navigate to `/bicycles` → register a bicycle with **separate `Brand`, `Model`, and `SerialNumber`** linked to the new customer.
   - Demonstrate Admin-only **Deactivate** action (and open-ticket `409 Conflict` protection once a ticket exists).
3. **Service Ticket Lifecycle & Atomic Completion:**
   - Navigate to `/services/new` → select customer, bicycle, priority, description, and assign an eligible Technician (`Assigned`).
   - Progress ticket through `In Progress → Quality Check → Ready for Collection`.
   - Click **Complete & Lock** → enter `FinalAmount` (manually entered, `0` or positive with max 2 decimals) and `Diagnosis` → confirm ticket locks permanently (Edit/Complete/Cancel buttons hidden).
4. **Cancellation & Immutable Service History:**
   - Create a second ticket and demonstrate **Admin Cancel** with a mandatory reason.
   - Open `/service-history` → confirm the completed ticket snapshot (`CustomerName`, `BicycleBrand/Model`, `FinalAmount`) is displayed and immutable.
5. **Technician Role & PII Masking:**
   - Sign in as **Technician** (synthetic demo Technician account):
     - `/technicians` redirects to `/services` (`adminGuard`).
     - `/services` hides Admin-only Cancel buttons and restricts view to assigned tickets.
     - `/service-history` masks customer phone numbers (`Masked`).
6. **Customer Account Restriction:**
   - Customer accounts have no staff portal access and receive `403 Forbidden` on staff APIs.
