const fs = require("fs");
const path = require("path");

const admin = require("firebase-admin");
const User = require("../models/user.model");

const INVALID_TOKEN_CODES = new Set([
  "messaging/invalid-registration-token",
  "messaging/registration-token-not-registered",
]);

let firebaseInitAttempted = false;
let firebaseApp = null;

function readServiceAccount() {
  if (process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
    try {
      return JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);
    } catch (error) {
      console.error("Firebase Admin config error: FIREBASE_SERVICE_ACCOUNT_JSON is invalid JSON.", error.message);
      return null;
    }
  }

  const serviceAccountPath =
    process.env.FIREBASE_SERVICE_ACCOUNT_PATH ||
    process.env.GOOGLE_APPLICATION_CREDENTIALS;

  if (serviceAccountPath) {
    try {
      const servicePath = path.resolve(process.cwd(), serviceAccountPath);
      return JSON.parse(fs.readFileSync(servicePath, "utf8"));
    } catch (error) {
      console.error("Firebase Admin config error: could not read the configured service account file.", error.message);
      return null;
    }
  }

  const projectId = process.env.FIREBASE_PROJECT_ID;
  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  const privateKey = process.env.FIREBASE_PRIVATE_KEY;
  if (projectId && clientEmail && privateKey) {
    return {
      projectId,
      clientEmail,
      privateKey: privateKey.replace(/\\n/g, "\n"),
    };
  }

  return null;
}

function getFirebaseApp() {
  if (firebaseApp) return firebaseApp;
  if (firebaseInitAttempted) return null;

  firebaseInitAttempted = true;
  const serviceAccount = readServiceAccount();
  if (!serviceAccount) {
    console.warn(
      "Firebase Admin is not configured. Push delivery is disabled until service account credentials are added.",
    );
    return null;
  }

  try {
    firebaseApp = admin.apps.length
      ? admin.app()
      : admin.initializeApp({
          credential: admin.credential.cert(serviceAccount),
          projectId: serviceAccount.projectId || serviceAccount.project_id,
          storageBucket:
            process.env.FIREBASE_STORAGE_BUCKET ||
            serviceAccount.storageBucket ||
            serviceAccount.storage_bucket,
        });
    console.log("Firebase Admin push delivery enabled.");
    return firebaseApp;
  } catch (error) {
    console.error("Firebase Admin init failed:", error.message);
    return null;
  }
}

function getMessaging() {
  const app = getFirebaseApp();
  return app ? admin.messaging(app) : null;
}

function buildMessage(notification, token) {
  return {
    token,
    notification: {
      title: notification.title,
      body: notification.message,
    },
    data: {
      notificationId: String(notification._id),
      userId: String(notification.userId),
      type: String(notification.type),
      title: notification.title,
      message: notification.message,
      listingId: notification.listingId ? String(notification.listingId) : "",
    },
    android: {
      priority: "high",
      notification: {
        channelId: "campusconnect_alerts",
        sound: "default",
      },
    },
  };
}

function chunk(array, size) {
  const chunks = [];
  for (let index = 0; index < array.length; index += size) {
    chunks.push(array.slice(index, index + size));
  }
  return chunks;
}

async function removeInvalidTokens(tokens) {
  if (!tokens.length) return;
  await User.updateMany(
    { "deviceTokens.token": { $in: tokens } },
    { $pull: { deviceTokens: { token: { $in: tokens } } } },
  );
}

async function sendPushForNotifications(notifications) {
  const items = (Array.isArray(notifications) ? notifications : [notifications]).filter(Boolean);
  if (!items.length) return { skipped: true, reason: "no_notifications" };

  const messaging = getMessaging();
  if (!messaging) return { skipped: true, reason: "firebase_not_configured" };

  const userIds = [...new Set(items.map((item) => String(item.userId || "")).filter(Boolean))];
  if (!userIds.length) return { skipped: true, reason: "no_users" };

  const users = await User.find({ _id: { $in: userIds } }).select("_id deviceTokens");
  const userById = new Map(users.map((user) => [String(user._id), user]));
  const messages = [];

  for (const item of items) {
    const user = userById.get(String(item.userId));
    const tokens = [
      ...new Set(
        (user?.deviceTokens || [])
          .map((entry) => entry?.token?.trim())
          .filter(Boolean),
      ),
    ];

    for (const token of tokens) {
      messages.push(buildMessage(item, token));
    }
  }

  if (!messages.length) return { skipped: true, reason: "no_device_tokens" };

  const invalidTokens = new Set();
  let successCount = 0;

  for (const batch of chunk(messages, 500)) {
    const response = await messaging.sendEach(batch);
    response.responses.forEach((result, index) => {
      if (result.success) {
        successCount += 1;
        return;
      }

      const code = result.error?.code;
      if (code && INVALID_TOKEN_CODES.has(code)) {
        invalidTokens.add(batch[index].token);
      } else {
        console.warn("Firebase push send failed:", code || result.error?.message || "unknown_error");
      }
    });
  }

  if (invalidTokens.size) {
    await removeInvalidTokens([...invalidTokens]);
  }

  return {
    skipped: false,
    successCount,
    invalidTokenCount: invalidTokens.size,
  };
}

function queuePushForNotifications(notifications) {
  setImmediate(() => {
    sendPushForNotifications(notifications).catch((error) => {
      console.error("Firebase push delivery failed:", error.message);
    });
  });
}

module.exports = {
  getFirebaseApp,
  sendPushForNotifications,
  queuePushForNotifications,
};
