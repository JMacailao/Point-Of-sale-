import * as Crypto from 'expo-crypto'

export const toCents = (v: unknown) => Math.round((Number(v) || 0) * 100)
export const fromCents = (c: number) => c / 100

export function money(v: unknown, currency = 'PHP') {
  const n = Number(v) || 0
  try {
    return new Intl.NumberFormat('en-PH', { style: 'currency', currency }).format(n)
  } catch {
    return `₱${n.toFixed(2)}`
  }
}

export const PAYMENT: Record<string, string> = {
  cash: 'Cash', gcash: 'GCash', maya: 'Maya', other: 'Card / Other', bank_transfer: 'Bank transfer',
}

/** YYYY-MM-DD for "today" in the store's time zone (the database groups sales by it). */
export function todayIn(timeZone: string) {
  try {
    return new Intl.DateTimeFormat('en-CA', { timeZone, year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date())
  } catch {
    return new Date().toISOString().slice(0, 10)
  }
}

export function dateTime(iso: string, timeZone?: string) {
  try {
    return new Intl.DateTimeFormat('en-PH', { timeZone, dateStyle: 'medium', timeStyle: 'short' }).format(new Date(iso))
  } catch {
    return iso
  }
}

export const EMAIL_RE = /^[^@\s]+@[^@\s]+\.[^@\s]+$/

export function passwordProblems(pw: string) {
  const p: string[] = []
  if (pw.length < 8) p.push('at least 8 characters')
  if (!/[a-z]/.test(pw)) p.push('a lowercase letter')
  if (!/[A-Z]/.test(pw)) p.push('an uppercase letter')
  if (!/\d/.test(pw)) p.push('a number')
  return p
}

/**
 * A v4 UUID for process_sale's idempotency key. expo-crypto's randomUUID needs a
 * secure context on the web, so fall back to random bytes when it is missing.
 */
export function newRequestId(): string {
  try {
    const id = Crypto.randomUUID?.()
    if (id) return id
  } catch { /* fall through */ }
  const b = Crypto.getRandomBytes(16)
  b[6] = (b[6] & 0x0f) | 0x40
  b[8] = (b[8] & 0x3f) | 0x80
  const h = Array.from(b, (x) => x.toString(16).padStart(2, '0')).join('')
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-${h.slice(12, 16)}-${h.slice(16, 20)}-${h.slice(20)}`
}
