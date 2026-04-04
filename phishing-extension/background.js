// background.js — Service Worker for PhishGuard

const MOCK_API_URL = "http://localhost:8000/analyze"; // Replace with your real API

// ─── Auth ────────────────────────────────────────────────────────────────────

chrome.runtime.onMessage.addListener((message, sender, sendResponse) => {
  if (message.type === "GET_AUTH_TOKEN") {
    getAuthToken({ interactive: !!message.interactive }).then(token => sendResponse({ token })).catch(err => sendResponse({ error: err.message }));
    return true;
  }

  if (message.type === "ANALYZE_EMAIL") {
    analyzeEmail(message.payload)
      .then(result => sendResponse({ result }))
      .catch(err => sendResponse({ error: err.message }));
    return true;
  }

  if (message.type === "FETCH_EMAIL_DETAILS") {
    fetchEmailDetailsWithRetry(message.messageId, message.token)
      .then(details => sendResponse({ details }))
      .catch(err => sendResponse({ error: err.message }));
    return true;
  }

  if (message.type === "SIGN_OUT") {
    chrome.storage.local.remove(["pg_access_token"], () => {
      chrome.identity.clearAllCachedAuthTokens(() => sendResponse({ success: true }));
    });
    return true;
  }
});

async function getAuthToken({ interactive = false } = {}) {
  const stored = await chrome.storage.local.get(["pg_access_token", "pg_access_token_expires_at"]);
  const cachedToken = stored.pg_access_token;
  const cachedExpiry = Number(stored.pg_access_token_expires_at || 0);

  // Reuse cached token if it's still valid (or legacy token without tracked expiry).
  if (cachedToken && (!cachedExpiry || Date.now() < (cachedExpiry - 60_000))) {
    return cachedToken;
  }

  // Try silent renewal first to avoid forcing login prompts on refresh.
  const silentToken = await requestAuthToken(false).catch(() => null);
  if (silentToken) return silentToken;

  if (!interactive) return null;

  return requestAuthToken(true);
}

async function requestAuthToken(interactive) {
  return new Promise((resolve, reject) => {
    const clientId = "10790615338-ik2perlsspt36ra5i1ehnq9v0m4vi6ef.apps.googleusercontent.com";
    const scopes = [
      "https://www.googleapis.com/auth/gmail.readonly",
      "https://www.googleapis.com/auth/userinfo.email"
    ];
    const redirectUrl = "https://ecknpglkaodbkaligmhlmpfijockjped.chromiumapp.org/oauth2";

    const authUrl = `https://accounts.google.com/o/oauth2/v2/auth?client_id=${encodeURIComponent(clientId)}&redirect_uri=${encodeURIComponent(redirectUrl)}&response_type=token&scope=${encodeURIComponent(scopes.join(" "))}`;

    chrome.identity.launchWebAuthFlow(
      { url: authUrl, interactive },
      (redirectedUrl) => {
        if (chrome.runtime.lastError) {
          reject(new Error(chrome.runtime.lastError.message));
          return;
        }

        if (!redirectedUrl) {
          reject(new Error("Authentication cancelled"));
          return;
        }

        // Extract token and expiry from redirect URL hash.
        const urlParams = new URL(redirectedUrl).hash.substring(1);
        const params = new URLSearchParams(urlParams);
        const token = params.get("access_token");
        const expiresInSec = Number(params.get("expires_in") || 3600);

        if (token) {
          chrome.storage.local.set({
            pg_access_token: token,
            pg_access_token_expires_at: Date.now() + (expiresInSec * 1000)
          });
          resolve(token);
        } else {
          reject(new Error("No access token received"));
        }
      }
    );
  });
}

// ─── Fetch Full Email from Gmail API ─────────────────────────────────────────

async function fetchEmailDetails(messageId, token) {
  const url = `https://www.googleapis.com/gmail/v1/users/me/messages/${messageId}?format=full`;
  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${token}` }
  });
  if (res.status === 401) throw new Error("UNAUTHORIZED");
  if (!res.ok) throw new Error("Failed to fetch email details");
  const data = await res.json();

  const headers = data.payload.headers;
  const getHeader = (name) => headers.find(h => h.name.toLowerCase() === name.toLowerCase())?.value || "";

  const subject = getHeader("Subject");
  const from = getHeader("From");
  const replyTo = getHeader("Reply-To");
  const date = getHeader("Date");

  // Extract body text and attachment metadata
  let body = "";
  const attachments = [];

  const decodeB64 = (value) => {
    try {
      return atob((value || "").replace(/-/g, "+").replace(/_/g, "/"));
    } catch {
      return "";
    }
  };

  const extractBody = (parts) => {
    if (!parts) return;
    for (const part of parts) {
      if (part.mimeType === "text/plain" && part.body?.data) {
        body += decodeB64(part.body.data);
      }
      if (part.mimeType === "text/html" && part.body?.data && !body) {
        const html = decodeB64(part.body.data);
        body += html.replace(/<[^>]*>/g, " ");
      }

      if (part.filename && part.body?.attachmentId) {
        attachments.push({
          filename: part.filename,
          mimeType: part.mimeType || "",
          size: Number(part.body.size || 0),
          attachmentId: part.body.attachmentId,
        });
      }

      if (part.parts) extractBody(part.parts);
    }
  };

  if (data.payload.body?.data) {
    body = decodeB64(data.payload.body.data);
  } else {
    extractBody(data.payload.parts);
  }

  // Extract URLs
  const urlRegex = /https?:\/\/[^\s"'<>)]+/g;
  const urls = [...new Set(body.match(urlRegex) || [])].slice(0, 10);

  const docExtensions = [".pdf", ".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx", ".zip", ".rar"];
  const docUrls = urls.filter(u => {
    try {
      const clean = u.toLowerCase().split("?")[0];
      return docExtensions.some(ext => clean.endsWith(ext));
    } catch {
      return false;
    }
  });

  const qrHintKeywords = ["qr", "qr code", "scan code", "scan the code"];
  const qrHints = {
    keywordDetected: qrHintKeywords.some(k => body.toLowerCase().includes(k)),
    imageAttachmentDetected: attachments.some(a => (a.mimeType || "").startsWith("image/")),
  };

  return {
    subject,
    from,
    replyTo,
    date,
    body: body.slice(0, 3000),
    urls,
    docUrls,
    qrHints,
    attachments,
    messageId,
  };
}

async function fetchEmailDetailsWithRetry(messageId, token) {
  try {
    return await fetchEmailDetails(messageId, token);
  } catch (e) {
    if (e.message !== "UNAUTHORIZED") throw e;

    const refreshedToken = await getAuthToken({ interactive: false });
    if (!refreshedToken || refreshedToken === token) {
      throw new Error("Session expired. Please sign in again.");
    }

    return fetchEmailDetails(messageId, refreshedToken);
  }
}

// ─── Analyze Email (Mock API with realistic simulation) ──────────────────────

async function analyzeEmail(emailData) {
  // Try real API first, fall back to mock
  try {
    const isDeepScan = Boolean(emailData?.deepScan);
    const timeoutMs = isDeepScan ? 60000 : 8000;
    const res = await fetch(MOCK_API_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(emailData),
      signal: AbortSignal.timeout(timeoutMs)
    });
    if (!res.ok) {
      throw new Error(`API_ERROR_${res.status}`);
    }
    return await res.json();
  } catch (e) {
    // Deep scan must not silently drop to mock, or URL/doc/QR scanners appear broken.
    if (emailData?.deepScan) {
      return {
        score: 0,
        label: "suspicious",
        reasons: [
          "Deep scan unavailable: backend timeout or API error. Ensure phishing-ml API is running and reachable.",
        ],
        flags: ["DEEP_SCAN_UNAVAILABLE"],
        senderAnalysis: {
          displayName: "",
          domain: "",
          replyTo: null,
          domainMismatch: false,
        },
        urlAnalysis: {
          total: (emailData?.urls || []).length,
          suspicious: 0,
          urls: (emailData?.urls || []).slice(0, 5),
        },
        deepScanEnabled: false,
        urlScan: { total: (emailData?.urls || []).length, scanned: 0, flagged: 0, score: 0, label: "safe", details: [] },
        docScan: { totalDocs: (emailData?.attachments || []).length, score: 0, label: "safe", reasons: [] },
        qrScan: { score: 0, label: "safe", reasons: [] },
        aiAssessment: { score: 0, label: "safe", reasons: [] },
        scoreBreakdown: {
          baseScore: 0,
          urlScore: 0,
          docScore: 0,
          qrScore: 0,
          aiScore: 0,
          finalScore: 0,
          formula: {
            baseWeight: 1.0,
            urlWeight: 0.0,
            docWeight: 0.0,
            qrWeight: 0.0,
            aiWeight: 0.0,
          },
        },
      };
    }

    // Non-deep scans can still use mock fallback.
  }

  // ── Mock Analysis Engine ──────────────────────────────────────────────────
  return mockAnalyze(emailData);
}

function mockAnalyze({ subject = "", from = "", replyTo = "", body = "", urls = [] }) {
  let score = 0;
  const reasons = [];
  const flags = [];

  // Sender domain analysis
  const fromMatch = from.match(/[\w.-]+@([\w.-]+)/);
  const displayMatch = from.match(/^([^<]+)</);
  const senderDomain = fromMatch?.[1] || "";
  const displayName = displayMatch?.[1]?.trim() || "";

  // Domain mismatch
  const knownBrands = ["paypal", "amazon", "google", "apple", "microsoft", "netflix", "bank", "chase", "wells", "citibank"];
  const brandInDisplay = knownBrands.some(b => displayName.toLowerCase().includes(b));
  const brandInDomain = knownBrands.some(b => senderDomain.toLowerCase().includes(b));
  if (brandInDisplay && !brandInDomain) {
    score += 35;
    reasons.push("Sender display name impersonates a known brand but domain doesn't match");
    flags.push("DOMAIN_MISMATCH");
  }

  // Suspicious TLDs
  const suspiciousTLDs = [".tk", ".ml", ".ga", ".cf", ".xyz", ".top", ".click", ".link"];
  if (suspiciousTLDs.some(tld => senderDomain.endsWith(tld))) {
    score += 20;
    reasons.push(`Sender uses suspicious domain extension: ${senderDomain}`);
    flags.push("SUSPICIOUS_TLD");
  }

  // Reply-To mismatch
  if (replyTo && from && !replyTo.includes(senderDomain)) {
    score += 15;
    reasons.push("Reply-To address differs from sender domain");
    flags.push("REPLY_TO_MISMATCH");
  }

  // Urgent keywords
  const urgentKeywords = ["urgent", "immediately", "act now", "verify", "suspended", "locked", "unauthorized", "confirm your", "click here", "limited time", "expires", "unusual activity", "alert", "warning", "compromised"];
  const foundUrgent = urgentKeywords.filter(k => (subject + " " + body).toLowerCase().includes(k));
  if (foundUrgent.length > 0) {
    score += Math.min(foundUrgent.length * 7, 25);
    reasons.push(`Contains urgency language: "${foundUrgent.slice(0, 3).join('", "')}"`);
    flags.push("URGENT_LANGUAGE");
  }

  // Suspicious URLs
  const suspiciousUrls = urls.filter(u => {
    try {
      const d = new URL(u).hostname;
      return suspiciousTLDs.some(t => d.endsWith(t)) || /\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}/.test(d);
    } catch { return false; }
  });
  if (suspiciousUrls.length > 0) {
    score += 20;
    reasons.push(`Contains ${suspiciousUrls.length} suspicious link(s) with unusual domains`);
    flags.push("SUSPICIOUS_URLS");
  }

  // Many URLs
  if (urls.length > 5) {
    score += 10;
    reasons.push(`Email contains ${urls.length} links — unusually high for legitimate email`);
    flags.push("MANY_URLS");
  }

  // Subject caps
  const capsRatio = (subject.match(/[A-Z]/g) || []).length / (subject.length || 1);
  if (capsRatio > 0.5 && subject.length > 5) {
    score += 10;
    reasons.push("Subject line uses excessive capital letters");
    flags.push("EXCESSIVE_CAPS");
  }

  // Clamp score
  score = Math.min(Math.max(score, 0), 100);

  const label = score >= 71 ? "phishing" : score >= 41 ? "suspicious" : "safe";

  return {
    score,
    label,
    reasons: reasons.length > 0 ? reasons : ["No significant phishing indicators detected"],
    flags,
    senderAnalysis: {
      displayName,
      domain: senderDomain,
      replyTo: replyTo || null,
      domainMismatch: brandInDisplay && !brandInDomain
    },
    urlAnalysis: {
      total: urls.length,
      suspicious: suspiciousUrls.length,
      urls: urls.slice(0, 5)
    }
  };
}
