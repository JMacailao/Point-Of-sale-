import { Stack, useLocalSearchParams } from 'expo-router'
import { useEffect, useState } from 'react'
import { ScrollView, Text, View } from 'react-native'
import { Alert, Card, Loading, colors, s } from '../../components/ui'
import { rpc } from '../../lib/api'
import { PAYMENT, dateTime, money } from '../../lib/format'
import { useReady } from '../../lib/session'
import type { SaleDetail } from '../../lib/types'

export default function SaleScreen() {
  const { id } = useLocalSearchParams<{ id: string }>()
  const { store } = useReady()
  const [sale, setSale] = useState<SaleDetail | null>(null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    rpc<SaleDetail>('get_sale', { p_store_id: store.id, p_sale_id: id }).then(setSale, (err: Error) => setError(err.message))
  }, [id, store.id])

  if (error) return <View style={{ padding: 16 }}><Alert text={error} /></View>
  if (!sale) return <Loading />
  const m = (v: unknown) => money(v, store.currency)
  const line = (label: string, value: string, bold = false) => (
    <View style={s.between}><Text style={bold ? { fontWeight: '700' } : s.muted}>{label}</Text><Text style={bold ? { fontWeight: '700' } : undefined}>{value}</Text></View>
  )

  return (
    <ScrollView contentContainerStyle={{ padding: 16, gap: 12 }}>
      <Stack.Screen options={{ title: sale.transaction_number }} />
      {sale.status === 'refunded' ? <Alert text="This sale was refunded." /> : null}
      <Card style={{ gap: 4 }}>
        <Text style={s.muted}>{dateTime(sale.created_at, store.timezone)}</Text>
        <Text style={s.muted}>{PAYMENT[sale.payment_method] ?? sale.payment_method}{sale.cashier_name ? ` · ${sale.cashier_name}` : ''}</Text>
      </Card>
      <Card style={{ gap: 10 }}>
        {sale.items.map((it) => (
          <View key={it.id} style={s.between}>
            <View style={{ flex: 1 }}>
              <Text style={{ fontWeight: '600' }}>{it.product_name}</Text>
              <Text style={[s.muted, { fontSize: 12 }]}>{it.quantity} × {m(it.unit_price)}</Text>
            </View>
            <Text>{m(it.subtotal)}</Text>
          </View>
        ))}
        <View style={{ height: 1, backgroundColor: colors.border }} />
        {line('Subtotal', m(sale.subtotal))}
        {Number(sale.discount) > 0 ? line('Discount', `−${m(sale.discount)}`) : null}
        {Number(sale.tax_amount) > 0 ? line('Tax', m(sale.tax_amount)) : null}
        {line('Total', m(sale.total_amount), true)}
        {sale.amount_received != null ? line('Received', m(sale.amount_received)) : null}
        {sale.change_amount != null && Number(sale.change_amount) > 0 ? line('Change', m(sale.change_amount)) : null}
      </Card>
    </ScrollView>
  )
}
