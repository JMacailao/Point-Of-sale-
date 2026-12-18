import { Link } from 'expo-router'
import { sendPasswordResetEmail } from 'firebase/auth'
import { useState } from 'react'
import { Text } from 'react-native'
import { AuthScreen } from '../../components/AuthScreen'
import { Alert, Button, Field, colors, s } from '../../components/ui'
import { auth, authMessage } from '../../lib/firebase'
import { EMAIL_RE } from '../../lib/format'

export default function Forgot() {
  const [email, setEmail] = useState('')
  const [fieldError, setFieldError] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const [sent, setSent] = useState(false)

  const submit = async () => {
    const e = email.trim()
    if (!EMAIL_RE.test(e)) return setFieldError('Enter a valid email address.')
    setFieldError(null); setError(null); setBusy(true)
    try { await sendPasswordResetEmail(auth, e); setSent(true) } catch (err) {
      const code = (err as { code?: string }).code
      if (code === 'auth/user-not-found') setSent(true) // don't reveal whether an account exists
      else setError(authMessage(err))
    } finally { setBusy(false) }
  }

  return (
    <AuthScreen title="Reset your password">
      {sent ? (
        <Text style={s.muted}>If an account exists for <Text style={{ fontWeight: '600', color: colors.text }}>{email.trim()}</Text>, a reset link has been sent. Check your inbox and spam folder.</Text>
      ) : (
        <>
          <Text style={s.muted}>Enter your email and we&apos;ll send you a link to reset your password.</Text>
          <Field label="Email address" value={email} onChangeText={setEmail} autoCapitalize="none" keyboardType="email-address" error={fieldError} />
          <Alert text={error} />
          <Button title="Send reset link" onPress={submit} busy={busy} />
        </>
      )}
      <Link href="/" style={{ color: colors.primary, textAlign: 'center' }}>Back to sign in</Link>
    </AuthScreen>
  )
}
