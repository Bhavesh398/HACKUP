// content.js — Injects PhishGuard into Gmail UI

const CACHE = new Map(); // messageId → analysis result
let authToken = null;
let sidebarOpen = false;
let currentSidebar = null;
let currentEmailResult = null; // last analysis result for the open email
let reopenTab = null;          // floating semicircle reopen button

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
  }

  let result;
  if (CACHE.has(messageId)) {
    result = CACHE.get(messageId);
  } else {
    result = await analyzeEmailById(messageId);
    if (result) CACHE.set(messageId, result);
  }

  if (!result) {
    applyRowStyle(row, 'error', null);
    return;
  }

  applyRowStyle(row, result.label, result.score);
  addCornerMarker(row, result.label);
}

function bindRowClick(row) {
  if (row.getAttribute('data-pg-click-bound') === 'true') return;
  row.setAttribute('data-pg-click-bound', 'true');
  row.style.cursor = 'pointer';

  row.addEventListener('click', () => {
    const messageId = row.getAttribute('data-pg-message-id');
    if (!messageId) return;
    const result = CACHE.get(messageId);
    if (!result) return;
    openSidebar(result, messageId);
  });
}

async function analyzeEmailById(messageId) {
  if (!authToken) return null;
  try {
    const detailsRes = await new Promise(resolve => {
      chrome.runtime.sendMessage({ type: "FETCH_EMAIL_DETAILS", messageId, token: authToken }, res => resolve(res));
    });
    if (!detailsRes?.details) return null;

    const analysisRes = await new Promise(resolve => {
      chrome.runtime.sendMessage({ type: "ANALYZE_EMAIL", payload: detailsRes.details }, res => resolve(res));
    });
    return analysisRes?.result || null;
  } catch (e) {
    return null;
  }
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
  bannerTimeout = setTimeout(() => {
    const openEmail = document.querySelector('.h7, .adn.ads');

    // No email open → hide the reopen tab
    if (!openEmail) {
      removeReopenTab();
      currentEmailResult = null;
      return;
    }

    if (openEmail.querySelector('.pg-banner')) return;

    const threadId = getOpenEmailThreadId();
    if (!threadId || !CACHE.has(threadId)) return;

    const result = CACHE.get(threadId);
    if (result.label === 'safe') return;

    showWarningBanner(openEmail, result);
  }, 800);
}

function getOpenEmailThreadId() {
  const url = window.location.hash;
  const match = url.match(/#(?:inbox\/|all\/)?([a-f0-9]+)/i);
  return match?.[1] || null;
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
            <span class="pg-url-stat-num">${result.urlAnalysis?.total || 0}</span>
            <span class="pg-url-stat-label">Total Links</span>
          </div>
          <div class="pg-url-stat ${(result.urlAnalysis?.suspicious || 0) > 0 ? 'pg-url-stat-danger' : ''}">
            <span class="pg-url-stat-num">${result.urlAnalysis?.suspicious || 0}</span>
            <span class="pg-url-stat-label">Suspicious</span>
          </div>
        </div>
        ${(result.urlAnalysis?.urls || []).length > 0 ? `
        <div class="pg-url-list">
          ${result.urlAnalysis.urls.map(u => `
            <div class="pg-url-item">
              <span class="pg-url-text">${u.length > 50 ? u.slice(0, 50) + '…' : u}</span>
            </div>
          `).join('')}
        </div>` : ''}
      </div>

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
  if (currentEmailResult && getOpenEmailThreadId()) {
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
