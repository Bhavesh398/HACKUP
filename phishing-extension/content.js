// content.js — Injects PhishGuard into Gmail UI

const CACHE = new Map(); // messageId → shallow/deep analysis result
const DETAILS_CACHE = new Map(); // messageId → fetched email details
const DEEP_SCAN_CACHE = new Set(); // messageIds already deep-scanned
let authToken = null;
let sidebarOpen = false;
let currentSidebar = null;
let currentEmailResult = null; // last analysis result for the open email
let reopenTab = null;          // floating semicircle reopen button
let lastKnownMessageId = null; // fallback for Gmail views where URL hash isn't a message id

// ─── Init ─────────────────────────────────────────────────────────────────────

async function init() {
  authToken = await getToken();
  if (!authToken) return;
  observeGmail();
}

async function getToken() {
  return new Promise(resolve => {
    chrome.runtime.sendMessage({ type: "GET_AUTH_TOKEN", interactive: false }, res => {
      resolve(res?.token || null);
    });
  });
}

// ─── MutationObserver — Watch Gmail DOM ──────────────────────────────────────

function observeGmail() {
  scanInbox();

  const observer = new MutationObserver(() => {
    scanInbox();
    checkOpenEmail();
  });

  observer.observe(document.body, { childList: true, subtree: true });
}

// ─── Inbox Row Scanning ───────────────────────────────────────────────────────

let scanTimeout = null;
function scanInbox() {
  clearTimeout(scanTimeout);
  scanTimeout = setTimeout(async () => {
    // Gmail row DOM is frequently recycled; always resync visual markers.
    const rows = document.querySelectorAll('tr.zA');
    for (const row of rows) {
      const messageId = extractMessageIdFromRow(row);
      if (!messageId) continue;

      row.setAttribute('data-pg-message-id', messageId);
      bindRowClick(row);

      // Reapply cached result instantly when Gmail re-renders rows.
      if (CACHE.has(messageId)) {
        const cached = CACHE.get(messageId);
        applyRowStyle(row, cached.label, cached.score);
        addCornerMarker(row, cached.label);
        addRowScoreBadge(row, cached);
        continue;
      }

      if (row.getAttribute('data-pg-scanned') === 'true') continue;
      row.setAttribute('data-pg-scanned', 'true');
      processRow(row, messageId);
    }
  }, 500);
}

function extractMessageIdFromRow(row) {
  // Try data attributes Gmail uses
  const link = row.querySelector('td a[href*="#"]');
  if (link) {
    const match = link.href.match(/#(?:inbox\/|all\/|search\/[^/]+\/)([a-f0-9]+)/i);
    if (match) return match[1];
  }
  // Fallback: use row's jsmodel or data-legacy-thread-id
  return row.getAttribute('data-legacy-thread-id') ||
         row.querySelector('[data-legacy-thread-id]')?.getAttribute('data-legacy-thread-id') ||
         null;
}

async function processRow(row, messageId) {
  if (!CACHE.has(messageId)) {
    // Show loading state only for first-time analysis.
    applyRowStyle(row, 'loading', null);
    removeRowScoreBadge(row);
  }

  let result;
  if (CACHE.has(messageId)) {
    result = CACHE.get(messageId);
  } else {
    result = await analyzeEmailById(messageId, { deepScan: false });
    if (result) CACHE.set(messageId, result);
  }

  if (!result) {
    applyRowStyle(row, 'error', null);
    removeRowScoreBadge(row);
    return;
  }

  applyRowStyle(row, result.label, result.score);
  addCornerMarker(row, result.label);
  addRowScoreBadge(row, result);
}

function bindRowClick(row) {
  if (row.getAttribute('data-pg-click-bound') === 'true') return;
  row.setAttribute('data-pg-click-bound', 'true');
  row.style.cursor = 'pointer';

  row.addEventListener('click', async () => {
    const messageId = row.getAttribute('data-pg-message-id');
    if (!messageId) return;
    lastKnownMessageId = messageId;
    const result = await getBestResultForMessage(messageId, true);
    if (!result) return;
    openSidebar(result, messageId);
  });
}

function hasDeepScanTargets(details) {
  if (!details) return false;
  if ((details.urls || []).length > 0) return true;
  if ((details.docUrls || []).length > 0) return true;
  if ((details.attachments || []).length > 0) return true;
  const qr = details.qrHints || {};
  return Boolean(qr.keywordDetected || qr.imageAttachmentDetected);
}

async function getEmailDetails(messageId) {
  if (DETAILS_CACHE.has(messageId)) return DETAILS_CACHE.get(messageId);

  const detailsRes = await new Promise(resolve => {
    chrome.runtime.sendMessage({ type: "FETCH_EMAIL_DETAILS", messageId, token: authToken }, res => resolve(res));
  });
  if (!detailsRes?.details) return null;
  DETAILS_CACHE.set(messageId, detailsRes.details);
  return detailsRes.details;
}

async function analyzeEmailById(messageId, { deepScan = false } = {}) {
  if (!authToken) return null;
  try {
    const details = await getEmailDetails(messageId);
    if (!details) return null;

    const payload = {
      ...details,
      deepScan: Boolean(deepScan),
    };

    const analysisRes = await new Promise(resolve => {
      chrome.runtime.sendMessage({ type: "ANALYZE_EMAIL", payload }, res => resolve(res));
    });

    if (analysisRes?.error) {
      return {
        score: 0,
        label: "suspicious",
        reasons: ["Analysis service error: " + analysisRes.error],
        flags: ["ANALYSIS_SERVICE_ERROR"],
        senderAnalysis: { displayName: "", domain: "", replyTo: null, domainMismatch: false },
        urlAnalysis: { total: (details.urls || []).length, suspicious: 0, urls: (details.urls || []).slice(0, 5) },
        deepScanEnabled: false,
        urlScan: { total: (details.urls || []).length, scanned: 0, flagged: 0, score: 0, label: "safe", details: [] },
        docScan: { totalDocs: (details.attachments || []).length, score: 0, label: "safe", reasons: [] },
        qrScan: { score: 0, label: "safe", reasons: [] },
        aiAssessment: { score: 0, label: "safe", reasons: [] },
        scoreBreakdown: {
          baseScore: 0,
          urlScore: 0,
          docScore: 0,
          qrScore: 0,
          aiScore: 0,
          finalScore: 0,
          formula: { baseWeight: 1.0, urlWeight: 0.0, docWeight: 0.0, qrWeight: 0.0, aiWeight: 0.0 },
        },
      };
    }

    if (payload.deepScan && analysisRes?.result) {
      DEEP_SCAN_CACHE.add(messageId);
    }
    return analysisRes?.result || null;
  } catch (e) {
    return null;
  }
}

async function getBestResultForMessage(messageId, preferDeepScan = false) {
  const cached = CACHE.get(messageId) || null;
  const details = await getEmailDetails(messageId);
  if (!details) return cached;

  const shouldDeepScan = preferDeepScan && hasDeepScanTargets(details) && !DEEP_SCAN_CACHE.has(messageId);
  if (!shouldDeepScan) return cached;

  const deepResult = await analyzeEmailById(messageId, { deepScan: true });
  if (deepResult) {
    CACHE.set(messageId, deepResult);
    return deepResult;
  }

  return cached;
}

// ─── Row Styling ──────────────────────────────────────────────────────────────

function applyRowStyle(row, label, score) {
  // Remove old classes
  row.classList.remove('pg-safe', 'pg-suspicious', 'pg-phishing', 'pg-loading', 'pg-error');

  switch (label) {
    case 'phishing':    row.classList.add('pg-phishing'); break;
    case 'suspicious':  row.classList.add('pg-suspicious'); break;
    case 'safe':        row.classList.add('pg-safe'); break;
    case 'loading':     row.classList.add('pg-loading'); break;
    case 'error':       row.classList.add('pg-error'); break;
  }
}

function addCornerMarker(row, label) {
  row.querySelector('.pg-corner')?.remove();

  row.style.position = 'relative';

  const corner = document.createElement('span');
  corner.className = `pg-corner pg-corner-${label}`;
  row.appendChild(corner);
}

function removeRowScoreBadge(row) {
  row.querySelector('.pg-score-chip')?.remove();
}

function addRowScoreBadge(row, result) {
  removeRowScoreBadge(row);
  if (!result || typeof result.score !== 'number') return;

  row.style.position = 'relative';

  const chip = document.createElement('span');
  const mode = result.deepScanEnabled ? 'FINAL' : 'BASE';
  const label = (result.label || 'safe').toLowerCase();
  chip.className = `pg-score-chip pg-score-chip-${label}`;
  chip.textContent = `${Math.round(result.score)}/100 ${mode}`;
  row.appendChild(chip);
}

function updateRowVisualByMessageId(messageId, result) {
  const row = document.querySelector(`tr.zA[data-pg-message-id="${messageId}"]`);
  if (!row || !result) return;
  applyRowStyle(row, result.label, result.score);
  addCornerMarker(row, result.label);
  addRowScoreBadge(row, result);
}

// ─── Open Email Warning Banner ────────────────────────────────────────────────

// ─── Reopen Tab ─────────────────────────────────────────────────────────────

function createReopenTab() {
  if (reopenTab) return;
  const tab = document.createElement('div');
  tab.id = 'pg-reopen-tab';
  tab.className = 'pg-reopen-tab';
  tab.title = 'Open PhishGuard analysis';
  tab.innerHTML = `
    <svg width="7" height="7" viewBox="0 0 24 24" fill="none"
         stroke="white" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
      <path d="M15 18l-6-6 6-6"/>
    </svg>
  `;
  tab.addEventListener('click', () => {
    if (currentEmailResult) {
      hideReopenTab();
      openSidebar(currentEmailResult);
    }
  });
  document.body.appendChild(tab);
  reopenTab = tab;
}

function showReopenTab() {
  createReopenTab();
  // small rAF delay so the CSS transition fires
  requestAnimationFrame(() => {
    requestAnimationFrame(() => reopenTab?.classList.add('pg-reopen-tab-visible'));
  });
}

function hideReopenTab() {
  reopenTab?.classList.remove('pg-reopen-tab-visible');
}

function removeReopenTab() {
  if (reopenTab) {
    reopenTab.remove();
    reopenTab = null;
  }
}

// ─── Open Email Warning Banner ────────────────────────────────────────────────

let bannerTimeout = null;
function checkOpenEmail() {
  clearTimeout(bannerTimeout);
  bannerTimeout = setTimeout(async () => {
    const openEmail = document.querySelector('.h7, .adn.ads');

    // No email open → hide the reopen tab
    if (!openEmail) {
      removeReopenTab();
      currentEmailResult = null;
      return;
    }

    if (openEmail.querySelector('.pg-banner')) return;

    const messageId = getOpenEmailMessageId();
    if (!messageId) return;

    const result = await getBestResultForMessage(messageId, true);
    if (!result) return;

    CACHE.set(messageId, result);
    currentEmailResult = result;
    updateRowVisualByMessageId(messageId, result);

    // If sidebar is open for this message, refresh it with latest (often FINAL) result.
    const sidebar = document.getElementById('pg-sidebar');
    if (sidebar) {
      openSidebar(result, messageId);
    }

    if (result.label === 'safe') return;

    showWarningBanner(openEmail, result);
  }, 800);
}

function getOpenEmailMessageId() {
  // Prefer concrete Gmail message ids from open message containers.
  const selectors = [
    '[data-legacy-message-id]',
    '[data-message-id]',
    'div.adn[data-legacy-message-id]',
    'div.h7[data-legacy-message-id]'
  ];

  for (const sel of selectors) {
    const el = document.querySelector(sel);
    if (!el) continue;
    const raw =
      el.getAttribute('data-legacy-message-id') ||
      el.getAttribute('data-message-id') ||
      '';
    if (!raw) continue;
    // Gmail sometimes prefixes values (e.g. msg-f:...). Keep only trailing token.
    const cleaned = raw.includes(':') ? raw.split(':').pop() : raw;
    if (cleaned) {
      lastKnownMessageId = cleaned;
      return cleaned;
    }
  }

  // Fallback to currently selected inbox row.
  const selectedRow = document.querySelector('tr.zA[aria-selected="true"]');
  const selectedId = selectedRow?.getAttribute('data-pg-message-id') || extractMessageIdFromRow(selectedRow || document.createElement('tr'));
  if (selectedId) {
    lastKnownMessageId = selectedId;
    return selectedId;
  }

  // Last fallback: permissive hash extraction for old Gmail routes.
  const hashMatch = (window.location.hash || '').match(/#(?:inbox\/|all\/|search\/[^/]+\/)?([A-Za-z0-9]+)/);
  if (hashMatch?.[1]) {
    lastKnownMessageId = hashMatch[1];
    return hashMatch[1];
  }

  return lastKnownMessageId;
}

function showWarningBanner(container, result) {
  const existing = document.querySelector('.pg-banner');
  if (existing) existing.remove();

  const banner = document.createElement('div');
  banner.className = `pg-banner pg-banner-${result.label}`;
  banner.innerHTML = `
    <div class="pg-banner-content">
      <div class="pg-banner-left">
        <span class="pg-banner-icon">${result.label === 'phishing' ? '🚨' : '⚠️'}</span>
        <div class="pg-banner-text">
          <strong>${result.label === 'phishing' ? 'Phishing Email Detected' : 'Suspicious Email'}</strong>
          <span>Risk Score: ${result.score}/100 — ${result.reasons[0]}</span>
        </div>
      </div>
      <div class="pg-banner-actions">
        <button class="pg-btn-details" id="pg-open-sidebar">View Details</button>
        <button class="pg-btn-dismiss" id="pg-dismiss-banner">✕</button>
      </div>
    </div>
  `;

  container.insertBefore(banner, container.firstChild);

  document.getElementById('pg-dismiss-banner')?.addEventListener('click', () => banner.remove());
  document.getElementById('pg-open-sidebar')?.addEventListener('click', () => openSidebar(result));
}

// ─── Sidebar ──────────────────────────────────────────────────────────────────

function openSidebar(result, messageId) {
  closeSidebar();

  // Store result so reopen tab can reuse it
  currentEmailResult = result;
  hideReopenTab();

  const sidebar = document.createElement('div');
  sidebar.className = 'pg-sidebar';
  sidebar.id = 'pg-sidebar';

  const scoreColor = result.label === 'phishing' ? '#ef4444' : result.label === 'suspicious' ? '#f59e0b' : '#10b981';
  const scoreLabel = result.label === 'phishing' ? 'PHISHING' : result.label === 'suspicious' ? 'SUSPICIOUS' : 'SAFE';
  const progressWidth = result.score;
  const scanMode = result.deepScanEnabled ? 'FINAL (Opened Email)' : 'BASE (Inbox Quick Scan)';
  const deepUnavailable = (result.flags || []).includes('DEEP_SCAN_UNAVAILABLE') || (result.flags || []).includes('ANALYSIS_SERVICE_ERROR');
  const deepStatus = result.deepScanEnabled ? 'Deep scan completed' : (deepUnavailable ? 'Deep scan failed' : 'Deep scan not run yet');

  sidebar.innerHTML = `
    <div class="pg-sidebar-inner">

      <!-- Header -->
      <div class="pg-sidebar-header">
        <div class="pg-sidebar-title">
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>
          </svg>
          PhishGuard
        </div>
        <button class="pg-sidebar-close" id="pg-close-sidebar">✕</button>
      </div>

      <!-- Score Card -->
      <div class="pg-score-card" style="--score-color: ${scoreColor}">
        <div class="pg-score-circle">
          <svg viewBox="0 0 120 120" class="pg-score-ring">
            <circle cx="60" cy="60" r="52" fill="none" stroke="rgba(255,255,255,0.1)" stroke-width="10"/>
            <circle cx="60" cy="60" r="52" fill="none" stroke="${scoreColor}" stroke-width="10"
              stroke-dasharray="${2 * Math.PI * 52}"
              stroke-dashoffset="${2 * Math.PI * 52 * (1 - result.score / 100)}"
              stroke-linecap="round"
              transform="rotate(-90 60 60)"/>
          </svg>
          <div class="pg-score-number">${result.score}</div>
        </div>
        <div class="pg-score-info">
          <div class="pg-score-label" style="color: ${scoreColor}">${scoreLabel}</div>
          <div class="pg-score-desc">${result.label === 'phishing' ? 'High risk — do not click links or reply' : result.label === 'suspicious' ? 'Proceed with caution' : 'This email appears safe'}</div>
        </div>
      </div>

      <div class="pg-section">
        <div class="pg-section-title">🧭 Scan Status</div>
        <div class="pg-analysis-grid">
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Mode</span>
            <span class="pg-analysis-value">${scanMode}</span>
          </div>
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Deep Scan</span>
            <span class="pg-analysis-value ${result.deepScanEnabled ? 'pg-value-safe' : (deepUnavailable ? 'pg-value-danger' : '')}">${deepStatus}</span>
          </div>
        </div>
      </div>

      <!-- Reasons -->
      <div class="pg-section">
        <div class="pg-section-title">⚠️ Risk Factors</div>
        <div class="pg-reasons">
          ${result.reasons.map(r => `
            <div class="pg-reason-item">
              <span class="pg-reason-dot" style="background:${scoreColor}"></span>
              <span>${r}</span>
            </div>
          `).join('')}
        </div>
      </div>

      <!-- Sender Analysis -->
      <div class="pg-section">
        <div class="pg-section-title">📧 Sender Analysis</div>
        <div class="pg-analysis-grid">
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Display Name</span>
            <span class="pg-analysis-value">${result.senderAnalysis?.displayName || 'Unknown'}</span>
          </div>
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Domain</span>
            <span class="pg-analysis-value ${result.senderAnalysis?.domainMismatch ? 'pg-value-danger' : ''}">${result.senderAnalysis?.domain || 'Unknown'}</span>
          </div>
          ${result.senderAnalysis?.replyTo ? `
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Reply-To</span>
            <span class="pg-analysis-value pg-value-danger">${result.senderAnalysis.replyTo}</span>
          </div>` : ''}
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Domain Match</span>
            <span class="pg-analysis-value ${result.senderAnalysis?.domainMismatch ? 'pg-value-danger' : 'pg-value-safe'}">${result.senderAnalysis?.domainMismatch ? '✗ Mismatch' : '✓ Matches'}</span>
          </div>
        </div>
      </div>

      <!-- URL Analysis -->
      <div class="pg-section">
        <div class="pg-section-title">🔗 Link Analysis</div>
        <div class="pg-url-stats">
          <div class="pg-url-stat">
            <span class="pg-url-stat-num">${result.urlScan?.total ?? result.urlAnalysis?.total ?? 0}</span>
            <span class="pg-url-stat-label">Total Links</span>
          </div>
          <div class="pg-url-stat ${(result.urlScan?.flagged ?? result.urlAnalysis?.suspicious ?? 0) > 0 ? 'pg-url-stat-danger' : ''}">
            <span class="pg-url-stat-num">${result.urlScan?.flagged ?? result.urlAnalysis?.suspicious ?? 0}</span>
            <span class="pg-url-stat-label">Flagged</span>
          </div>
        </div>

        ${result.urlScan?.details?.length > 0 ? `
        <div class="pg-url-list">
          ${result.urlScan.details.map(u => {
            const itemColor = u.label === 'phishing' ? '#ef4444' : u.label === 'suspicious' ? '#f59e0b' : '#10b981';
            return `
            <div class="pg-url-item">
              <div class="pg-url-item-row">
                <span class="pg-url-text">${u.url?.length > 62 ? u.url.slice(0, 62) + '…' : u.url}</span>
                <span class="pg-url-badge" style="background:${itemColor}22;color:${itemColor}">${Math.round(u.score || 0)}/100</span>
              </div>
              <div class="pg-url-meta">${(u.label || 'safe').toUpperCase()} ${u.status === 'pending' ? '• pending re-scan' : ''}</div>
            </div>`;
          }).join('')}
        </div>` : (result.urlAnalysis?.urls || []).length > 0 ? `
        <div class="pg-url-list">
          ${result.urlAnalysis.urls.map(u => `
            <div class="pg-url-item">
              <span class="pg-url-text">${u.length > 50 ? u.slice(0, 50) + '…' : u}</span>
            </div>
          `).join('')}
        </div>` : ''}
      </div>

      <div class="pg-section">
        <div class="pg-section-title">🧾 Document / QR / AI Scan</div>
        <div class="pg-analysis-grid">
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Deep Scan</span>
            <span class="pg-analysis-value ${result.deepScanEnabled ? 'pg-value-safe' : ''}">${result.deepScanEnabled ? 'Enabled' : 'Not run'}</span>
          </div>
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Document Risk</span>
            <span class="pg-analysis-value ${(result.docScan?.score || 0) >= 40 ? 'pg-value-danger' : ''}>${Math.round(result.docScan?.score || 0)}/100</span>
          </div>
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">QR Risk</span>
            <span class="pg-analysis-value ${(result.qrScan?.score || 0) >= 40 ? 'pg-value-danger' : ''}>${Math.round(result.qrScan?.score || 0)}/100</span>
          </div>
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">AI Context Risk</span>
            <span class="pg-analysis-value ${(result.aiAssessment?.score || 0) >= 40 ? 'pg-value-danger' : ''}>${Math.round(result.aiAssessment?.score || 0)}/100</span>
          </div>
        </div>
      </div>

      ${(result.scoreBreakdown && (result.scoreBreakdown.finalScore !== undefined)) ? `
      <div class="pg-section">
        <div class="pg-section-title">📊 Final Score Breakdown</div>
        <div class="pg-analysis-grid">
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Base Phishing Score</span>
            <span class="pg-analysis-value">${Math.round(result.scoreBreakdown.baseScore || 0)}/100</span>
          </div>
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">URL Score</span>
            <span class="pg-analysis-value">${Math.round(result.scoreBreakdown.urlScore || 0)}/100</span>
          </div>
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Document Score</span>
            <span class="pg-analysis-value">${Math.round(result.scoreBreakdown.docScore || 0)}/100</span>
          </div>
          <div class="pg-analysis-row">
            <span class="pg-analysis-label">Final Phishing Score</span>
            <span class="pg-analysis-value ${(result.scoreBreakdown.finalScore || 0) >= 70 ? 'pg-value-danger' : (result.scoreBreakdown.finalScore || 0) >= 60 ? '' : 'pg-value-safe'}">${Math.round(result.scoreBreakdown.finalScore || 0)}/100</span>
          </div>
        </div>
      </div>` : ''}

      <!-- Flags -->
      ${result.flags?.length > 0 ? `
      <div class="pg-section">
        <div class="pg-section-title">🚩 Detected Flags</div>
        <div class="pg-flags">
          ${result.flags.map(f => `<span class="pg-flag">${f.replace(/_/g, ' ')}</span>`).join('')}
        </div>
      </div>` : ''}

      <div class="pg-footer">Powered by PhishGuard ML</div>
    </div>
  `;

  document.body.appendChild(sidebar);
  currentSidebar = sidebar;

  // Animate in
  requestAnimationFrame(() => sidebar.classList.add('pg-sidebar-open'));

  sidebar.querySelector('#pg-close-sidebar')?.addEventListener('click', closeSidebar);
}

function closeSidebar() {
  const sidebar = document.getElementById('pg-sidebar');
  if (sidebar) {
    sidebar.classList.remove('pg-sidebar-open');
    setTimeout(() => sidebar.remove(), 300);
  }
  currentSidebar = null;

  // Show reopen tab only while an email is still open
  if (currentEmailResult && getOpenEmailMessageId()) {
    showReopenTab();
  }
}

// ─── Start ────────────────────────────────────────────────────────────────────

// Wait for Gmail to load
if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', init);
} else {
  setTimeout(init, 2000);
}
