import { useState } from 'react'
import { Pressable, ScrollView, Text, View } from 'react-native'
import { Alert, Button, Card, Icon, colors, s } from '../../components/ui'
import { useReady } from '../../lib/session'

export default function AccountScreen() {
  const { ctx, store, firebaseUser, logout, reloadContext } = useReady()
  const [error, setError] = useState<string | null>(null)
  const [switching, setSwitching] = useState<string | null>(null)
  const google = firebaseUser?.providerData.some((p) => p.providerId === 'google.com')
  const memberships = ctx.memberships ?? []

  const switchTo = async (storeId: string) => {
    setSwitching(storeId); setError(null)
    try { await reloadContext(storeId) } catch (err) { setError((err as Error).message) } finally { setSwitching(null) }
  }

  return (
    <ScrollView contentContainerStyle={{ padding: 16, gap: 12 }}>
      <Card style={{ gap: 4 }}>
        <Text style={s.h2}>{ctx.user.fullName || ctx.user.email}</Text>
        <Text style={s.muted}>{ctx.user.email}</Text>
        <Text style={s.muted}>{ctx.role?.name} · {store.store_name}</Text>
        <Text style={[s.muted, { fontSize: 12, marginTop: 4 }]}>Signed in with {google ? 'Google' : 'email and password'}</Text>
      </Card>
      {memberships.length > 1 ? (
        <Card style={{ gap: 4, padding: 0 }}>
          <Text style={[s.h2, { padding: 16, paddingBottom: 8 }]}>Stores</Text>
          {memberships.map((mb) => (
            <Pressable key={mb.storeId} accessibilityRole="button" accessibilityState={{ selected: mb.storeId === store.id }}
              onPress={() => mb.storeId !== store.id && switchTo(mb.storeId)}
              style={[s.between, { paddingHorizontal: 16, paddingVertical: 12, borderTopWidth: 1, borderTopColor: colors.border }]}>
              <View><Text style={{ fontWeight: '600' }}>{mb.storeName}</Text><Text style={[s.muted, { fontSize: 12 }]}>{mb.role}</Text></View>
              {mb.storeId === store.id ? <Icon name="checkmark-circle" color={colors.primary} />
                : switching === mb.storeId ? <Text style={s.muted}>Switching…</Text> : <Icon name="chevron-forward" />}
            </Pressable>
          ))}
        </Card>
      ) : null}
      <Alert text={error} />
      <Text style={[s.muted, { fontSize: 13 }]}>Manage products, stock, staff, reports and settings on the POS website.</Text>
      <Button variant="secondary" title="Sign out" onPress={logout} icon={<Icon name="log-out-outline" color={colors.text} />} />
    </ScrollView>
  )
}
