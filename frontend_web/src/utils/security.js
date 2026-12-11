// src/utils/security.js

/**
 * Genera un hash SHA-256 en el navegador para evitar guardar
 * contraseñas en texto plano dentro de db.json durante pruebas.
 */
export async function hashPasswordBrowser(plainPassword) {
  const password = String(plainPassword ?? "");
  if (!password) return "";

  const encoder = new TextEncoder();
  const data = encoder.encode(password);
  const hashBuffer = await crypto.subtle.digest("SHA-256", data);
  const hashArray = Array.from(new Uint8Array(hashBuffer));

  return hashArray.map((b) => b.toString(16).padStart(2, "0")).join("");
}

/**
 * Enmascara parcialmente un correo electrónico para mostrarlo de forma segura.
 * Ejemplo: "daniel@sigap.local" -> "da***@sigap.local"
 */
export function maskEmail(email) {
  const clean = String(email ?? "").trim();
  const [localPart, domain] = clean.split("@");
  if (!localPart || !domain) return clean;

  const visible = localPart.slice(0, 2);
  return `${visible}***@${domain}`;
}

/**
 * Limpia espacios extremos y neutraliza caracteres < y > en entradas de texto.
 */
export function sanitizeText(value) {
  return String(value ?? "")
    .trim()
    .replace(/[<>]/g, "");
}