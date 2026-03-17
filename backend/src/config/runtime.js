const fs = require("fs");
const path = require("path");

const isProduction = process.env.NODE_ENV === "production";

const normalizeBaseUrl = (value) => {
  const trimmed = value?.trim();
  if (!trimmed) return null;
  return trimmed.endsWith("/") ? trimmed.slice(0, -1) : trimmed;
};

const publicHostBaseUrl = process.env.KOYEB_PUBLIC_DOMAIN
  ? `https://${process.env.KOYEB_PUBLIC_DOMAIN}`
  : null;

const normalizeSameSite = (value) => {
  const normalized = value?.trim().toLowerCase();
  switch (normalized) {
    case "strict":
      return "strict";
    case "none":
      return "none";
    case "lax":
    default:
      return "lax";
  }
};

const resolveTrustProxy = () => {
  const raw = process.env.TRUST_PROXY;
  if (!raw || !raw.trim()) {
    return isProduction ? 1 : false;
  }

  const normalized = raw.trim().toLowerCase();
  if (normalized === "true") return true;
  if (normalized === "false") return false;

  const numeric = Number.parseInt(normalized, 10);
  return Number.isNaN(numeric) ? normalized : numeric;
};

const uploadDir = path.resolve(
  process.env.UPLOAD_DIR || path.join(__dirname, "../../uploads"),
);

if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

const clientUrls = [
  ...new Set(
    (
      process.env.CLIENT_URLS ||
      process.env.CLIENT_URL ||
      "http://localhost:5173,http://localhost:8080,http://localhost:8081"
    )
      .split(",")
      .map((value) => value.trim())
      .filter(Boolean),
  ),
];

const buildRefreshCookieOptions = () => {
  const sameSite = normalizeSameSite(
    process.env.COOKIE_SAME_SITE || (isProduction ? "none" : "lax"),
  );

  return {
    httpOnly: true,
    secure: isProduction || sameSite === "none",
    sameSite,
    maxAge: 7 * 24 * 60 * 60 * 1000,
    ...(process.env.COOKIE_DOMAIN ? { domain: process.env.COOKIE_DOMAIN } : {}),
  };
};

const resolvePublicBaseUrl = (req) => {
  const forwardedProto = req?.get?.("x-forwarded-proto")?.split(",")[0]?.trim();
  const forwardedHost = req?.get?.("x-forwarded-host")?.split(",")[0]?.trim();
  const requestHost = req?.get?.("host");

  if (forwardedProto && forwardedHost) {
    return `${forwardedProto}://${forwardedHost}`;
  }

  if (req?.protocol && requestHost) {
    return `${req.protocol}://${requestHost}`;
  }

  return (
    normalizeBaseUrl(process.env.BACKEND_URL) ||
    normalizeBaseUrl(publicHostBaseUrl) ||
    `http://localhost:${process.env.PORT || 5000}`
  );
};

module.exports = {
  buildRefreshCookieOptions,
  clientUrls,
  isProduction,
  resolvePublicBaseUrl,
  trustProxy: resolveTrustProxy(),
  uploadDir,
};
