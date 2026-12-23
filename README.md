# Orphanage Meals

A donation website for a restaurant that feeds orphans in Cameroon.
Donors pay by Orange Money, MTN Mobile Money or PayPal, can show their name or stay
anonymous, and donations are listed publicly with a daily total. An admin area
manages the data.

| Folder | What it is |
|---|---|
| `backend/` | Python Flask API |
| `frontend_orphanage/` | Flutter app (Web + Android) |

## Requirements

- Python 3.11+
- Flutter SDK (stable)

## Backend (Windows PowerShell)

### First setup

```powershell
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env      # then set SECRET_KEY in .env
flask db upgrade                 # create the database tables
flask seed                       # optional: 30 sample donations + daily goal
```

`flask seed` refuses to run on a database that already has donations.
Use `flask seed --reset` to delete all donations and daily totals first.

### Run

```powershell
cd backend
.\venv\Scripts\Activate.ps1
python run.py
```

The API listens on http://127.0.0.1:5000.

### Tests

```powershell
cd backend
.\venv\Scripts\Activate.ps1
pytest
```

The tests use an in-memory SQLite database; they never touch `dev.db`.

### Configuration (`backend/.env`)

| Variable | Meaning |
|---|---|
| `APP_ENV` | `development`, `production` or `testing` |
| `SECRET_KEY` | Long random string. Required in production. |
| `DATABASE_URL` | Empty = SQLite `backend/dev.db`. PostgreSQL: `postgresql://user:pass@host:5432/db` |
| `PAYMENT_PROVIDER` | `fake` for development. Refused in production. |
| `CORS_ORIGINS` | Comma-separated origins allowed to call the API from a browser |

Switching to PostgreSQL only means changing `DATABASE_URL`, then running `flask db upgrade`.

## API

All responses are JSON. Errors always look like:

```json
{ "error": "Message en français" }
```

Validation errors (400) add the problem for each field:

```json
{ "error": "Données invalides.", "fields": { "amount": ["Le montant doit être compris entre 100 et 5 000 000 FCFA."] } }
```

| Code | Meaning |
|---|---|
| 400 | Invalid input |
| 404 | Not found (or `simulate-pay` when the provider is not `fake`) |
| 405 | Wrong HTTP method |
| 409 | Not allowed in the donation's current state |
| 429 | Too many donations created from the same IP (limit: 10 per minute) |
| 500 | Server error (details are logged, never returned) |

Amounts are whole FCFA (XAF). Dates are ISO 8601 in UTC (`...Z`).
"Today" means today in Cameroon (Africa/Douala).

### `GET /api/health`

```json
{ "status": "ok" }
```

### `POST /api/donations`: start a donation

Rules: `amount` is an integer from 100 to 5,000,000. `method` is `orange`, `mtn` or `paypal`.
`phone` is required for `orange` and `mtn`: 9 digits starting with 6, with or without `+237`.

```http
POST /api/donations
Content-Type: application/json

{ "amount": 2000, "method": "orange", "phone": "+237 677 12 34 56" }
```

`201 Created`

```json
{ "id": 31, "reference": "DON-e6cf92e4994c42f08e37dbce7ef2bed1", "status": "pending" }
```

### `GET /api/donations/<reference>/status`: payment status

Polled by the app while the donor confirms on their phone. Returns only the
status: no amount, phone or name.

```http
GET /api/donations/DON-e6cf92e4994c42f08e37dbce7ef2bed1/status
```

`200 OK`

```json
{ "reference": "DON-e6cf92e4994c42f08e37dbce7ef2bed1", "status": "pending" }
```

### `POST /api/donations/<reference>/simulate-pay`: fake payment (development only)

Confirms the payment through the fake payment service. Calling it again changes nothing.
Returns 404 unless `PAYMENT_PROVIDER=fake`.

```http
POST /api/donations/DON-e6cf92e4994c42f08e37dbce7ef2bed1/simulate-pay
```

`200 OK`

```json
{ "id": 31, "reference": "DON-e6cf92e4994c42f08e37dbce7ef2bed1", "status": "confirmed" }
```

### `PATCH /api/donations/<id>/donor`: show a name or stay anonymous

Only for confirmed donations (otherwise `409`). Send either `donor_name`
(2 to 40 letters, spaces, hyphens, apostrophes) or `{"is_anonymous": true}`.

```http
PATCH /api/donations/31/donor
Content-Type: application/json

{ "donor_name": "Aïssatou Bello" }
```

`200 OK`

```json
{ "id": 31, "display_name": "Aïssatou Bello", "is_anonymous": false }
```

### `GET /api/donations?limit=20&before=<id>`: public list

Confirmed donations, newest first. `limit` defaults to 20 (maximum 50).
For the next page, pass the returned `next_before` as `before`. `next_before`
is `null` on the last page. Phone numbers are never returned.

```http
GET /api/donations?limit=2
```

`200 OK`

```json
{
  "items": [
    { "id": 31, "display_name": "Aïssatou Bello", "amount": 2000, "method": "orange", "confirmed_at": "2026-12-18T15:25:45Z" },
    { "id": 30, "display_name": "Anonyme", "amount": 500, "method": "mtn", "confirmed_at": "2026-12-18T15:16:38Z" }
  ],
  "next_before": 30
}
```

### `GET /api/stats/today`: today's total

Read from the `daily_totals` summary table, never computed with `SUM()` over all donations.

```http
GET /api/stats/today
```

`200 OK`

```json
{ "date": "2026-12-18", "total_amount": 46500, "donor_count": 8, "daily_goal": 50000 }
```

### Try it

Import [`backend/api_collection.json`](backend/api_collection.json) into Postman or
Thunder Client. Run "Create donation" first: it saves the `reference` and `id`
for the other requests.

## Admin API (`/api/admin`)

### Setup

```bash
cd backend
# 1. Secrets in backend/.env (see .env.example for how to generate them)
#    JWT_SECRET_KEY=...         signs the tokens
#    TOTP_ENCRYPTION_KEY=...    encrypts the 2FA secrets in the database
flask db upgrade               # apply the migrations
flask rebuild-daily-totals     # once, fills the per-method totals for old donations
flask create-admin             # asks for email, password (min. 10 chars) and role
```

Other commands:

| Command | What it does |
|---|---|
| `flask seed` | Demo data, plus `admin@example.com` (admin) and `viewer@example.com` (viewer). The passwords are printed in the terminal only. |
| `flask reset-admin-2fa <email>` | Turns 2FA off for someone who lost their phone. |
| `flask deactivate-admin <email>` | Blocks an account at once, even with a valid token. |
| `flask prune-token-blocklist` | Deletes revoked tokens that have expired anyway. |

**Turning on 2FA:** log in, call `POST /auth/2fa/setup`, scan the QR code with an authenticator app (Google Authenticator, Authy, ...), then send a code to `POST /auth/2fa/verify`. From then on, login needs the password **and** a 6-digit code.

### Roles

| Role | Can do |
|---|---|
| `viewer` | Read: donations, detail, CSV export, stats, settings, own profile and 2FA. |
| `admin` | Everything a viewer can, plus hide/unhide names, change settings, read the audit log, manage admins. |

Every route needs `Authorization: Bearer <access_token>`. No token, a bad or expired token, or a revoked one → `401`. Wrong role → `403 {"error": "Vous n'avez pas les droits pour cette action."}`. Roles and `is_active` are read from the database on every request, so a change takes effect at once.

### Auth

`POST /auth/login` (5 per minute per IP)
```json
{"email": "admin@example.com", "password": "...", "totp_code": "123456"}
```
→ `200 {"access_token": "...", "refresh_token": "...", "admin": {"id": 1, "email": "admin@example.com", "role": "admin", "is_active": true, "totp_enabled": true, "last_login_at": "..."}}`
→ `200 {"requires_2fa": true}` when 2FA is on and no code was sent
→ `401 {"error": "Email ou mot de passe incorrect."}` for an unknown email, a wrong password or an inactive account. The same message for all of them, so nobody can find out which emails exist.
→ `423 {"error": "Compte bloqué pendant 15 minutes. Réessayez plus tard."}` after 5 failures, and while the lock lasts. (Trade-off: this tells someone who failed 5 times that the email exists; the lock still stops password guessing.)
→ `401 {"error": "Code de vérification invalide."}` for a wrong 2FA code (it counts as a failure).

| Endpoint | Body | Response |
|---|---|---|
| `POST /auth/refresh` (send the **refresh** token) | — | `{"access_token": "..."}` |
| `POST /auth/logout` | `{"refresh_token": "..."}` (optional) | `{"message": "Déconnecté."}`. Both tokens stop working. |
| `GET /auth/me` | — | the `admin` object |
| `POST /auth/2fa/setup` | — | `{"secret": "...", "provisioning_uri": "otpauth://...", "qr_code_svg": "data:image/svg+xml;base64,..."}`. `409` if already on. |
| `POST /auth/2fa/verify` | `{"code": "123456"}` | `{"totp_enabled": true}` |
| `POST /auth/2fa/disable` | `{"password": "...", "code": "123456"}` | `{"totp_enabled": false}` |

Access tokens last 15 minutes, refresh tokens 7 days.

### Donations

`GET /donations?date_from=2026-12-01&date_to=2026-12-31&status=confirmed&method=orange&reference=DON-...&min_amount=1000&max_amount=50000&limit=50&before=<id>`

All filters are optional. Dates are Cameroon days. `limit` is at most 100.
```json
{
  "items": [{
    "id": 42, "reference": "DON-20261222-AB12CD", "amount": 5000, "currency": "XAF",
    "method": "orange", "status": "confirmed", "phone": "6XX XX XX 45",
    "donor_name": "Awa Bello", "anonymous": false, "name_hidden": false,
    "hidden_by_admin_id": null, "public_name": "Awa Bello",
    "created_at": "2026-12-22T09:15:00+00:00", "confirmed_at": "2026-12-22T09:15:40+00:00"
  }],
  "next_before": 41
}
```
Admins see the real name, even for anonymous donors (`anonymous: true`); `public_name` is what the website shows. Phones are always masked.

| Endpoint | Role | Response |
|---|---|---|
| `GET /donations/<id>` | any | one donation, as above; `404` if missing |
| `PATCH /donations/<id>/hide-name` | admin | the donation with `name_hidden: true`. The public list now shows "Anonyme". |
| `PATCH /donations/<id>/unhide-name` | admin | the donation with `name_hidden: false` |
| `GET /donations/export.csv?date_from=...&date_to=...` | any | CSV file (UTF-8, Excel-friendly). Both dates required, at most 1 year (`400` otherwise). Columns: `id, reference, created_at, confirmed_at, amount, currency, method, status, phone, donor_name, anonymous, name_hidden`. |

### Stats, settings, audit, admins

`GET /stats` (any role), read from the daily totals:
```json
{
  "today": {"date": "2026-12-22", "total_amount": 11500, "donor_count": 2},
  "yesterday": {"date": "2026-12-21", "total_amount": 2000, "donor_count": 1},
  "this_month": {"from": "2026-12-01", "total_amount": 227000, "donor_count": 34},
  "all_time": {"total_amount": 227000, "donor_count": 34},
  "by_method_this_month": {"orange": {"total_amount": 120000, "donor_count": 18}, "mtn": {...}, "paypal": {...}},
  "last_30_days": [{"date": "2026-11-23", "total_amount": 0, "donor_count": 0}, ...]
}
```

| Endpoint | Role | Body | Response |
|---|---|---|---|
| `GET /settings` | any | — | `{"daily_goal": 50000}` |
| `PUT /settings` | admin | `{"daily_goal": 60000}` (1 000 – 100 000 000) | `{"daily_goal": 60000}` |
| `GET /audit-logs?admin_id=1&action=login_failed&limit=50&before=<id>` | admin | — | `{"items": [{"id", "admin_id", "action", "target_type", "target_id", "details", "ip_address", "created_at"}], "next_before"}` |
| `GET /admins` | admin | — | `{"items": [admin, ...]}` |
| `POST /admins` | admin | `{"email", "password", "role"}` | `201` + admin; `409` if the email exists |
| `PATCH /admins/<id>` | admin | `{"role": "viewer"}` and/or `{"is_active": false}` | admin; `400` if you try it on yourself |

**Audit log:** logins (success and failure), lockouts, logouts, 2FA changes, hide/unhide, settings changes, CSV exports, and admin creation and changes are recorded with the IP address. Entries can't be changed or deleted, not even from code.

## Admin dashboard (Flutter Web)

The admin area lives at **`/admin`** on the website. It's built for a computer screen and also works on a tablet (768 px and wider). On the Android app, admin addresses only show "L'espace admin est disponible sur le site web".

### Log in

1. Create an account (see "Admin API → Setup"): `flask create-admin`, or `flask seed` for the demo accounts `admin@example.com` (admin) and `viewer@example.com` (viewer). Their passwords are printed in the terminal.
2. Start the backend (`python run.py`) and the app (`flutter run -d chrome --web-port 3001`), then open http://localhost:3001/admin.
3. Enter your email and password. If 2FA is on, a second screen asks for the 6-digit code.

After 5 wrong attempts the account is blocked for 15 minutes, and the page says so. You're logged out automatically after **30 minutes without activity**, or when your session can't be renewed ("Session expirée").

### Turn on 2FA

**Mon compte → Activer la 2FA.** Scan the QR code with Google Authenticator, Authy or a similar app (or type the key shown under it), then enter a code to confirm. To turn it off, use **Désactiver**: it asks for your password and a current code. If someone loses their phone, run `flask reset-admin-2fa <email>` on the server.

### Pages

| Page | What it does |
|---|---|
| **Tableau de bord** | Today, yesterday, this month and all-time totals; a 30-day chart (hover for the amount); the split by payment method this month; today's progress toward the daily goal. Refreshes every 60 s, or with "Actualiser". |
| **Dons** | Every donation, filtered by dates, status, method, reference and amount. The filters are part of the address, so a filtered view can be bookmarked. Badges show "Anonyme" and "Nom masqué". Click a row for the details, where admins can hide or show the donor's name on the public site. "Exporter CSV" downloads the current filters (a period of 1 year maximum). |
| **Paramètres** | The daily goal (1 000 – 100 000 000 FCFA). |
| **Journal d'audit** | Who did what and when, from which IP. Filters by admin and action. *Admins only.* |
| **Administrateurs** | Add an account (with a temporary password), change a role, deactivate or reactivate. You can't change your own account here. *Admins only.* |
| **Mon compte** | Your email and role, and 2FA. |

### Roles

- **Administrateur:** sees and does everything.
- **Lecteur (viewer):** read only. Doesn't see the write buttons (hide name, save settings) or the audit log and admins pages. Even if a viewer opened them some other way, the API would refuse (403).

### How the session works

- The access token (15 min) is kept **in memory only**. The refresh token (7 days) is kept with `flutter_secure_storage`, so a page reload doesn't ask you to log in again. On the web this storage can't be fully protected from code running on the page; see the comment in `lib/features/admin/data/token_store.dart`.
- When the API answers 401, the app renews the access token once and replays the request. If several requests fail together, they share a single renewal. If renewal fails, you're sent back to the login page.

## Frontend (Flutter Web + Android)

Start the backend first (see above). Then:

```powershell
cd frontend_orphanage
flutter pub get
```

### Chrome

```powershell
flutter run -d chrome --web-port 3001
```

Use a fixed port that is listed in `CORS_ORIGINS` (`backend/.env`): the API
only accepts browser requests from those origins. The `.env` allows 3000 and 3001.
The home page shows **Statut de l'API : Connecté** when the app reaches the API.

### Android emulator

Start an emulator (Android Studio → Device Manager), then:

```powershell
flutter run
```

On the emulator, `localhost` means the emulator itself. The app automatically
uses `http://10.0.2.2:5000`, which is the emulator's address for your computer.
Plain HTTP is allowed for local addresses in debug builds only
(`android/app/src/debug/res/xml/network_security_config.xml`).

### Another API address

```powershell
flutter run -d chrome --web-port 3001 --dart-define=API_BASE_URL=http://192.168.1.20:5000
```

Use this for a real phone on the same Wi-Fi (your computer's IP), or for the production API.

### Checks

```powershell
flutter analyze
flutter test
```

### Folder structure (`frontend_orphanage/lib/`)

| Folder | Contents |
|---|---|
| `main.dart`, `app.dart` | Startup, theme, routes (`/`, `/donate`, `/admin`, 404 page) |
| `core/` | Shared building blocks: config (API URL), theme (colours, fonts), French texts, formatters, responsive helpers, `ApiClient` |
| `features/<feature>/data/` | Models (`fromJson`), repository (API calls), Riverpod providers |
| `features/<feature>/presentation/` | Pages and widgets for that feature |
| `shared/widgets/` | Widgets used by every page: header, footer, `PageShell`, buttons, loading and error views |

Data flows in one direction: **widget → provider → repository → ApiClient → Flask API**.
Colours, texts and URLs are only defined in `core/`.
