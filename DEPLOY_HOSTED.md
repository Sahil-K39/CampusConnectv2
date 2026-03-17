# Hosted Deployment Guide

Use this setup if you want CampusConnect to work while your PC is off.

## Recommended free stack

- Frontend: Netlify
- Backend API: Koyeb Hobby Free
- Database: MongoDB Atlas Free
- Android app: build against the public backend URL

## 1. MongoDB Atlas

Create a free Atlas cluster and keep the connection string for:

- `MONGO_URI`

Also allow your app host to connect. During setup, Atlas can be opened to `0.0.0.0/0` for testing, then tightened later.

## 2. Backend on Koyeb

The backend in `backend/` is already Docker-ready.

In Koyeb:

1. Create a new Web Service from your GitHub repo.
2. Choose the repo:
   `https://github.com/Sahil-K39/CampusConnect.git`
3. Set the service root to:
   `backend`
4. Use the Dockerfile in `backend/Dockerfile`
5. Add these environment variables:

```env
NODE_ENV=production
HOST=0.0.0.0
PORT=5000
TRUST_PROXY=1
COOKIE_SAME_SITE=none
MONGO_URI=your_atlas_uri
JWT_SECRET=your_jwt_secret
JWT_REFRESH_SECRET=your_refresh_secret
CLIENT_URLS=https://your-netlify-site.netlify.app
GROQ_API_KEY=optional
CASHFREE_ENV=PRODUCTION
CASHFREE_APP_ID=
CASHFREE_SECRET_KEY=
FIREBASE_SERVICE_ACCOUNT_JSON=
FIREBASE_PROJECT_ID=
FIREBASE_CLIENT_EMAIL=
FIREBASE_PRIVATE_KEY=
FIREBASE_STORAGE_BUCKET=
```

Notes:

- `BACKEND_URL` can be left blank on Koyeb. The backend now falls back to `KOYEB_PUBLIC_DOMAIN` automatically.
- Health check path:
  `/api/health`

When deployed, your API URL will look like:

- `https://your-service-name.koyeb.app`

Verify:

- `https://your-service-name.koyeb.app/api/health`

## 3. Frontend on Netlify

Your repo already has `netlify.toml`.

In Netlify:

1. Import the GitHub repo.
2. Netlify will build from `frontend` and publish `frontend/dist`.
3. Set:

```env
VITE_API_URL=https://your-service-name.koyeb.app/api
VITE_GOOGLE_CLIENT_ID=your_google_client_id
```

4. Redeploy the site.

## 4. Android app

Once Koyeb is live, build the Android app against the public API:

```bash
cd mobile
flutter build apk --release --dart-define API_BASE_URL=https://your-service-name.koyeb.app/api
```

## 5. Important limitation

This backend still stores uploaded images on the app filesystem. That is acceptable for basic testing, but free hosts are not ideal long term for file persistence. Existing app flows can run, but durable production uploads are better moved to object storage later.

## Files already prepared

- `netlify.toml`
- `backend/Dockerfile`
- `backend/.env.production.example`
- `backend/DEPLOY.md`
