import { Controller, Get, Header } from '@nestjs/common';

@Controller()
export class HealthController {
  @Get('health')
  check() {
    return { status: 'ok', service: 'kahaniq-backend' };
  }

  @Get('privacy')
  @Header('Content-Type', 'text/html; charset=utf-8')
  privacy(): string {
    return this.privacyPolicy();
  }

  @Get('privacy-policy')
  @Header('Content-Type', 'text/html; charset=utf-8')
  privacyPolicy(): string {
    return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>KAHANIQ — Privacy Policy</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; max-width: 780px; margin: 36px auto; padding: 0 20px 48px; line-height: 1.65; color: #f5f5f5; background: #0d0d0f; }
    h1, h2 { color: #e6bc69; }
    code { background: #1c1c1f; padding: 2px 6px; border-radius: 4px; }
  </style>
</head>
<body>
  <h1>KAHANIQ Privacy Policy</h1>
  <p>Last updated: December 21, 2026</p>
  <h2>1. Introduction</h2>
  <p>KAHANIQ ("we", "our", "us") provides an AI interactive storytelling and roleplay mobile application.</p>
  <h2>2. Information We Collect</h2>
  <ul>
    <li><strong>Account Information:</strong> Email address, username, and bcrypt-hashed password when you register.</li>
    <li><strong>Profile &amp; Creator Information:</strong> Optional display name, bio, and creator profile details.</li>
    <li><strong>Chat &amp; Story Data:</strong> Messages, conversation history, story progress, character memory facts, and relationship/emotion states.</li>
    <li><strong>Wallet &amp; Usage Records:</strong> Virtual coin balance, transaction history, and AI usage logs.</li>
  </ul>
  <h2>3. How We Use Information</h2>
  <p>We use your data to authenticate your account, maintain story continuity and character memory, manage virtual coin balances, and generate AI responses.</p>
  <h2>4. AI Chat and Story Generation</h2>
  <p>Your chat messages and relevant memory context are sent to our AI orchestration pipeline to generate in-character responses.</p>
  <h2>5. AI Provider and Third-Party Services</h2>
  <p>AI responses are generated via OpenRouter inference providers. Application data is stored in Neon PostgreSQL and hosted on Enzonic Deploy. We do not sell personal data or use third-party ad trackers.</p>
  <h2>6. Data Storage and Security</h2>
  <p>Passwords are hashed with bcrypt and API requests use HTTPS and JWT authentication.</p>
  <h2>7. Data Sharing</h2>
  <p>We share prompt context only with our configured AI inference provider as required to generate story responses.</p>
  <h2>8. Data Retention</h2>
  <p>Account, story, and conversation data are retained while your account remains active.</p>
  <h2>9. Account Deletion and User Rights</h2>
  <p>You may permanently delete your account and associated records via <code>DELETE /auth/account</code>.</p>
  <h2>10. Children's Privacy</h2>
  <p>KAHANIQ is not intended for children under 13 (or the applicable age of digital consent in your jurisdiction).</p>
  <h2>11. International Data Transfers</h2>
  <p>Your data may be processed on cloud servers located outside India (including AWS Singapore and US hosting regions).</p>
  <h2>12. Policy Updates</h2>
  <p>We may update this Privacy Policy periodically and will update the date above.</p>
  <h2>13. Contact Information</h2>
  <p>Contact: [Insert Verified Support Email]</p>
</body>
</html>`;
  }
}
