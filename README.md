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
