export function getValidatedJwtSecret(): string {
  const isProd = process.env.NODE_ENV === 'production';
  const secret = process.env.JWT_SECRET?.trim();
  if (isProd) {
    if (!secret || secret === 'dev-only-change-in-prod' || secret.length < 32) {
      throw new Error(
        'FATAL: JWT_SECRET must be set to a strong secret (>= 32 chars) in production',
      );
    }
    return secret;
  }
  return secret || 'dev-only-change-in-prod';
}
