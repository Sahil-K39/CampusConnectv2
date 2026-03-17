# CampusConnect Backend Deployment

This backend is now prepared to run on any host that can run a Docker container or a Node.js service.

## What you need

1. A hosted MongoDB database.
2. A public HTTPS URL for the backend, such as `https://api.yourdomain.com`.
3. A persistent disk mounted for uploads.
4. Your production secrets:
   - JWT secrets
   - Groq API key
   - Cashfree keys if you want payments live
   - Firebase Admin credentials if you want push notifications live

## Production environment

Copy [`.env.production.example`](/C:/CODEX/Campusconnect/CampusConnect-v2/backend/.env.production.example) and fill in the real values.

Important values:

- `MONGO_URI`: use your hosted MongoDB connection string.
- `BACKEND_URL`: your public backend URL, without `/api`.
- `CLIENT_URLS`: comma-separated frontend origins that may call the API.
- `UPLOAD_DIR`: a mounted persistent directory, such as `/data/uploads`.
- `COOKIE_SAME_SITE=none`: needed when the web app and API use different domains.
- `TRUST_PROXY=1`: needed behind most reverse proxies.

## Docker deployment

Build:

```bash
docker build -t campusconnect-backend .
```

Run:

```bash
docker run -d \
  --name campusconnect-backend \
  --env-file .env.production \
  -p 5000:5000 \
  -v campusconnect_uploads:/data/uploads \
  campusconnect-backend
```

## Mobile app after deployment

Build the Android app against your public API:

```bash
cd mobile
flutter build apk --release --dart-define API_BASE_URL=https://api.yourdomain.com/api
```

If you already installed the app, you can also open `Profile > Connection > Set URL` and enter your public API URL directly.

## Web app after deployment

Set [`.env.example`](/C:/CODEX/Campusconnect/CampusConnect-v2/frontend/.env.example) values like this in your deployed frontend environment:

```env
VITE_API_URL=https://api.yourdomain.com/api
VITE_GOOGLE_CLIENT_ID=your_google_client_id
```

## Notes

- Uploaded images are still stored on the backend host, so the host needs persistent storage.
- If you scale to multiple backend instances later, move uploads to object storage.
- Push notifications require the Firebase Admin service account on the backend.
