// Calls the same Supabase database functions as the website. Every call carries the
// user's Firebase ID token; Supabase verifies it and row level security decides access.
import { SUPABASE_PUBLISHABLE_KEY, SUPABASE_URL } from './config'
import { auth } from './firebase'

export class ApiError extends Error {
  constructor(public status: number, public code: string, message: string) { super(message) }
}

const FRIENDLY: Record<string, string> = {
  '23505': 'This record already exists.',
  '23514': 'Invalid value supplied.',
  '22P02': 'Invalid value supplied.',
  '42501': 'You do not have permission to perform this action.',
}

type ErrBody = { message?: string; error?: string; code?: string } | null

function parseError(status: number, body: ErrBody): ApiError {
  const raw = body?.message || body?.error || `Request failed (${status})`
  const m = /^([A-Z_]+)(?::\s*(.*))?$/s.exec(raw)
  if (m && body?.code === 'P0001') {
    const msg = m[2] || m[1].replace(/_/g, ' ').toLowerCase()
    return new ApiError(status, m[1], msg.charAt(0).toUpperCase() + msg.slice(1))
  }
  if (body?.code && FRIENDLY[body.code]) return new ApiError(status, body.code, FRIENDLY[body.code])
  if (status === 401 || /jwt/i.test(raw)) return new ApiError(401, 'SESSION', 'Your session has ended. Please sign in again.')
  return new ApiError(status, body?.code || 'ERROR', raw)
}

/** POST /rest/v1/rpc/<name> with named arguments. */
export async function rpc<T = unknown>(name: string, args: Record<string, unknown> = {}): Promise<T> {
  const headers: Record<string, string> = {
    apikey: SUPABASE_PUBLISHABLE_KEY, 'Content-Type': 'application/json', Accept: 'application/json',
  }
  const user = auth.currentUser
  if (user) headers.Authorization = `Bearer ${await user.getIdToken()}`
  let res: Response
  try {
    res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/${name}`, { method: 'POST', headers, body: JSON.stringify(args) })
  } catch {
    throw new ApiError(0, 'NETWORK', 'Cannot reach the server. Check your internet connection.')
  }
  const text = await res.text()
  let body: unknown = null
  try { body = text ? JSON.parse(text) : null } catch { body = { message: text } }
  if (!res.ok) throw parseError(res.status, body as ErrBody)
  return body as T
}
