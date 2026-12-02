import crypto from "crypto";

function getEncryptionKey(): Buffer {
  const secret = process.env.API_KEYS_ENCRYPTION_KEY;
  if (!secret || secret.trim().length < 8) {
    throw new Error(
      "Variable d'environnement API_KEYS_ENCRYPTION_KEY manquante ou trop courte."
    );
  }
  const trimmed = secret.trim();
  if (/^[0-9a-fA-F]{64}$/.test(trimmed)) {
    return Buffer.from(trimmed, "hex");
  }
  return crypto.createHash("sha256").update(trimmed).digest();
}

export function encryptSecret(plainText: string): string | null {
  const clean = plainText.trim();
  if (!clean) return null;

  const key = getEncryptionKey();
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv("aes-256-gcm", key, iv);

  const encrypted = Buffer.concat([
    cipher.update(clean, "utf8"),
    cipher.final(),
  ]);
  const authTag = cipher.getAuthTag();

  return [
    iv.toString("base64"),
    authTag.toString("base64"),
    encrypted.toString("base64"),
  ].join(".");
}

export function decryptSecret(payload: string | null | undefined): string {
  if (!payload || !payload.trim()) return "";

  const parts = payload.split(".");
  if (parts.length !== 3) {
    throw new Error("Format de secret chiffré invalide.");
  }

  const [ivB64, tagB64, dataB64] = parts;
  const key = getEncryptionKey();
  const iv = Buffer.from(ivB64, "base64");
  const authTag = Buffer.from(tagB64, "base64");
  const encrypted = Buffer.from(dataB64, "base64");

  const decipher = crypto.createDecipheriv("aes-256-gcm", key, iv);
  decipher.setAuthTag(authTag);

  const decrypted = Buffer.concat([
    decipher.update(encrypted),
    decipher.final(),
  ]);

  return decrypted.toString("utf8");
}