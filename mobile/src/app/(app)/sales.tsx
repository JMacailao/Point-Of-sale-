import { router } from 'expo-router'
import { useCallback, useEffect, useState } from 'react'
import { FlatList, Pressable, RefreshControl, Text, View } from 'react-native'
import { Alert, Empty, colors, s } from '../../components/ui'
import { rpc } from '../../lib/api'
import { PAYMENT, dateTime, money } from '../../lib/format'
import { useReady } from '../../lib/session'
import type { SaleRow } from '../../lib/types'

export default function SalesScreen() {
  const { store, can } = useReady()
  const [rows, setRows] = useState<SaleRow[] | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [refreshing, setRefreshing] = useState(false)

  const load = useCallback(() => rpc<{ rows: SaleRow[] }>('list_sales', { p_store_id: store.id, p_limit: 50, p_offset: 0 })
    .then((res) => { setRows(res.rows); setError(null) }, (err: Error) => setError(err.message)), [store.id])

  useEffect(() => { void load() }, [load])

  return (
    <FlatList
      data={rows ?? []}
      keyExtractor={(r) => r.id}
      contentContainerStyle={{ padding: 12, gap: 8 }}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={async () => { setRefreshing(true); await load(); setRefreshing(false) }} />}
      ListHeaderComponent={<View style={{ gap: 8 }}>
        <Alert text={error} />
        <Text style={[s.muted, { fontSize: 13 }]}>{can('sales.view_all') ? 'Latest 50 sales' : 'Your latest 50 sales'}</Text>
      </View>}
      ListEmptyComponent={rows ? <Empty title="No sales yet" icon="receipt-outline" /> : undefined}
      renderItem={({ item: r }) => (
        <Pressable accessibilityRole="button" onPress={() => router.push(`/sale/${r.id}`)} style={[s.card, s.between, { padding: 12 }]}>
          <View style={{ flex: 1, gap: 2 }}>
            <Text style={{ fontWeight: '600' }}>{r.transaction_number}</Text>
            <Text style={[s.muted, { fontSize: 12 }]}>{dateTime(r.created_at, store.timezone)} · {PAYMENT[r.payment_method] ?? r.payment_method}</Text>
            <Text style={[s.muted, { fontSize: 12 }]}>{r.item_count} item{r.item_count === 1 ? '' : 's'}{r.cashier_name ? ` · ${r.cashier_name}` : ''}</Text>
          </View>
          <View style={{ alignItems: 'flex-end' }}>
            <Text style={{ fontWeight: '700', color: r.status === 'refunded' ? colors.red : colors.text }}>{money(r.total_amount, store.currency)}</Text>
            {r.status === 'refunded' ? <Text style={{ color: colors.red, fontSize: 12 }}>Refunded</Text> : null}
          </View>
        </Pressable>
      )}
    />
  )
}
