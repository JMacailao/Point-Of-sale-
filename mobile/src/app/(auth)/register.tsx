import { Link } from 'expo-router'
import { createUserWithEmailAndPassword, deleteUser, signOut } from 'firebase/auth'
import { useState } from 'react'
import { Text } from 'react-native'
import { AuthScreen, GoogleButton } from '../../components/AuthScreen'
import { StoreFields, emptyStore, storeErrors, storePayload } from '../../components/StoreFields'
import { Alert, Button, Field, colors, s } from '../../components/ui'
import { rpc } from '../../lib/api'
import { auth, authMessage, signInWithGoogle } from '../../lib/firebase'
import { EMAIL_RE, passwordProblems } from '../../lib/format'
import { useSession } from '../../lib/session'

export default function Register() {
  const { withAuthBusy, reloadContext } = useSession()
  const [form, setForm] = useState(emptyStore)
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [confirm, setConfirm] = useState('')
  const [errors, setErrors] = useState<Record<string, string>>({})
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState<'email' | 'google' | null>(null)

  // Google: the session sees an account with no store and opens "Finish creating your store".
  const google = async () => {
    setError(null); setBusy('google')
    try { await signInWithGoogle() } catch (err) { setError(authMessage(err)); setBusy(null) }
  }

  const submit = async () => {
    const e = storeErrors(form)
    if (!EMAIL_RE.test(email.trim())) e.email = 'Enter a valid email address.'
    const probs = passwordProblems(password)
    if (probs.length) e.password = `Password needs ${probs.join(', ')}.`
    if (!confirm) e.confirm = 'Confirm your password.'
    else if (confirm !== password) e.confirm = 'Passwords do not match.'
    setErrors(e)
    if (Object.keys(e).length) return
    setError(null); setBusy('email')
    try {
      await withAuthBusy(async () => {
        const { user } = await createUserWithEmailAndPassword(auth, email.trim().toLowerCase(), password)
        let storeId: string
        try {
          storeId = await rpc<string>('register_store', storePayload(form))
        } catch (err) {
          await deleteUser(user).catch(() => signOut(auth)) // don't leave a login without a store
          throw err
        }
        await reloadContext(storeId)
        rpc('record_auth_event', { p_action: 'login', p_store_id: storeId }).catch(() => {})
      })
    } catch (err) {
      setError((err as { code?: string }).code?.startsWith('auth/') ? authMessage(err) : (err as Error).message)
      setBusy(null)
    }
  }

  return (
    <AuthScreen title="Create your store account" subtitle="Your products, sales and staff are private to your store.">
      <GoogleButton label="Sign up with Google" busy={busy === 'google'} onPress={google} />
      <Field label="Email address" value={email} onChangeText={setEmail} autoCapitalize="none" keyboardType="email-address" autoComplete="email" error={errors.email} />
      <Field label="Password" value={password} onChangeText={setPassword} secureTextEntry autoComplete="new-password" error={errors.password} />
      <Text style={[s.muted, { fontSize: 13, marginTop: -8 }]}>At least 8 characters with uppercase, lowercase and a number.</Text>
      <Field label="Confirm password" value={confirm} onChangeText={setConfirm} secureTextEntry autoComplete="new-password" error={errors.confirm} />
      <StoreFields value={form} onChange={setForm} errors={errors} />
      <Alert text={error} />
      <Button title="Create Account & Store" onPress={submit} busy={busy === 'email'} disabled={busy !== null} />
      <Link href="/" style={{ color: colors.primary, textAlign: 'center' }}>Already have an account? Sign in</Link>
    </AuthScreen>
  )
}
