# 🛡️ PhishGuard — Gmail Phishing Detector Chrome Extension

A Chrome extension that scans your Gmail inbox in real-time and color-codes emails based on phishing risk.

---

## 📁 File Structure

```
phishing-extension/
├── manifest.json       # Extension config (Manifest V3)
├── background.js       # Service worker — auth, Gmail API, mock ML analysis
├── content.js          # Gmail DOM injection — row coloring, badges, sidebar
├── styles.css          # All Gmail overlay styles
├── popup.html          # Extension popup UI
├── popup.js            # Popup logic
├── icons/              # Extension icons (add your own PNG icons here)
│   ├── icon16.png
│   ├── icon48.png
│   └── icon128.png
└── README.md
```

---

## ⚙️ Setup Instructions

### Step 1: Google Cloud Console Setup

1. Go to https://console.cloud.google.com
2. Create a new project → name it "PhishGuard"
3. Go to **APIs & Services → Enable APIs**
4. Enable: **Gmail API**
5. Go to **APIs & Services → OAuth consent screen**
   - User type: External
   - App name: PhishGuard
   - Add scope: `https://www.googleapis.com/auth/gmail.readonly`
6. Go to **APIs & Services → Credentials**
   - Create Credentials → OAuth 2.0 Client ID
   - Application type: **Chrome Extension**
   - Add your Extension ID (get it after loading unpacked)
   - Copy the **Client ID**

### Step 2: Update manifest.json

Replace in `manifest.json`:
```json
"client_id": "10790615338-ik2perlsspt36ra5i1ehnq9v0m4vi6ef.apps.googleusercontent.com"
```

### Step 3: Add Icons

Add PNG icons to the `icons/` folder:
- icon16.png (16×16)
- icon48.png (48×48)  
- icon128.png (128×128)

You can use any shield/security icon. Free icons at: https://icons8.com

### Step 4: Load in Chrome

1. Open Chrome → go to `chrome://extensions`
2. Enable **Developer Mode** (top right toggle)
3. Click **Load unpacked**
4. Select the `phishing-extension/` folder
5. Copy the **Extension ID** shown
6. Go back to Google Cloud Console → update OAuth Client ID with this Extension ID

### Step 5: Connect Real ML Backend (Later)

In `background.js`, replace:
```javascript
const MOCK_API_URL = "https://your-api.railway.app/analyze";
```
With your real Railway/deployed FastAPI URL.

---

## 🎨 UI Features

| Feature | Description |
|---|---|
| 🔴 Red row | Phishing score > 70 |
| 🟡 Yellow row | Suspicious score 41–70 |
| 🟢 Green border | Safe score 0–40 |
| Score badge | Shows score on each email row |
| Warning banner | Appears when opening a phishing/suspicious email |
| Sidebar panel | Detailed analysis: score, reasons, sender analysis, links |

---

## 🔌 API Contract

When your ML backend is ready, it should accept:

```
POST /analyze
Content-Type: application/json

{
  "subject": "Urgent: Verify your account",
  "from": "PayPal Support <noreply@paypa1.tk>",
  "replyTo": "harvest@evil.com",
  "body": "Click here to verify...",
  "urls": ["http://paypa1.tk/verify"]
}
```

And return:

```json
{
  "score": 87,
  "label": "phishing",
  "reasons": ["Sender domain doesn't match display name", "Contains urgency language"],
  "flags": ["DOMAIN_MISMATCH", "URGENT_LANGUAGE"],
  "senderAnalysis": {
    "displayName": "PayPal Support",
    "domain": "paypa1.tk",
    "replyTo": "harvest@evil.com",
    "domainMismatch": true
  },
  "urlAnalysis": {
    "total": 3,
    "suspicious": 2,
    "urls": ["http://paypa1.tk/verify"]
  }
}
```

---

## 🚀 Current Status

- ✅ Mock ML analysis (keyword-based scoring, works without backend)
- ✅ Gmail row color coding
- ✅ Score badges
- ✅ Warning banner
- ✅ Detailed sidebar
- ✅ Google OAuth sign-in
- ⏳ Real ML backend (build separately)
- ⏳ Stats persistence

---

## 📦 Tech Stack

- **Extension**: Manifest V3, Vanilla JS
- **Auth**: Chrome Identity API + Google OAuth 2.0
- **Email fetching**: Gmail REST API
- **ML Backend (later)**: FastAPI + LightGBM hosted on Railway
