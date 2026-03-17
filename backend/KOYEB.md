# Deploy Backend on Koyeb

Use this if you want the CampusConnect API online without paying for Render.

## Service setup

In Koyeb:

1. Create a new Web Service from GitHub.
2. Select:
   `https://github.com/Sahil-K39/CampusConnect.git`
3. Set the service root directory to:
   `backend`
4. Use Docker deployment with `backend/Dockerfile`
5. Set the health check path to:
   `/api/health`

## Required environment variables

```env
NODE_ENV=production
HOST=0.0.0.0
PORT=5000
TRUST_PROXY=1
COOKIE_SAME_SITE=none
MONGO_URI=your_mongodb_atlas_uri
JWT_SECRET=your_jwt_secret
JWT_REFRESH_SECRET=your_jwt_refresh_secret
CLIENT_URLS=https://your-netlify-site.netlify.app
```

## Optional environment variables

```env
BACKEND_URL=
GROQ_API_KEY=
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

- `BACKEND_URL` can usually stay empty on Koyeb because the backend now falls back to the Koyeb public domain automatically.
- If you use Firebase Admin, JSON-in-env is easier on Koyeb than uploading a file path.
- Uploaded images still use local app storage, so this is good for testing and MVP use, but object storage is the better long-term path.

## After deploy

Your backend should respond at:

```text
https://your-service-name.koyeb.app/api/health
```

Then update:

- Netlify `VITE_API_URL`
- Android `API_BASE_URL`
