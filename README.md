# CampusConnect (Backend + Flutter Frontend)

Combined monorepo containing the Laravel 13 REST API (`backend/`) and the Flutter application (`frontend/`), pre-configured for unified deployment on Railway.

## Project Structure

- `backend/` — Laravel 13 API (Sanctum auth, MySQL/SQLite, `/api/v1/*`)
- `frontend/` — Flutter app (`lib/core/constants/api_constants.dart` automatically uses `Uri.base.origin/api/v1` in release web builds, `http://10.0.2.2:8000/api/v1` on Android emulator, and `http://127.0.0.1:8000/api/v1` in local debug)
- `Dockerfile` — Multi-stage build that compiles Flutter Web (`frontend/`) and serves it alongside the Laravel API (`backend/`) behind Nginx + PHP-FPM
- `docker/` — Nginx config template and container startup script (`start.sh`)
- `railway.json` — Railway build & `/api/v1/health` healthcheck configuration

## Local Development

### Backend
```bash
cd backend
composer install
php artisan migrate --seed
php artisan serve
```

### Frontend
```bash
cd frontend
flutter pub get
flutter run
```

To point a mobile or desktop Flutter build at a deployed Railway backend:
```bash
flutter build apk --dart-define=BASE_URL=https://your-app.up.railway.app/api/v1
```

## Deploy to Railway

1. Push this repository to GitHub (or use `railway up` from the project root if using the Railway CLI).
2. In Railway, create a **New Project** -> **Deploy from GitHub repo** and select this repository.
3. Add a **MySQL** database service to the same Railway project.
4. In your app service **Variables**, set:
   - `APP_ENV=production`
   - `APP_DEBUG=false`
   - `APP_KEY=` (generate with `php artisan key:generate --show`, or leave unset to auto-generate on boot)
   - `APP_URL=https://${{RAILWAY_PUBLIC_DOMAIN}}`
   - `DB_CONNECTION=mysql`
   - `DB_URL=${{MySQL.MYSQL_URL}}`
   - `SEED_DATABASE=true` (optional, for initial demo data; remove or set to `false` after first deploy)
5. Railway will build using `Dockerfile` and expose both the Flutter Web app (`/`) and the Laravel API (`/api/v1/*`) on the same public URL.
