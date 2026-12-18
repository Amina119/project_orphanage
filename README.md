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

## Run the backend (Windows PowerShell)

```powershell
cd backend
python -m venv venv
.\venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
python app.py
```

Check it works: open http://127.0.0.1:5000/api/health. You should see `{"status": "ok"}`.

## Run the frontend

```powershell
cd frontend_orphanage
flutter pub get
flutter run -d chrome
```

For Android, start an emulator first, then run `flutter run`.

Run the tests with `flutter test`.
