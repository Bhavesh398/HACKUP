# PhishGuard

Advanced anti-phishing platform for web, mobile-friendly usage, WhatsApp scanning, and security awareness.

## Team

- Team Name: Rodgers
- Team Members:
  - Princess Jain
  - Bhavesh Jain

## Core Features

- Link Scanner: Real-time malicious URL detection
- Email Shield: Flags phishing email patterns
- Document Scanner: Analyzes files for threats
- QR Scanner: Decodes risky QR destinations
- WhatsApp Bot: Scans links and QRs
- Report Dashboard: Tracks incidents and trends
- Awareness Hub: Teaches practical cyber safety
- Sandbox Lab: Safe multi-scan testing
- Web App: Unified browser-based protection
- Mobile Access: Phone-friendly protection for users
- Gmail Extension: Reads full mail and attachments

## Tech Stack

### Frontend

- Next.js 15
- React 19
- TypeScript
- Tailwind CSS
- Chart.js and Recharts
- Firebase Auth and Firestore

### Backend and APIs

- FastAPI
- Uvicorn
- Python ML stack:
  - scikit-learn
  - pandas
  - numpy
  - joblib
- File and content parsing:
  - PyMuPDF
  - python-docx
  - python-multipart
  - Pillow
  - pyzbar
- URL intelligence:
  - tldextract
  - validators
- Optional threat intel:
  - VirusTotal API

### Integrations

- Twilio WhatsApp webhook
- Gmail SMTP notifications
- Browser extension rules and local API bridge
- ngrok for public webhook tunneling during local development

## Project Structure

- `Dashboard/phishguard/`: Next.js app, API routes, dashboard, sandbox, extension build
- `phishing-ml/`: FastAPI service and ML models for link, email, document, and QR scans
- `phishing-ml/train/`: Model training scripts

## Prerequisites

- Node.js 18+
- npm
- Python 3.9+
- pip
- Optional for WhatsApp testing: ngrok account and Twilio account

## Environment Setup

Configure these files before running:

- `Dashboard/phishguard/.env.local`
- Optional sandbox mode: `Dashboard/phishguard/.env.sandbox.local`

Important variables:

- `BACKEND_API_URL=http://localhost:8000`
- `NEXT_PUBLIC_BACKEND_API_URL=http://localhost:8000`
- `PORT=8001`
- `TWILIO_WEBHOOK_PATH=/twilio/whatsapp`
- `TWILIO_ACCOUNT_SID=your_sid`
- `TWILIO_AUTH_TOKEN=your_token`
- `VIRUSTOTAL_API_KEY=your_key_optional`
- `GMAIL_SMTP_USER=your_gmail`
- `GMAIL_SMTP_APP_PASSWORD=your_app_password`

## Installation

### 1. Frontend dependencies

From `Dashboard/phishguard`:

```bash
npm install
```

### 2. Python dependencies

From `phishing-ml`:

```bash
pip install -r requirements.txt
```

## Run Everything Locally

Use three terminals.

### Terminal 1: ML API (FastAPI on port 8000)

From `Dashboard/phishguard`:

```bash
npm run ml-api
```

### Terminal 2: Phishing API and Twilio webhook (port 8001)

From `Dashboard/phishguard`:

```bash
npm run phishing-api
```

### Terminal 3: Web app (Next.js on port 3000)

From `Dashboard/phishguard`:

```bash
npm run dev -- -p 3000
```

App URLs:

- Web App: http://localhost:3000
- ML API docs: http://localhost:8000/docs
- Twilio webhook local endpoint: http://localhost:8001/twilio/whatsapp

## Twilio WhatsApp Testing

1. Start ngrok tunnel for port 8001:

```bash
ngrok http 8001
```

2. Copy the public URL and set the Twilio sandbox webhook to:

```text
https://<your-ngrok-domain>/twilio/whatsapp
```

3. Send WhatsApp messages:

- Send URL text for link scan
- Send QR image for QR scan

## Sandbox Mode

Run sandbox frontend:

```bash
npm run dev:sandbox
```

Run sandbox phishing API:

```bash
npm run phishing-api:sandbox
```

Run sandbox ML API:

```bash
npm run ml-api:sandbox
```

Use `Dashboard/phishguard/.env.sandbox.local` for externalized sandbox endpoints:

- `SANDBOX_BACKEND_API_URL`
- `SANDBOX_EXTENSION_API_URL`
- `SANDBOX_TWILIO_WEBHOOK_URL`

## Model Training

From `phishing-ml`:

```bash
python train/train_email_model.py
python train/train_link_model.py
python train/train_doc_model.py
python train/train_qr_model.py
```

## Mobile Access

The application is mobile-friendly and can be used directly in phone browsers.

Suggested usage:

- Open the deployed app URL on a mobile browser
- Use QR scan and report features from a phone
- Use the WhatsApp bot for quick scan workflows

## Gmail Extension Capability

The current extension and email pipeline support scanning and analysis workflows, including full email content and attachment-oriented checks through backend services.

## Notes

- Keep all three services running during full-stack testing.
- Twilio QR scanning requires valid `TWILIO_ACCOUNT_SID` and `TWILIO_AUTH_TOKEN`.
- If WhatsApp URL scanning works but QR fails, check webhook logs and backend image parsing responses.