import { Link } from 'expo-router'
import { signInWithEmailAndPassword } from 'firebase/auth'
import { useState } from 'react'
import { Text, View } from 'react-native'
import { AuthScreen, GoogleButton } from '../../components/AuthScreen'
import { Alert, Button, Field, colors, s } from '../../components/ui'
import { rpc } from '../../lib/api'
import { auth, authMessage, signInWithGoogle } from '../../lib/firebase'
import { EMAIL_RE } from '../../lib/format'
import { useSession } from '../../lib/session'

export default function Login() {
  const { status, message, clearMessage } = useSession()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [errors, setErrors] = useState<Record<string, string>>({})
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState<'email' | 'google' | null>(null)

  const run = async (kind: 'email' | 'google', fn: () => Promise<unknown>) => {
    setError(null)
    clearMessage()
    setBusy(kind)
    try {
      await fn()
      // The session listener verifies the account with Supabase and opens the app
      // (or store registration for a new Google account).
      rpc('record_auth_event', { p_action: 'login' }).catch(() => {})
    } catch (err) {
      setError(authMessage(err))
      setBusy(null)
    }
  }

  const submit = () => {
    const e: Record<string, string> = {}
    if (!EMAIL_RE.test(email.trim())) e.email = 'Enter a valid email address.'
    if (!password) e.password = 'Enter your password.'
    setErrors(e)
    if (Object.keys(e).length) return
    void run('email', () => signInWithEmailAndPassword(auth, email.trim(), password))
  }

  return (
    <AuthScreen title={status?.store?.store_name || 'POS System'} subtitle="Welcome back! Sign in to continue.">
      <GoogleButton label="Sign in with Google" busy={busy === 'google'} onPress={() => run('google', signInWithGoogle)} />
      <Field label="Email address" value={email} onChangeText={setEmail} autoCapitalize="none" autoComplete="email"
        keyboardType="email-address" textContentType="username" error={errors.email} />
      <Field label="Password" value={password} onChangeText={setPassword} secureTextEntry autoComplete="current-password"
        textContentType="password" error={errors.password} onSubmitEditing={submit} />
      <Alert text={error || message} />
      <Button title="Login" onPress={submit} busy={busy === 'email'} disabled={busy !== null} />
      <View style={[s.between, { flexWrap: 'wrap', gap: 8 }]}>
        <Link href="/forgot" style={{ color: colors.primary }}>Forgot password?</Link>
        {status?.setupCompleted ? <Link href="/register" style={{ color: colors.primary }}>Create a store account</Link> : null}
      </View>
      {!status?.setupCompleted ? <Text style={[s.muted, { fontSize: 13 }]}>New stores can sign up once the first store is set up.</Text> : null}
    </AuthScreen>
  )
}
