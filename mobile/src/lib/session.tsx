import AsyncStorage from '@react-native-async-storage/async-storage'
import { onAuthStateChanged, type User } from 'firebase/auth'
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react'
import { ApiError, rpc } from './api'
import { auth, signOutEverywhere } from './firebase'
import type { Context, SetupStatus } from './types'

/**
 * loading   - checking the database and the saved login
 * offline   - the database cannot be reached
 * signedOut - show the login screens
 * webSetup  - first-time setup is not finished: it is done on the website
 * needsStore- signed in to Firebase but has no store yet: finish registration
 * ready     - signed in with a store
 */
export type Phase = 'loading' | 'offline' | 'signedOut' | 'webSetup' | 'needsStore' | 'ready'

type SessionValue = {
  phase: Phase
  status: SetupStatus | null
  ctx: Context | null
  firebaseUser: User | null
  message: string | null
  error: string | null
  can: (...perms: string[]) => boolean
  retry: () => void
  reloadContext: (storeId?: string | null) => Promise<void>
  /** Run a sign-up that makes its own database calls without the auth listener interfering. */
  withAuthBusy: <T>(fn: () => Promise<T>) => Promise<T>
  logout: () => Promise<void>
  clearMessage: () => void
}

const SessionContext = createContext<SessionValue | null>(null)
const STORE_KEY = 'pos.storeId'

export function SessionProvider({ children }: { children: ReactNode }) {
  const [phase, setPhase] = useState<Phase>('loading')
  const [status, setStatus] = useState<SetupStatus | null>(null)
  const [ctx, setCtx] = useState<Context | null>(null)
  const [firebaseUser, setFirebaseUser] = useState<User | null>(null)
  const [message, setMessage] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [attempt, setAttempt] = useState(0)
  const busy = useRef(false)
  const statusRef = useRef<SetupStatus | null>(null)

  const loadContext = useCallback(async (storeId?: string | null) => {
    const saved = storeId ?? (await AsyncStorage.getItem(STORE_KEY).catch(() => null))
    let c: Context
    try {
      c = await rpc<Context>('get_my_context', { p_store_id: saved })
    } catch (err) {
      if (saved && err instanceof ApiError && err.code === 'STORE_ACCESS_DENIED') c = await rpc<Context>('get_my_context', {})
      else throw err
    }
    if (c.store?.id) await AsyncStorage.setItem(STORE_KEY, c.store.id).catch(() => {})
    setCtx(c)
    return c
  }, [])

  const settle = useCallback(async (user: User | null) => {
    setFirebaseUser(user)
    const st = statusRef.current
    if (!user) { setCtx(null); setPhase(st && !st.adminClaimed ? 'webSetup' : 'signedOut'); return }
    setPhase('loading')
    try {
      const c = await loadContext()
      setPhase(c.setup?.pendingStoreSetup || !c.store ? 'webSetup' : 'ready')
    } catch (err) {
      if (err instanceof ApiError && err.code === 'PROFILE_NOT_FOUND' && st?.setupCompleted) {
        setCtx(null)
        setPhase('needsStore')
        return
      }
      setMessage(err instanceof ApiError && err.code === 'SESSION'
        ? 'Supabase did not accept the Firebase sign-in. Enable Firebase under Supabase > Authentication > Third-Party Auth.'
        : (err as Error).message)
      setCtx(null)
      await signOutEverywhere()
    }
  }, [loadContext])

  useEffect(() => {
    let unsub: (() => void) | undefined
    let cancelled = false
    ;(async () => {
      setPhase('loading')
      try {
        const st = await rpc<SetupStatus>('get_setup_status')
        if (cancelled) return
        statusRef.current = st
        setStatus(st)
      } catch (err) {
        if (!cancelled) { setError((err as Error).message); setPhase('offline') }
        return
      }
      unsub = onAuthStateChanged(auth, (user) => {
        if (busy.current) { setFirebaseUser(user); return }
        void settle(user)
      })
    })()
    return () => { cancelled = true; unsub?.() }
  }, [attempt, settle])

  const value = useMemo<SessionValue>(() => ({
    phase, status, ctx, firebaseUser, message, error,
    can: (...perms) => perms.some((p) => ctx?.permissions?.includes(p)),
    retry: () => { setError(null); setAttempt((a) => a + 1) },
    reloadContext: async (storeId) => {
      const c = await loadContext(storeId)
      setPhase(c.setup?.pendingStoreSetup || !c.store ? 'webSetup' : 'ready')
    },
    withAuthBusy: async (fn) => {
      busy.current = true
      try { return await fn() } finally { busy.current = false }
    },
    logout: async () => {
      await rpc('record_auth_event', { p_action: 'logout', p_store_id: ctx?.store?.id ?? null }).catch(() => {})
      await signOutEverywhere()
    },
    clearMessage: () => setMessage(null),
  }), [phase, status, ctx, firebaseUser, message, error, loadContext])

  return <SessionContext.Provider value={value}>{children}</SessionContext.Provider>
}

export function useSession() {
  const v = useContext(SessionContext)
  if (!v) throw new Error('useSession must be used inside SessionProvider')
  return v
}

/** The signed-in context; only for screens behind the "ready" guard. */
export function useReady() {
  const s = useSession()
  if (!s.ctx?.store) throw new Error('No store loaded')
  return { ...s, ctx: s.ctx, store: s.ctx.store }
}
