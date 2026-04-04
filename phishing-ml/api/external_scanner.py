"""
api/external_scanner.py
Deep threat scanning helpers for URLs, document indicators, and QR-like lures.
"""

import base64
import json
import logging
import os
from typing import Any, Dict, List
from urllib import request, parse, error

logger = logging.getLogger(__name__)


class ExternalThreatScanner:
    def __init__(self):
        # Environment variables can override these defaults.
        self.vt_api_key = os.getenv(
            "VIRUSTOTAL_API_KEY",
            "1c9b7572ad7293c34676e9f2c36d121d2df74a660ff5953c63925fbe118183a3",
        )
        self.openrouter_api_key = os.getenv(
            "OPENROUTER_API_KEY",
            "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",
        )
        self.openrouter_model = os.getenv("OPENROUTER_MODEL", "qwen/qwen3.6-plus:free")
        self.max_urls_to_scan = int(os.getenv("VT_MAX_URLS", "3"))
        self.vt_timeout_sec = int(os.getenv("VT_TIMEOUT_SEC", "4"))
        self.openrouter_timeout_sec = int(os.getenv("OPENROUTER_TIMEOUT_SEC", "6"))

    def _http_json(self, req: request.Request, timeout: int = 4) -> Dict[str, Any]:
        with request.urlopen(req, timeout=timeout) as resp:
            return json.loads(resp.read().decode("utf-8"))

    def scan_urls(self, urls: List[str]) -> List[Dict[str, Any]]:
        if not self.vt_api_key:
            return []

        findings: List[Dict[str, Any]] = []
        for raw_url in urls[: self.max_urls_to_scan]:
            try:
                url_id = base64.urlsafe_b64encode(raw_url.encode("utf-8")).decode("utf-8").strip("=")
                vt_req = request.Request(
                    f"https://www.virustotal.com/api/v3/urls/{url_id}",
                    headers={"x-apikey": self.vt_api_key},
                    method="GET",
                )
                data = self._http_json(vt_req, timeout=self.vt_timeout_sec)
                stats = data.get("data", {}).get("attributes", {}).get("last_analysis_stats", {})
            except error.HTTPError as http_err:
                # Unknown URL: submit it for asynchronous scan and return pending state.
                if http_err.code == 404:
                    try:
                        submit_req = request.Request(
                            "https://www.virustotal.com/api/v3/urls",
                            headers={
                                "x-apikey": self.vt_api_key,
                                "Content-Type": "application/x-www-form-urlencoded",
                            },
                            data=parse.urlencode({"url": raw_url}).encode("utf-8"),
                            method="POST",
                        )
                        self._http_json(submit_req, timeout=self.vt_timeout_sec)
                    except Exception:
                        pass

                    findings.append(
                        {
                            "url": raw_url,
                            "status": "pending",
                            "malicious": 0,
                            "suspicious": 0,
                            "harmless": 0,
                            "undetected": 0,
                            "score": 10,
                            "label": "suspicious",
                        }
                    )
                    continue

                logger.warning(f"VirusTotal scan failed for URL {raw_url}: {http_err}")
                continue
            except Exception as ex:
                logger.warning(f"VirusTotal scan failed for URL {raw_url}: {ex}")
                continue

            malicious = int(stats.get("malicious", 0) or 0)
            suspicious = int(stats.get("suspicious", 0) or 0)
            harmless = int(stats.get("harmless", 0) or 0)
            undetected = int(stats.get("undetected", 0) or 0)
            total = max(malicious + suspicious + harmless + undetected, 1)
            hit_rate = (malicious + suspicious) / total
            score = round(min(100, max(0, hit_rate * 100)))
            label = "phishing" if score >= 70 else "suspicious" if score >= 40 else "safe"

            findings.append(
                {
                    "url": raw_url,
                    "status": "scanned",
                    "malicious": malicious,
                    "suspicious": suspicious,
                    "harmless": harmless,
                    "undetected": undetected,
                    "score": score,
                    "label": label,
                }
            )

        return findings

    def summarize_url_findings(self, findings: List[Dict[str, Any]]) -> Dict[str, Any]:
        if not findings:
            return {"total": 0, "scanned": 0, "flagged": 0, "score": 0, "label": "safe", "details": []}

        scanned = [f for f in findings if f.get("status") == "scanned"]
        flagged = [f for f in findings if f.get("label") in {"phishing", "suspicious"}]
        max_score = max((int(f.get("score", 0) or 0) for f in findings), default=0)
        label = "phishing" if max_score >= 70 else "suspicious" if max_score >= 40 else "safe"

        return {
            "total": len(findings),
            "scanned": len(scanned),
            "flagged": len(flagged),
            "score": max_score,
            "label": label,
            "details": findings,
        }

    def scan_documents(self, attachments: List[Dict[str, Any]], urls: List[str]) -> Dict[str, Any]:
        doc_exts = (".pdf", ".doc", ".docx", ".xls", ".xlsx", ".ppt", ".pptx", ".zip", ".rar")
        macro_terms = ("invoice", "statement", "urgent", "password", "verify")

        doc_names = [a.get("filename", "") for a in (attachments or []) if a.get("filename", "").lower().endswith(doc_exts)]
        doc_links = [u for u in (urls or []) if u.lower().split("?")[0].endswith(doc_exts)]

        score = 0
        reasons: List[str] = []

        if doc_names:
            score += min(35, 10 * len(doc_names))
            reasons.append(f"Contains {len(doc_names)} document attachment(s)")

        if doc_links:
            score += min(30, 8 * len(doc_links))
            reasons.append(f"Contains {len(doc_links)} document link(s)")

        suspicious_named = [n for n in doc_names if any(term in n.lower() for term in macro_terms)]
        if suspicious_named:
            score += 20
            reasons.append("Document filenames use common phishing lure terms")

        label = "phishing" if score >= 70 else "suspicious" if score >= 40 else "safe"
        return {
            "totalDocs": len(doc_names) + len(doc_links),
            "score": min(score, 100),
            "label": label,
            "reasons": reasons,
        }

    def scan_qr(self, body: str, attachments: List[Dict[str, Any]], urls: List[str]) -> Dict[str, Any]:
        text = (body or "").lower()
        qr_terms = ("qr", "qr code", "scan code", "scan the code")
        qr_domains = ("qrco.de", "qrcodes.pro", "bit.ly", "tinyurl.com")
        image_mimes = {"image/png", "image/jpeg", "image/jpg", "image/webp"}

        score = 0
        reasons: List[str] = []

        if any(term in text for term in qr_terms):
            score += 30
            reasons.append("Body contains QR-code lure language")

        image_attachments = [a for a in (attachments or []) if (a.get("mimeType") or "").lower() in image_mimes]
        if image_attachments:
            score += min(25, 8 * len(image_attachments))
            reasons.append(f"Contains {len(image_attachments)} image attachment(s)")

        qrish_links = [u for u in (urls or []) if any(d in u.lower() for d in qr_domains)]
        if qrish_links:
            score += min(30, 10 * len(qrish_links))
            reasons.append("Contains shortened/QR redirect link(s)")

        label = "phishing" if score >= 70 else "suspicious" if score >= 40 else "safe"
        return {
            "score": min(score, 100),
            "label": label,
            "reasons": reasons,
        }

    def assess_email_with_openrouter(
        self,
        subject: str,
        sender: str,
        body: str,
        urls: List[str],
        attachments: List[Dict[str, Any]],
        url_findings: List[Dict[str, Any]],
    ) -> Dict[str, Any]:
        if not self.openrouter_api_key:
            return {"score": 0, "label": "safe", "reasons": []}

        prompt = {
            "subject": subject,
            "from": sender,
            "body_excerpt": (body or "")[:1500],
            "urls": urls[:10],
            "attachments": attachments[:10],
            "url_findings": url_findings[:10],
            "instruction": "Return strict JSON: {score:int 0-100, label:'safe'|'suspicious'|'phishing', reasons:[max 4 strings]}",
        }

        payload = {
            "model": self.openrouter_model,
            "messages": [
                {
                    "role": "system",
                    "content": "You are a phishing analyst. Return only strict JSON with no markdown.",
                },
                {
                    "role": "user",
                    "content": json.dumps(prompt),
                },
            ],
            "extra_body": {"reasoning": {"enabled": True}},
            "temperature": 0.1,
        }

        req = request.Request(
            "https://openrouter.ai/api/v1/chat/completions",
            headers={
                "Authorization": f"Bearer {self.openrouter_api_key}",
                "Content-Type": "application/json",
            },
            data=json.dumps(payload).encode("utf-8"),
            method="POST",
        )

        try:
            data = self._http_json(req, timeout=self.openrouter_timeout_sec)
            content = data.get("choices", [{}])[0].get("message", {}).get("content", "")
            parsed = json.loads(content)
            score = int(parsed.get("score", 0) or 0)
            score = max(0, min(100, score))
            label = parsed.get("label", "safe")
            if label not in {"safe", "suspicious", "phishing"}:
                label = "phishing" if score >= 70 else "suspicious" if score >= 40 else "safe"
            reasons = parsed.get("reasons", [])
            if not isinstance(reasons, list):
                reasons = []
            return {"score": score, "label": label, "reasons": reasons[:4]}
        except Exception as ex:
            logger.warning(f"OpenRouter assessment failed: {ex}")
            return {"score": 0, "label": "safe", "reasons": []}


_scanner: ExternalThreatScanner | None = None


def get_external_scanner() -> ExternalThreatScanner:
    global _scanner
    if _scanner is None:
        _scanner = ExternalThreatScanner()
    return _scanner
