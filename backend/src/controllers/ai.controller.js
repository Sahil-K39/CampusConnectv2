const axios = require("axios");

const Listing = require("../models/listing.model");
const Review = require("../models/review.model");

const GROQ_API = "https://api.groq.com/openai/v1/chat/completions";
const MODEL = "llama-3.3-70b-versatile";

const CATEGORY_KEYWORDS = [
  ["private_room", ["private room", "single room", "independent room"]],
  ["movers_packers", ["movers and packers", "movers", "packers", "shifting", "shift help"]],
  ["cyber_cafe", ["cyber cafe", "internet cafe"]],
  ["rental_electronics", ["electronics rental", "laptop rent", "rent laptop", "printer rent", "ipad rent", "headphones rent"]],
  ["rental_furniture", ["furniture rental", "rent furniture", "table rent", "chair rent", "bed rent", "fridge rent", "wardrobe rent"]],
  ["dormitory", ["dormitory", "dorm", "shared dorm"]],
  ["hostel", ["hostel", "boys hostel", "girls hostel"]],
  ["pg", ["paying guest", "pg"]],
  ["flat", ["flat", "apartment"]],
  ["mess", ["mess"]],
  ["tiffin", ["tiffin"]],
  ["food", ["food", "restaurant", "cafe", "dhaba", "eatery"]],
  ["stationery", ["stationery", "xerox", "printing", "print shop", "book depot", "textbooks"]],
  ["medical", ["medical", "pharmacy", "chemist", "medicine"]],
  ["transport", ["transport", "cab", "rickshaw", "auto", "bus", "taxi"]],
  ["laundry", ["laundry", "dry clean", "washing", "wash and fold"]],
  ["wifi", ["wifi", "wi-fi", "broadband", "internet"]],
  ["library", ["library", "reading room", "study room"]],
  ["cook", ["cook", "private cook", "meal cook"]],
];

const CATEGORY_LABELS = {
  hostel: "hostels",
  pg: "PGs",
  flat: "flats",
  private_room: "private rooms",
  dormitory: "dormitories",
  mess: "mess options",
  food: "food places",
  tiffin: "tiffin services",
  cook: "private cooks",
  laundry: "laundry services",
  transport: "transport options",
  movers_packers: "movers and packers",
  stationery: "stationery shops",
  medical: "medical stores",
  wifi: "Wi-Fi providers",
  cyber_cafe: "cyber cafes",
  library: "libraries",
  rental_electronics: "electronics rentals",
  rental_furniture: "furniture rentals",
};

function hasGroqKey() {
  return Boolean(process.env.GROQ_API_KEY);
}

async function callGroq(systemPrompt, userMessage, maxTokens = 800) {
  const apiKey = process.env.GROQ_API_KEY;
  if (!apiKey) throw new Error("GROQ_API_KEY not set in backend .env");
  const { data } = await axios.post(
    GROQ_API,
    {
      model: MODEL,
      max_tokens: maxTokens,
      messages: [
        { role: "system", content: systemPrompt },
        { role: "user", content: userMessage },
      ],
    },
    {
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${apiKey}`,
      },
    }
  );
  return data.choices?.[0]?.message?.content || "";
}

async function callGroqChat(systemPrompt, messages, maxTokens = 500) {
  const apiKey = process.env.GROQ_API_KEY;
  if (!apiKey) throw new Error("GROQ_API_KEY not set in backend .env");
  const { data } = await axios.post(
    GROQ_API,
    {
      model: MODEL,
      max_tokens: maxTokens,
      messages: [{ role: "system", content: systemPrompt }, ...messages],
    },
    {
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${apiKey}`,
      },
    }
  );
  return data.choices?.[0]?.message?.content || "";
}

function escapeRegExp(value = "") {
  return value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function unique(values) {
  return [...new Set(values.filter(Boolean))];
}

function formatCurrency(value) {
  return `Rs ${Number(value).toLocaleString("en-IN")}`;
}

function joinReadable(items) {
  const filtered = items.filter(Boolean);
  if (filtered.length <= 1) return filtered[0] || "";
  if (filtered.length === 2) return `${filtered[0]} and ${filtered[1]}`;
  return `${filtered.slice(0, -1).join(", ")}, and ${filtered[filtered.length - 1]}`;
}

function labelForCategory(category) {
  return CATEGORY_LABELS[category] || category || "listings";
}

function extractFirstPrice(priceRange = "") {
  const nums = String(priceRange).match(/\d[\d,]*/g);
  if (!nums) return null;
  return Number(nums[0].replace(/,/g, ""));
}

function numberWithUnitToInt(rawValue, rawUnit = "") {
  const value = Number(rawValue);
  const unit = String(rawUnit || "").toLowerCase();
  if (!Number.isFinite(value)) return null;
  if (unit === "k" || unit === "thousand") return Math.round(value * 1000);
  if (unit === "lakh" || unit === "lac") return Math.round(value * 100000);
  return Math.round(value);
}

function parseNaturalLanguageFilters(query = "") {
  const original = String(query).trim();
  const lower = original.toLowerCase();
  const filters = {};

  for (const [category, keywords] of CATEGORY_KEYWORDS) {
    if (keywords.some((keyword) => lower.includes(keyword))) {
      filters.category = category;
      break;
    }
  }
  if (!filters.category && /\b[123]\s*bhk\b/i.test(original)) filters.category = "flat";

  const priceMatch =
    original.match(/(?:under|below|less than|max|budget|within|upto|up to)\s*(?:rs\.?|inr|₹)?\s*([0-9]+(?:\.[0-9]+)?)\s*(k|thousand|lakh|lac)?/i) ||
    original.match(/(?:rs\.?|inr|₹)\s*([0-9]+(?:\.[0-9]+)?)\s*(k|thousand|lakh|lac)?/i);
  if (priceMatch) {
    const parsedPrice = numberWithUnitToInt(priceMatch[1], priceMatch[2]);
    if (parsedPrice) filters.maxPrice = parsedPrice;
  }

  const distanceMatch = original.match(/(\d+(?:\.\d+)?)\s*km/i);
  if (distanceMatch) filters.maxDistance = Number(distanceMatch[1]);

  if (/\bsingle\b/i.test(original) || /\bprivate\b/i.test(original)) filters.sharingType = "single";
  else if (/\bdouble\b/i.test(original)) filters.sharingType = "double";
  else if (/\btriple\b/i.test(original)) filters.sharingType = "triple";

  if (/\bmeals included\b/i.test(original) || /\bwith meals\b/i.test(original) || /\bfood included\b/i.test(original)) filters.mealsIncluded = true;
  if (/\bsemi[- ]furnished\b/i.test(original)) filters.furnished = "semi-furnished";
  else if (/\bunfurnished\b/i.test(original)) filters.furnished = "unfurnished";
  else if (/\bfurnished\b/i.test(original)) filters.furnished = "furnished";

  const bhkMatch = original.match(/\b([123])\s*bhk\b/i);
  if (bhkMatch) filters.bhk = `${bhkMatch[1]}BHK`;
  if (/\bavailable\b/i.test(original) || /\bvacant\b/i.test(original) || /\bopen\b/i.test(original)) filters.available = true;

  const searchHints = [];
  const nearMatch = original.match(/\b(?:near|in|at)\s+([A-Za-z][A-Za-z\s-]{2,30}?)(?=\s+(?:under|with|for|available|budget|within|and)\b|$)/i);
  if (nearMatch) {
    const locationHint = nearMatch[1].trim();
    if (!/^campus$/i.test(locationHint)) searchHints.push(locationHint);
  }
  if (/\bgirls\b/i.test(original)) searchHints.push("girls");
  if (/\bboys\b/i.test(original)) searchHints.push("boys");
  if (/\bworking men\b/i.test(original)) searchHints.push("working men");
  if (/\bworking women\b/i.test(original)) searchHints.push("working women");
  if (searchHints.length) filters.search = unique(searchHints).join(" ");

  return filters;
}

function mergeFilters(primary = {}, fallback = {}) {
  const result = { ...fallback };
  for (const [key, value] of Object.entries(primary)) {
    if (value !== undefined && value !== null && value !== "") result[key] = value;
  }
  return result;
}

function toFrontendListing(doc) {
  return {
    id: doc._id.toString(),
    name: doc.name,
    category: doc.category,
    address: doc.address,
    distance: doc.distance,
    priceRange: doc.priceRange,
    contact: doc.contact,
    amenities: doc.amenities,
    rating: doc.rating,
    reviewCount: doc.reviewCount,
    verified: doc.verified,
    image: doc.image,
    description: doc.description,
    isFeatured: doc.isFeatured,
    isAvailable: doc.isAvailable,
    availableRooms: doc.availableRooms,
    sharingType: doc.sharingType,
    mealsIncluded: doc.mealsIncluded,
    furnished: doc.furnished,
    bhk: doc.bhk,
  };
}

async function findListingsByFilters(filters = {}, limit = 20) {
  const mongoFilter = { isActive: true };
  if (filters.category) mongoFilter.category = filters.category;
  if (filters.maxDistance) mongoFilter.distance = { $lte: Number(filters.maxDistance) };
  if (filters.sharingType) mongoFilter.sharingType = { $regex: escapeRegExp(filters.sharingType), $options: "i" };
  if (filters.mealsIncluded) mongoFilter.mealsIncluded = true;
  if (filters.furnished) mongoFilter.furnished = filters.furnished;
  if (filters.bhk) mongoFilter.bhk = { $regex: escapeRegExp(filters.bhk), $options: "i" };
  if (filters.available) mongoFilter.isAvailable = true;
  if (filters.search) mongoFilter.$text = { $search: filters.search };

  const queryLimit = filters.maxPrice ? Math.max(limit, 200) : limit;
  let listings;

  try {
    listings = await Listing.find(mongoFilter).sort({ isFeatured: -1, rating: -1, distance: 1 }).limit(queryLimit);
  } catch (error) {
    if (!mongoFilter.$text) throw error;
    const term = mongoFilter.$text.$search;
    delete mongoFilter.$text;
    mongoFilter.$or = [
      { name: { $regex: escapeRegExp(term), $options: "i" } },
      { description: { $regex: escapeRegExp(term), $options: "i" } },
      { address: { $regex: escapeRegExp(term), $options: "i" } },
    ];
    listings = await Listing.find(mongoFilter).sort({ isFeatured: -1, rating: -1, distance: 1 }).limit(queryLimit);
  }

  if (filters.maxPrice) {
    listings = listings.filter((listing) => {
      const price = extractFirstPrice(listing.priceRange);
      return price === null || price <= filters.maxPrice;
    });
  }

  return listings.slice(0, limit);
}

function buildFallbackDescription(fields) {
  const { name, category, address, priceRange, amenities, sharingType, bhk, furnished, mealsIncluded, rules, capacity } = fields;
  const highlights = [];
  if (Array.isArray(amenities) && amenities.length) highlights.push(joinReadable(amenities.slice(0, 4)));
  if (mealsIncluded) highlights.push("meals included");
  if (furnished) highlights.push(`${furnished} setup`);
  if (sharingType) highlights.push(`${sharingType} sharing`);
  if (bhk) highlights.push(bhk);
  const rulesText = Array.isArray(rules) && rules.length ? ` House rules include ${joinReadable(rules.slice(0, 2))}.` : "";
  const capacityText = capacity ? ` It is suited for up to ${capacity} residents.` : "";
  const highlightText = highlights.length ? ` Highlights include ${joinReadable(highlights)}.` : "";
  return `${name} is a ${labelForCategory(category).replace(/s$/, "")} option near ${address || "campus"}, built for students and working professionals looking for convenience and value.${priceRange ? ` Pricing is ${priceRange}.` : ""}${highlightText}${capacityText}${rulesText}`.trim();
}

function buildReviewSummaryFallback(reviews) {
  const comments = reviews.map((review) => String(review.comment || "").toLowerCase()).join(" ");
  const averageRating = reviews.reduce((sum, review) => sum + Number(review.rating || 0), 0) / reviews.length;
  const positiveTopics = [
    ["location", "location"],
    ["clean", "cleanliness"],
    ["safe", "safety"],
    ["staff", "staff support"],
    ["owner", "owner support"],
    ["food", "food quality"],
    ["wifi", "Wi-Fi"],
    ["budget", "value for money"],
    ["quiet", "quiet atmosphere"],
  ].filter(([keyword]) => comments.includes(keyword)).map(([, label]) => label);
  const painPoints = [
    ["noisy", "noise"],
    ["crowded", "crowding"],
    ["water", "water supply"],
    ["slow", "slow service"],
    ["maintenance", "maintenance delays"],
    ["small", "tight space"],
    ["expensive", "price"],
    ["late", "timing issues"],
  ].filter(([keyword]) => comments.includes(keyword)).map(([, label]) => label);
  const loveText = positiveTopics.length ? joinReadable(positiveTopics.slice(0, 2)) : averageRating >= 4 ? "overall value and convenience" : "the practical day-to-day convenience";
  const issueText = painPoints.length ? joinReadable(painPoints.slice(0, 2)) : averageRating >= 4 ? "there are only occasional minor complaints" : "students mention a few mixed experiences";
  return `Students love the ${loveText}. Common concerns are around ${issueText}.`;
}

function buildFallbackChecklist({ city, college, category, availableCategories }) {
  const area = city || college || "your campus area";
  const available = new Set(availableCategories || []);
  const hasCategory = (value) => available.has(value);
  return [
    { task: "Shortlist accommodation close to campus", category: category || "hostel", priority: "high", tip: `Compare live ${labelForCategory(category || "hostel")} in ${area} and lock one in at least 1-2 weeks before moving.`, available_on_platform: true },
    { task: "Plan your daily food setup", category: hasCategory("mess") ? "mess" : "tiffin", priority: "high", tip: "Check whether meals are included in your stay or line up a mess or tiffin plan before day one.", available_on_platform: hasCategory("mess") || hasCategory("tiffin") },
    { task: "Arrange local transport for the first week", category: "transport", priority: "high", tip: "Save nearby cab, auto, or shuttle options so you can reach campus and the market easily.", available_on_platform: hasCategory("transport") },
    { task: "Set up Wi-Fi or confirm internet access", category: "wifi", priority: "medium", tip: "If your hostel or PG does not include broadband, book it early so classes and assignments are not disrupted.", available_on_platform: hasCategory("wifi") },
    { task: "Find a study backup spot", category: hasCategory("library") ? "library" : "cyber_cafe", priority: "medium", tip: "Keep one quiet study space in mind for exams, interviews, or internet outages.", available_on_platform: hasCategory("library") || hasCategory("cyber_cafe") },
    { task: "Locate medical help nearby", category: "medical", priority: "medium", tip: "Save a 24/7 pharmacy and the closest clinic in your phone before you need them.", available_on_platform: hasCategory("medical") },
    { task: "Sort laundry for the first month", category: "laundry", priority: "low", tip: "A pickup laundry plan usually saves time once classes start getting busy.", available_on_platform: hasCategory("laundry") },
    { task: "Book moving help if you have heavy luggage", category: "movers_packers", priority: "low", tip: "If you are shifting beds, furniture, or multiple bags, book movers a few days in advance.", available_on_platform: hasCategory("movers_packers") },
  ];
}

function buildRoommateCompatibilityFallback({ myPrefs = {}, candidatePrefs = {}, candidateName }) {
  const matches = [];
  const differences = [];
  const labels = {
    sleepSchedule: "sleep schedule",
    smoking: "smoking preferences",
    drinking: "drinking preferences",
    noise: "noise tolerance",
    cleaniness: "cleanliness",
    diet: "diet",
    guests: "guest comfort",
    studying: "study habits",
    pets: "pet comfort",
  };

  for (const [key, label] of Object.entries(labels)) {
    const mine = myPrefs[key];
    const theirs = candidatePrefs[key];
    if (!mine || !theirs) continue;
    if (String(mine).toLowerCase() === String(theirs).toLowerCase()) matches.push(label);
    else differences.push(label);
  }

  const intro = matches.length ? `You and ${candidateName || "this roommate"} line up well on ${joinReadable(matches.slice(0, 2))}.` : `You and ${candidateName || "this roommate"} have some overlap in daily living preferences.`;
  const tip = differences.length ? `Talk early about ${joinReadable(differences.slice(0, 2))} so expectations stay clear.` : "A quick chat about routines should help the match feel smooth.";
  return `${intro} ${tip}`.trim();
}

function summarizeListingForReply(listing, index) {
  const parts = [`${index + 1}. ${listing.name}`, listing.priceRange, `${listing.distance} km away`, listing.rating ? `rated ${listing.rating}/5` : "new listing"];
  if (listing.mealsIncluded) parts.push("meals included");
  parts.push(listing.isAvailable === false ? "currently full" : "available now");
  return parts.join(" - ");
}

async function buildFallbackChatReply(message) {
  const lower = String(message || "").toLowerCase();
  const filters = parseNaturalLanguageFilters(message);
  const listings = await findListingsByFilters(filters, 5);

  if (lower.includes("difference") && lower.includes("hostel") && lower.includes("pg")) {
    return "A hostel is usually more structured, more affordable, and better for students who want fixed rules and a campus-style setup. A PG usually gives a smaller, more independent living setup, so the better choice depends on whether you care more about budget, privacy, or meals.";
  }
  if ((lower.includes("compare") || lower.includes("difference")) && lower.includes("private room") && lower.includes("hostel")) {
    return "A private room gives you more privacy, quieter study time, and fewer roommate issues, but it usually costs more. A hostel is easier on budget and more social, so it works better if you are okay sharing space to save money.";
  }
  if (lower.includes("before moving") || lower.includes("moving into a pg") || lower.includes("move into a pg")) {
    return "Before moving into a PG, confirm rent, deposit, meals, Wi-Fi, laundry access, curfew, and whether guests are allowed. It also helps to visit once, check washrooms and room ventilation, and save a backup food and transport option nearby.";
  }
  if (lower.includes("platform") || lower.includes("what is campusconnect") || lower.includes("what is campus connect")) {
    return "CampusConnect is a broker-free platform for students and working professionals to find accommodation and nearby services like food, laundry, transport, Wi-Fi, and study spaces. The same live listings power both the web app and the Android app.";
  }
  if (listings.length > 0) {
    const intro = filters.category ? `Here are the best live ${labelForCategory(filters.category)} I found on CampusConnect right now:` : "Here are a few live CampusConnect options that match well right now:";
    const recommendations = listings.slice(0, 3).map(summarizeListingForReply).join(" ");
    const followUp = filters.category && ["hostel", "pg", "flat", "private_room", "dormitory"].includes(filters.category) ? " If you want, tell me your budget, sharing preference, or whether you want meals included and I will narrow it further." : "";
    return `${intro} ${recommendations}.${followUp}`.trim();
  }
  if (filters.category || filters.maxPrice || filters.maxDistance) {
    const activeBits = [];
    if (filters.category) activeBits.push(labelForCategory(filters.category));
    if (filters.maxPrice) activeBits.push(`under ${formatCurrency(filters.maxPrice)}`);
    if (filters.maxDistance) activeBits.push(`within ${filters.maxDistance} km`);
    return `I could not find an exact live match for ${joinReadable(activeBits)} right now. Try widening the budget or distance a little, or browse the live listings feed to see nearby alternatives.`;
  }
  return "I can help with hostels, PGs, flats, food, transport, laundry, Wi-Fi, libraries, and moving help. Tell me what you need and include your budget or category if you want a sharper recommendation.";
}

async function generateDescription(req, res, next) {
  try {
    const { name, category, address, priceRange, amenities, sharingType, bhk, furnished, mealsIncluded, rules, capacity } = req.body;
    if (!name || !category) return res.status(400).json({ success: false, message: "name and category are required." });

    const system = `You are a listing copywriter for CampusConnect V2, a platform for students and working professionals finding accommodation near campuses in India.
Write compelling, honest, and warm listing descriptions in 3-4 sentences.
Focus on what students care about: convenience, safety, affordability, amenities.
Write in a friendly, informative tone. Do not use filler phrases like "nestled" or "boasting".
Return only the description text, nothing else.`;

    const user = `Write a listing description for:
Name: ${name}
Category: ${category}
Location: ${address || "near campus"}
Price: ${priceRange || "contact for pricing"}
${amenities?.length ? `Amenities: ${amenities.join(", ")}` : ""}
${sharingType ? `Sharing: ${sharingType}` : ""}
${bhk ? `BHK: ${bhk}` : ""}
${furnished ? `Furnished: ${furnished}` : ""}
${mealsIncluded ? "Meals: included in rent" : ""}
${capacity ? `Capacity: ${capacity} residents` : ""}
${rules?.length ? `Rules: ${rules.join(", ")}` : ""}`;

    let description = buildFallbackDescription(req.body);
    if (hasGroqKey()) {
      try {
        description = await callGroq(system, user, 400);
      } catch {
        description = buildFallbackDescription(req.body);
      }
    }

    res.json({ success: true, data: { description: String(description || "").trim() } });
  } catch (error) {
    next(new Error(error.response?.data?.error?.message || error.message));
  }
}

async function smartSearch(req, res, next) {
  try {
    const { query } = req.body;
    if (!query?.trim()) return res.status(400).json({ success: false, message: "query is required." });

    const fallbackFilters = parseNaturalLanguageFilters(query);
    let filters = { ...fallbackFilters };

    if (hasGroqKey()) {
      const system = `You are a search parser for CampusConnect V2, an accommodation and services platform in India.
Parse the user's natural language search query and extract structured filters.
Return only a valid JSON object with these optional fields:
{
  "category": one of: hostel|pg|flat|private_room|dormitory|mess|food|stationery|medical|transport|laundry|tiffin|cyber_cafe|library|wifi|cook|movers_packers|rental_electronics|rental_furniture,
  "maxPrice": number,
  "maxDistance": number in km,
  "sharingType": "single" or "double" or "triple",
  "mealsIncluded": true,
  "furnished": "furnished" or "semi-furnished" or "unfurnished",
  "bhk": "1BHK" or "2BHK" or "3BHK",
  "search": string,
  "available": true
}
Only include fields clearly mentioned. Return valid JSON only, no explanation, no markdown.`;
      try {
        const raw = await callGroq(system, `Parse: "${query}"`, 300);
        const parsed = JSON.parse(String(raw).replace(/```json|```/g, "").trim());
        filters = mergeFilters(parsed, fallbackFilters);
      } catch {
        filters = fallbackFilters;
      }
    }

    const listings = await findListingsByFilters(filters, 20);
    res.json({ success: true, data: { listings: listings.map(toFrontendListing), parsedFilters: filters, total: listings.length } });
  } catch (error) {
    next(new Error(error.response?.data?.error?.message || error.message));
  }
}

async function reviewSummary(req, res, next) {
  try {
    const { listingId } = req.body;
    if (!listingId) return res.status(400).json({ success: false, message: "listingId is required." });

    const reviews = await Review.find({ listingId }).limit(50);
    if (reviews.length < 3) return res.json({ success: true, data: { summary: null, count: reviews.length } });

    const reviewText = reviews.map((review) => `${review.rating} stars: "${review.comment}"`).join("\n");
    const system = `You summarize student reviews for accommodation and service listings in India.
Write exactly 2 sentences: first what students love, second any common complaints.
Be specific and honest. Start with "Students love..." or similar.
Return only the 2-sentence summary, nothing else.`;

    let summary = buildReviewSummaryFallback(reviews);
    if (hasGroqKey()) {
      try {
        summary = await callGroq(system, `Summarize these ${reviews.length} reviews:\n${reviewText}`, 200);
      } catch {
        summary = buildReviewSummaryFallback(reviews);
      }
    }

    res.json({ success: true, data: { summary: String(summary || "").trim(), count: reviews.length } });
  } catch (error) {
    next(new Error(error.response?.data?.error?.message || error.message));
  }
}

async function chat(req, res, next) {
  try {
    const { message, history } = req.body;
    if (!message?.trim()) return res.status(400).json({ success: false, message: "message is required." });

    const listings = await Listing.find({ isActive: true })
      .select("name category address distance priceRange amenities rating isAvailable mealsIncluded")
      .sort({ isFeatured: -1, rating: -1 })
      .limit(30);

    const listingSummary = listings.map((listing) => `- ${listing.name} (${listing.category}) | ${listing.priceRange} | ${listing.distance}km from campus | Rating: ${listing.rating}/5 | ${listing.isAvailable ? "Available" : "Full"}${listing.mealsIncluded ? " | Meals included" : ""}`).join("\n");
    const system = `You are CampusBot, a friendly AI assistant for CampusConnect V2, a platform helping students and working professionals find accommodation and services near their campus in India.

You help users find hostels, PGs, flats, dormitories, mess facilities, food joints, transport, laundry, tiffin services, libraries, Wi-Fi operators, and private cooks.

Current live listings on the platform:
${listingSummary || "No listings available right now."}

Guidelines:
- Be friendly, warm, and concise. Keep replies under 150 words.
- Recommend specific listings by name when relevant to the user's query.
- Use Indian context like rupees, PG, mess, warden, and tiffin.
- If no matching listings, suggest the user widen the search or set a price alert.
- For accommodation questions, ask about budget and preferences if not mentioned.
- If asked about the platform, explain it's broker-free and subscription-based.`;

    const safeHistory = Array.isArray(history) ? history.slice(-6) : [];
    const messages = [...safeHistory.map((entry) => ({ role: entry.role, content: entry.content })), { role: "user", content: message }];

    let reply = await buildFallbackChatReply(message);
    if (hasGroqKey()) {
      try {
        reply = await callGroqChat(system, messages, 500);
      } catch {
        reply = await buildFallbackChatReply(message);
      }
    }

    res.json({ success: true, data: { reply: String(reply || "").trim() } });
  } catch (error) {
    next(new Error(error.response?.data?.error?.message || error.message));
  }
}

async function priceFairness(req, res, next) {
  try {
    const { listingId } = req.body;
    if (!listingId) return res.status(400).json({ success: false, message: "listingId is required." });

    const listing = await Listing.findById(listingId);
    if (!listing) return res.status(404).json({ success: false, message: "Listing not found." });

    const comparables = await Listing.find({ isActive: true, category: listing.category, _id: { $ne: listing._id } }).limit(20).select("priceRange name");
    if (comparables.length < 3) {
      return res.json({ success: true, data: { verdict: "neutral", label: "New Listing", reason: "Not enough comparable listings yet to determine price fairness.", percentile: null } });
    }

    const prices = comparables.map((entry) => extractFirstPrice(entry.priceRange)).filter((price) => price !== null).sort((a, b) => a - b);
    const listingPrice = extractFirstPrice(listing.priceRange);
    if (!listingPrice || prices.length === 0) {
      return res.json({ success: true, data: { verdict: "neutral", label: "Price Not Comparable", reason: "Could not parse price for comparison.", percentile: null } });
    }

    const avg = prices.reduce((sum, price) => sum + price, 0) / prices.length;
    const median = prices[Math.floor(prices.length / 2)];
    const rank = prices.filter((price) => price <= listingPrice).length;
    const percentile = Math.round((rank / prices.length) * 100);

    let verdict;
    let label;
    let reason;
    if (percentile <= 25) {
      verdict = "great";
      label = "Great Value";
      reason = `Priced in the bottom 25% for ${listing.category}. Median nearby is ${formatCurrency(median)}.`;
    } else if (percentile <= 50) {
      verdict = "fair";
      label = "Fair Price";
      reason = `Priced around the median for ${listing.category} listings nearby (${formatCurrency(median)}).`;
    } else if (percentile <= 75) {
      verdict = "above";
      label = "Slightly Above Average";
      reason = `Priced above average for this category. Median nearby is ${formatCurrency(median)}.`;
    } else {
      verdict = "high";
      label = "Above Market";
      reason = `Priced in the top 25% for ${listing.category}. Comparable options start at ${formatCurrency(prices[0])}.`;
    }

    res.json({ success: true, data: { verdict, label, reason, percentile, median, avg: Math.round(avg), listingPrice } });
  } catch (error) {
    next(new Error(error.response?.data?.error?.message || error.message));
  }
}

async function relocationChecklist(req, res, next) {
  try {
    const { college, city, moveDate, category } = req.body;
    if (!city && !college) return res.status(400).json({ success: false, message: "city or college is required." });

    const availableServices = await Listing.find({ isActive: true }).select("category name").limit(50);
    const availableCategories = unique(availableServices.map((listing) => listing.category));
    const servicesSummary = availableCategories.join(", ");
    const system = `You are a relocation advisor helping students and working professionals moving to a new city near a campus in India.
Generate a personalized relocation checklist as a JSON array.
Each item: { "task": string, "category": string, "priority": "high"|"medium"|"low", "tip": string, "available_on_platform": boolean }
"category" must be a real CampusConnect category like hostel, pg, mess, tiffin, transport, laundry, wifi, library, medical, or movers_packers.
"available_on_platform" is true if CampusConnect V2 can help with that task right now.
Return only a valid JSON array, no markdown, no explanation.`;
    const user = `Create a relocation checklist for someone moving to ${college || city}${moveDate ? ` on ${moveDate}` : ""}.
They are looking for: ${category || "accommodation"}.
Services available on CampusConnect V2 in this area: ${servicesSummary || "hostel, pg, mess, food, laundry, transport"}.
Include 8-10 practical tasks covering accommodation, food, transport, documents, internet, health, and local setup.`;

    let checklist = buildFallbackChecklist({ city, college, category, availableCategories });
    if (hasGroqKey()) {
      try {
        const raw = await callGroq(system, user, 800);
        checklist = JSON.parse(String(raw).replace(/```json|```/g, "").trim());
      } catch {
        checklist = buildFallbackChecklist({ city, college, category, availableCategories });
      }
    }

    res.json({ success: true, data: { checklist, city: city || college } });
  } catch (error) {
    next(new Error(error.response?.data?.error?.message || error.message));
  }
}

async function roommateCompatibility(req, res, next) {
  try {
    const { myPrefs, candidatePrefs, candidateName, score } = req.body;
    if (!myPrefs || !candidatePrefs) return res.status(400).json({ success: false, message: "myPrefs and candidatePrefs are required." });

    const system = `You are a roommate compatibility advisor for CampusConnect V2, a student accommodation platform in India.
You receive two students' lifestyle preference profiles and a pre-calculated compatibility score, and write a concise, honest, warm compatibility insight.

Rules:
- Write exactly 2 sentences. First sentence: what they have in common or why they may get along.
- Second sentence: one potential friction point or practical tip.
- Mention actual preference values when useful.
- Keep it under 40 words total.
- Do not repeat the score number.
- Return only the 2-sentence insight text, nothing else.`;
    const formatPrefs = (prefs, label) => `${label}: sleep=${prefs.sleepSchedule || "?"}, smoking=${prefs.smoking || "?"}, drinking=${prefs.drinking || "?"}, noise=${prefs.noise || "?"}, cleanliness=${prefs.cleaniness || "?"}, diet=${prefs.diet || "?"}, guests=${prefs.guests || "?"}, study=${prefs.studying || "?"}, pets=${prefs.pets || "?"}`;
    const userMessage = `Score: ${score}%\n${formatPrefs(myPrefs, "You")}\n${formatPrefs(candidatePrefs, candidateName || "Candidate")}`;

    let insight = buildRoommateCompatibilityFallback({ myPrefs, candidatePrefs, candidateName });
    if (hasGroqKey()) {
      try {
        insight = await callGroq(system, userMessage, 120);
      } catch {
        insight = buildRoommateCompatibilityFallback({ myPrefs, candidatePrefs, candidateName });
      }
    }

    res.json({ success: true, data: { insight: String(insight || "").trim() } });
  } catch (error) {
    next(new Error(error.response?.data?.error?.message || error.message));
  }
}

module.exports = {
  generateDescription,
  smartSearch,
  reviewSummary,
  chat,
  priceFairness,
  relocationChecklist,
  roommateCompatibility,
};
