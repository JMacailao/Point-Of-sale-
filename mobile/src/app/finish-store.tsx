import { useState } from 'react'
import { Pressable, Text } from 'react-native'
import { AuthScreen } from '../components/AuthScreen'
import { StoreFields, emptyStore, storeErrors, storePayload } from '../components/StoreFields'
import { Alert, Button, colors, s } from '../components/ui'
import { rpc } from '../lib/api'
import { useSession } from '../lib/session'

// Signed in to Firebase (e.g. a new Google account) but no store yet.
export default function FinishStore() {
  const { firebaseUser, reloadContext, logout } = useSession()
  const [form, setForm] = useState({ ...emptyStore, full_name: firebaseUser?.displayName ?? '' })
  const [errors, setErrors] = useState<Record<string, string>>({})
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  const submit = async () => {
    const e = storeErrors(form)
    setErrors(e)
    if (Object.keys(e).length) return
    setError(null); setBusy(true)
    try {
      const storeId = await rpc<string>('register_store', storePayload(form))
      await reloadContext(storeId)
      rpc('record_auth_event', { p_action: 'login', p_store_id: storeId }).catch(() => {})
    } catch (err) {
      setError((err as Error).message)
      setBusy(false)
    }
  }

  return (
    <AuthScreen title="Finish creating your store" subtitle="Your login is ready. Tell us about your store to continue.">
      <Text style={s.muted}>Signed in as <Text style={{ fontWeight: '600', color: colors.text }}>{firebaseUser?.email}</Text></Text>
      <StoreFields value={form} onChange={setForm} errors={errors} />
      <Alert text={error} />
      <Button title="Create My Store" onPress={submit} busy={busy} />
      <Pressable accessibilityRole="button" onPress={logout}>
        <Text style={{ color: colors.primary, textAlign: 'center' }}>Use another account</Text>
      </Pressable>
    </AuthScreen>
  )
}
