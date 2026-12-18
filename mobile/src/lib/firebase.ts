import AsyncStorage from '@react-native-async-storage/async-storage'
import { GoogleSignin, isErrorWithCode, isSuccessResponse, statusCodes } from '@react-native-google-signin/google-signin'
import { getApp, getApps, initializeApp } from 'firebase/app'
import {
  GoogleAuthProvider, getAuth, getReactNativePersistence, initializeAuth, signInWithCredential, signOut,
  type Auth,
} from 'firebase/auth'
import { GOOGLE_WEB_CLIENT_ID, firebaseConfig } from './config'

const app = getApps().length ? getApp() : initializeApp(firebaseConfig)

// Keep the login across app restarts (initializeAuth throws if called twice, e.g. on fast refresh).
function createAuth(): Auth {
  try {
    return initializeAuth(app, { persistence: getReactNativePersistence(AsyncStorage) })
  } catch {
    return getAuth(app)
  }
}
export const auth = createAuth()

export const googleEnabled = GOOGLE_WEB_CLIENT_ID !== ''
if (googleEnabled) GoogleSignin.configure({ webClientId: GOOGLE_WEB_CLIENT_ID })

export class CancelledError extends Error {
  code = 'cancelled'
}

/**
 * Native Google sign-in: the Google account picker returns an ID token, which signs in
 * to Firebase. Supabase then accepts the Firebase token like any other login.
 */
export async function signInWithGoogle() {
  await GoogleSignin.hasPlayServices({ showPlayServicesUpdateDialog: true })
  const res = await GoogleSignin.signIn()
  if (!isSuccessResponse(res)) throw new CancelledError('Google sign-in was cancelled.')
  const idToken = res.data.idToken
  if (!idToken) throw new Error('Google did not return an ID token. Check EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID.')
  return signInWithCredential(auth, GoogleAuthProvider.credential(idToken))
}

export async function signOutEverywhere() {
  if (googleEnabled) await GoogleSignin.signOut().catch(() => {})
  await signOut(auth)
}

export function authMessage(err: unknown): string {
  if (isErrorWithCode(err)) {
    if (err.code === statusCodes.SIGN_IN_CANCELLED) return 'Google sign-in was cancelled.'
    if (err.code === statusCodes.IN_PROGRESS) return 'Google sign-in is already in progress.'
    if (err.code === statusCodes.PLAY_SERVICES_NOT_AVAILABLE) return 'Google Play services is missing or out of date.'
  }
  const e = err as { code?: string; message?: string }
  switch (e?.code) {
    case 'cancelled': return 'Google sign-in was cancelled.'
    case 'auth/invalid-credential': case 'auth/wrong-password': case 'auth/user-not-found':
    case 'auth/invalid-login-credentials': return 'Incorrect email or password.'
    case 'auth/user-disabled': return 'This account has been disabled.'
    case 'auth/too-many-requests': return 'Too many attempts. Please wait a moment and try again.'
    case 'auth/network-request-failed': return 'Network error. Check your connection and try again.'
    case 'auth/invalid-email': return 'Enter a valid email address.'
    case 'auth/email-already-in-use': return 'An account with this email already exists. Sign in instead.'
    case 'auth/weak-password': return 'The password is too weak.'
    case 'auth/operation-not-allowed': return 'This sign-in method is disabled in Firebase. Enable it under Authentication > Sign-in method.'
    case 'auth/account-exists-with-different-credential': return 'This email already has an account. Sign in with your email and password instead.'
    default: return e?.message || 'Something went wrong. Please try again.'
  }
}
