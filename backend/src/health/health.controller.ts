import { Controller, Get, Header } from '@nestjs/common';

@Controller()
export class HealthController {
  @Get('health')
  check() {
    return { status: 'ok', service: 'kahaniq-backend' };
  }

  @Get('privacy')
  @Header('Content-Type', 'text/html; charset=utf-8')
  privacyPolicy(): string {
    return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>KAHANIQ — Privacy Policy</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; max-width: 760px; margin: 40px auto; padding: 0 20px; line-height: 1.6; color: #1f2937; }
    h1, h2 { color: #111827; }
  </style>
</head>
<body>
  <h1>KAHANIQ Privacy Policy</h1>
  <p>Last updated: December 21, 2026</p>
  <p>KAHANIQ ("we", "our", "us") provides an AI interactive storytelling and roleplay mobile application.</p>
  <h2>1. Information We Collect</h2>
  <ul>
    <li><strong>Account Information:</strong> Email address, username, and securely hashed password when you register.</li>
    <li><strong>Story &amp; Chat Data:</strong> Messages, story progress, character memory facts, and preferences you share during roleplay.</li>
    <li><strong>Wallet &amp; Usage Logs:</strong> Coin balance and transaction records for AI chat usage.</li>
  </ul>
  <h2>2. How We Use Information</h2>
  <p>We use your data solely to authenticate your account, persist story continuity and character memory, and generate AI responses.</p>
  <h2>3. Third-Party Services</h2>
  <p>Chat prompts are processed via OpenRouter AI inference providers to generate story responses. We do not sell your personal data or use third-party advertising trackers.</p>
  <h2>4. Data Deletion</h2>
  <p>You can permanently delete your account and associated data at any time from the app or via the authenticated <code>DELETE /auth/account</code> endpoint.</p>
  <h2>5. Contact</h2>
  <p>For privacy questions, contact the KAHANIQ support team through the Google Play Store listing.</p>
</body>
</html>`;
  }
}
