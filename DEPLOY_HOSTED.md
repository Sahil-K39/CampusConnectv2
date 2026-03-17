# Hosted Deployment Guide

Use this setup if you want CampusConnect to work when your PC is off.

## Recommended stack

- Frontend: Netlify
- Backend API: Render
- Database: MongoDB Atlas
- Android app: build against the public backend URL

## 1. Database

Create a MongoDB Atlas cluster and copy its connection string into:

- `MONGO_URI`

## 2. Backend on Render

This repo now includes [render.yaml](/C:/CODEX/Campusconnect/CampusConnect-v2/render.yaml) and backend deployment files in [backend](/C:/CODEX/Campusconnect/CampusConnect-v2/backend).

In Render:

1. Create a new Blueprint service from this GitHub repo.
2. Render will read [render.yaml](/C:/CODEX/Campusconnect/CampusConnect-v2/render.yaml).
3. Fill in the secret env vars marked `sync: false`.
4. Set `BACKEND_URL` to your final Render API URL or custom domain.
5. Set `CLIENT_URLS` to your Netlify site URL.

When deployed, verify:

- `https://your-render-domain/api/health`

## 3. Frontend on Netlify

This repo now includes [netlify.toml](/C:/CODEX/Campusconnect/CampusConnect-v2/netlify.toml), so Netlify can build from the repo root and publish the Vite app from `frontend/dist`.

In Netlify:

1. Import the GitHub repo.
2. Netlify will use [netlify.toml](/C:/CODEX/Campusconnect/CampusConnect-v2/netlify.toml).
3. Add:

```env
VITE_API_URL=https://your-render-domain/api
VITE_GOOGLE_CLIENT_ID=your_google_client_id
```

4. Deploy the site.

## 4. Android app

Once the backend is live, build the Android app against the public API:

```bash
cd mobile
flutter build apk --release --dart-define API_BASE_URL=https://your-render-domain/api
```

## 5. Optional production services

- Groq: set `GROQ_API_KEY`
- Cashfree: set production payment keys
- Firebase Admin: set backend push env vars

## Current status

Prepared in this repo:

- [netlify.toml](/C:/CODEX/Campusconnect/CampusConnect-v2/netlify.toml)
- [render.yaml](/C:/CODEX/Campusconnect/CampusConnect-v2/render.yaml)
- [backend/DEPLOY.md](/C:/CODEX/Campusconnect/CampusConnect-v2/backend/DEPLOY.md)
- [backend/.env.production.example](/C:/CODEX/Campusconnect/CampusConnect-v2/backend/.env.production.example)
- [frontend/.env.production.example](/C:/CODEX/Campusconnect/CampusConnect-v2/frontend/.env.production.example)
