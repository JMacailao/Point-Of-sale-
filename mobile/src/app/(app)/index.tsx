import { Redirect, router } from 'expo-router'
import { useCallback, useEffect, useState } from 'react'
import { Pressable, RefreshControl, ScrollView, Text, View } from 'react-native'
import { Alert, Card, Empty, Icon, Loading, colors, s, type IconName } from '../../components/ui'
import { rpc } from '../../lib/api'
import { PAYMENT, money, todayIn } from '../../lib/format'
import { useReady } from '../../lib/session'
import type { Dashboard } from '../../lib/types'

function Stat({ icon, label, value, sub, warn }: { icon: IconName; label: string; value: string; sub?: string; warn?: boolean }) {
  return (
    <Card style={{ flexBasis: '47%', flexGrow: 1, gap: 4 }}>
      <Icon name={icon} color={warn ? colors.red : colors.primary} />
      <Text style={[s.muted, { fontSize: 13 }]}>{label}</Text>
      <Text style={{ fontSize: 20, fontWeight: '700', color: warn ? colors.red : colors.text }}>{value}</Text>
      {sub ? <Text style={[s.muted, { fontSize: 12 }]}>{sub}</Text> : null}
    </Card>
  )
}

export default function DashboardScreen() {
  const { store, can } = useReady()
  const [data, setData] = useState<Dashboard | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [refreshing, setRefreshing] = useState(false)
  const allowed = can('dashboard.view')

  const load = useCallback(() => {
    const day = todayIn(store.timezone)
    return rpc<Dashboard>('dashboard_summary', { p_store_id: store.id, p_from: day, p_to: day })
      .then((d) => { setData(d); setError(null) }, (err: Error) => setError(err.message))
  }, [store.id, store.timezone])

  useEffect(() => { if (allowed) void load() }, [allowed, load])

  // Roles without the dashboard (e.g. Cashier) start at the cashier screen.
  if (!allowed) return <Redirect href={can('pos.use') ? '/cashier' : '/account'} />
  if (!data && !error) return <Loading />
  const m = (v: unknown) => money(v, store.currency)

  return (
    <ScrollView contentContainerStyle={{ padding: 16, gap: 12 }}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={async () => { setRefreshing(true); await load(); setRefreshing(false) }} />}>
      <Alert text={error} />
      {data ? (
        <>
          {!can('sales.view_all') ? <Alert tone="info" text="Showing your own sales." /> : null}
          <Text style={s.h2}>Today</Text>
          <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 12 }}>
            <Stat icon="cash-outline" label="Sales" value={m(data.total_sales)} sub={data.refunded_count ? `${data.refunded_count} refunded` : undefined} />
            <Stat icon="receipt-outline" label="Transactions" value={String(data.transactions)} sub={`${data.items_sold} items sold`} />
            <Stat icon="wallet-outline" label="Cash" value={m(data.cash_sales)} />
            <Stat icon="card-outline" label="Card / GCash / Maya" value={m(data.non_cash_sales)} />
            <Stat icon="cube-outline" label="Active products" value={String(data.total_products)} />
            <Stat icon="warning-outline" label="Low stock" value={String(data.low_stock_count)} warn={data.low_stock_count > 0}
              sub={data.low_stock_count ? 'at or below minimum' : 'all stocked'} />
          </View>
          <Card style={{ gap: 4, padding: 0 }}>
            <Text style={[s.h2, { padding: 16, paddingBottom: 8 }]}>Recent sales</Text>
            {data.recent_sales.length ? data.recent_sales.map((r) => (
              <Pressable key={r.id} accessibilityRole="button" onPress={() => router.push(`/sale/${r.id}`)}
                style={[s.between, { paddingHorizontal: 16, paddingVertical: 10, borderTopWidth: 1, borderTopColor: colors.border }]}>
                <View style={{ flex: 1 }}>
                  <Text style={{ fontWeight: '600' }}>{r.transaction_number}{r.status === 'refunded' ? '  · Refunded' : ''}</Text>
                  <Text style={[s.muted, { fontSize: 12 }]}>{PAYMENT[r.payment_method] ?? r.payment_method}</Text>
                </View>
                <Text style={{ fontWeight: '600', color: r.status === 'refunded' ? colors.red : colors.text }}>{m(r.total_amount)}</Text>
              </Pressable>
            )) : <Empty title="No sales today" icon="receipt-outline" />}
          </Card>
          <Card style={{ gap: 8 }}>
            <Text style={s.h2}>Best sellers</Text>
            {data.best_sellers.length ? data.best_sellers.map((p, i) => (
              <View key={`${p.product_name}-${i}`} style={s.between}>
                <Text style={{ flex: 1 }} numberOfLines={1}>{i + 1}. {p.product_name}</Text>
                <Text style={s.muted}>{p.quantity} sold · {m(p.revenue)}</Text>
              </View>
            )) : <Text style={s.muted}>Best sellers appear once sales are recorded.</Text>}
          </Card>
        </>
      ) : null}
    </ScrollView>
  )
}
