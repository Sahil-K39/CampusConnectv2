require("dotenv").config();

const REQUIRED_ENV = ["MONGO_URI", "JWT_SECRET", "JWT_REFRESH_SECRET"];
const missing = REQUIRED_ENV.filter((key) => !process.env[key]);

if (missing.length) {
  console.error(`Missing required environment variables: ${missing.join(", ")}`);
  console.error("Copy .env.example to .env and fill in the values.");
  process.exit(1);
}

const app = require("./app");
const connectDB = require("./config/db");
const Listing = require("./models/listing.model");

const PORT = process.env.PORT || 5000;
const HOST = process.env.HOST || "0.0.0.0";

async function deactivateExpiredListings() {
  try {
    const result = await Listing.updateMany(
      { isActive: true, subscriptionExpiresAt: { $lt: new Date(), $ne: null } },
      { $set: { isActive: false } },
    );

    if (result.modifiedCount > 0) {
      console.log(`Deactivated ${result.modifiedCount} expired listing(s).`);
    }
  } catch (error) {
    console.error("deactivateExpiredListings error:", error.message);
  }
}

function scheduleMidnightCron(task) {
  const now = new Date();
  const next = new Date();
  next.setHours(24, 0, 0, 0);
  const msUntilMidnight = next - now;

  setTimeout(() => {
    task();
    setInterval(task, 24 * 60 * 60 * 1000);
  }, msUntilMidnight);
}

connectDB().then(() => {
  deactivateExpiredListings();
  scheduleMidnightCron(deactivateExpiredListings);

  app.listen(PORT, HOST, () => {
    console.log(
      `Campus Connect API running on ${process.env.BACKEND_URL || `http://localhost:${PORT}`}`,
    );
  });
});
