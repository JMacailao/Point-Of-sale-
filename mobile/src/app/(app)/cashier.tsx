import { useCallback, useEffect, useMemo, useState } from 'react'
import { FlatList, Image, Modal, Pressable, ScrollView, Text, TextInput, View } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import { Alert, Button, Empty, Field, Icon, colors, s, type IconName } from '../../components/ui'
import { rpc } from '../../lib/api'
import { cartTotals, type CartLine, type DiscountType } from '../../lib/cart'
import { money, newRequestId, toCents } from '../../lib/format'
import { useReady } from '../../lib/session'
import type { Product } from '../../lib/types'

const METHODS: [string, IconName, string][] = [
  ['cash', 'cash-outline', 'Cash'], ['gcash', 'phone-portrait-outline', 'GCash'],
  ['maya', 'phone-portrait-outline', 'Maya'], ['other', 'card-outline', 'Card / Other'],
]
type Done = { transaction: string; change: number; duplicate: boolean }

function Chip({ label, active, onPress, icon }: { label: string; active: boolean; onPress: () => void; icon?: IconName }) {
  return (
    <Pressable accessibilityRole="button" accessibilityState={{ selected: active }} onPress={onPress}
      style={[s.row, { gap: 6, paddingHorizontal: 12, minHeight: 40, borderRadius: 20, borderWidth: 1,
        borderColor: active ? colors.primary : colors.border, backgroundColor: active ? colors.primarySoft : '#fff' }]}>
      {icon ? <Icon name={icon} size={16} color={active ? colors.primaryDark : colors.muted} /> : null}
      <Text style={{ color: active ? colors.primaryDark : colors.text, fontWeight: active ? '600' : '400' }}>{label}</Text>
    </Pressable>
  )
}

export default function CashierScreen() {
  const { store, can } = useReady()
  const m = (v: unknown) => money(v, store.currency)
  const canDiscount = can('sales.discount') || store.allow_cashier_discount
  const discountLimit = can('sales.discount') ? 100 : Number(store.max_discount_percent)

  const [search, setSearch] = useState('')
  const [products, setProducts] = useState<Product[] | null>(null)
  const [loadError, setLoadError] = useState<string | null>(null)
  const [cart, setCart] = useState<CartLine[]>([])
  const [open, setOpen] = useState(false)
  const [discountType, setDiscountType] = useState<DiscountType>('none')
  const [discountValue, setDiscountValue] = useState('')
  const [method, setMethod] = useState('cash')
  const [received, setReceived] = useState('')
  const [reference, setReference] = useState('')
  const [requestId, setRequestId] = useState(newRequestId)
  const [paying, setPaying] = useState(false)
  const [payError, setPayError] = useState<string | null>(null)
  const [done, setDone] = useState<Done | null>(null)

  const load = useCallback(async (q: string) => {
    try {
      const res = await rpc<{ rows: Product[] }>('list_products', { p_store_id: store.id, p_search: q.trim() || null, p_status: 'active', p_limit: 200 })
      setProducts(res.rows); setLoadError(null)
    } catch (err) { setLoadError((err as Error).message) }
  }, [store.id])

  useEffect(() => {
    const t = setTimeout(() => { void load(search) }, 250)
    return () => clearTimeout(t)
  }, [search, load])

  const t = useMemo(() => cartTotals(store, cart, discountType, discountValue), [store, cart, discountType, discountValue])
  const qtyInCart = (id: string) => cart.find((l) => l.product.id === id)?.quantity ?? 0

  const add = (p: Product) => setCart((c) => {
    const line = c.find((l) => l.product.id === p.id)
    if (line) return line.quantity >= p.stock_quantity ? c : c.map((l) => (l === line ? { ...l, quantity: l.quantity + 1 } : l))
    return p.stock_quantity > 0 ? [...c, { product: p, quantity: 1 }] : c
  })
  const change = (id: string, delta: number) => setCart((c) => c
    .map((l) => (l.product.id === id ? { ...l, quantity: Math.min(l.product.stock_quantity, l.quantity + delta) } : l))
    .filter((l) => l.quantity > 0))

  const cashLike = method === 'cash'
  const receivedCents = toCents(received)
  const problem = !cart.length ? 'Add products to the cart.'
    : discountType !== 'none' && t.discountPct > discountLimit + 1e-9 ? `Discount exceeds the ${discountLimit}% limit.`
    : discountType === 'amount' && toCents(discountValue) > t.subtotalCents ? 'Discount exceeds the subtotal.'
    : cashLike && received !== '' && receivedCents < t.totalCents ? 'Amount received is less than the total.'
    : null

  const reset = () => {
    setCart([]); setDiscountType('none'); setDiscountValue(''); setMethod('cash'); setReceived(''); setReference('')
    setRequestId(newRequestId()); setPayError(null)
  }

  const pay = async () => {
    if (problem) return setPayError(problem)
    setPaying(true); setPayError(null)
    try {
      const res = await rpc<{ sale_id: string; transaction_number: string; duplicate?: boolean }>('process_sale', {
        p_store_id: store.id, p_client_request_id: requestId,
        p_items: cart.map((l) => ({ product_id: l.product.id, quantity: l.quantity })),
        p_discount_type: discountType, p_discount_value: discountType === 'none' ? 0 : Number(discountValue) || 0,
        p_payment_method: method, p_amount_received: cashLike && received !== '' ? Number(received) : null,
        p_reference_number: reference.trim() || null,
      })
      setDone({ transaction: res.transaction_number, duplicate: Boolean(res.duplicate),
        change: cashLike && received !== '' ? Math.max(0, receivedCents - t.totalCents) / 100 : 0 })
      reset()
      void load(search)
    } catch (err) {
      // The request id is kept, so retrying after a network error cannot charge twice.
      setPayError((err as Error).message)
    } finally { setPaying(false) }
  }

  return (
    <View style={{ flex: 1 }}>
      <View style={{ padding: 12, paddingBottom: 4 }}>
        <View style={[s.row, s.input, { gap: 8 }]}>
          <Icon name="search-outline" />
          <TextInput value={search} onChangeText={setSearch} placeholder="Search product, SKU or barcode" placeholderTextColor="#94A3B8"
            accessibilityLabel="Search products" style={{ flex: 1, fontSize: 16, minHeight: 46 }} autoCorrect={false} />
        </View>
      </View>
      {loadError ? <View style={{ paddingHorizontal: 12 }}><Alert text={loadError} /></View> : null}
      <FlatList
        data={products && products.length % 2 ? [...products, null] : products ?? []}
        keyExtractor={(p, i) => p?.id ?? `spacer-${i}`}
        numColumns={2}
        columnWrapperStyle={{ gap: 10 }}
        contentContainerStyle={{ padding: 12, gap: 10, paddingBottom: 96 }}
        ListEmptyComponent={products ? <Empty title="No products found" text={search ? 'Try another search.' : 'Add products on the website.'} icon="cube-outline" /> : undefined}
        renderItem={({ item: p }) => {
          if (!p) return <View style={{ flex: 1 }} />
          const inCart = qtyInCart(p.id)
          const out = p.stock_quantity - inCart <= 0
          return (
            <Pressable accessibilityRole="button" accessibilityLabel={`Add ${p.name}`} accessibilityState={{ disabled: out }}
              disabled={out} onPress={() => add(p)}
              style={({ pressed }) => [s.card, { flex: 1, padding: 10, gap: 4, opacity: out ? 0.5 : pressed ? 0.8 : 1 }]}>
              {inCart ? <View style={{ position: 'absolute', right: 8, top: 8, zIndex: 1, backgroundColor: colors.primary, borderRadius: 12, minWidth: 24, height: 24, alignItems: 'center', justifyContent: 'center' }}>
                <Text style={{ color: '#fff', fontWeight: '700', fontSize: 12 }}>{inCart}</Text></View> : null}
              {p.image_url ? <Image source={{ uri: p.image_url }} style={{ width: '100%', aspectRatio: 1.4, borderRadius: 8 }} />
                : <View style={{ width: '100%', aspectRatio: 1.4, borderRadius: 8, backgroundColor: colors.primarySoft, alignItems: 'center', justifyContent: 'center' }}><Icon name="cube-outline" size={28} color={colors.primary} /></View>}
              <Text style={{ fontWeight: '600' }} numberOfLines={2}>{p.name}</Text>
              <Text style={{ fontWeight: '700', color: colors.primaryDark }}>{m(p.selling_price)}</Text>
              <Text style={{ fontSize: 12, color: p.is_low_stock ? colors.amber : colors.muted }}>{p.stock_quantity} in stock</Text>
            </Pressable>
          )
        }}
      />
      {cart.length ? (
        <View style={{ position: 'absolute', left: 12, right: 12, bottom: 12 }}>
          <Button title={`Cart (${t.items}) · ${m(t.total)}`} onPress={() => setOpen(true)} icon={<Icon name="cart-outline" color="#fff" />} />
        </View>
      ) : null}

      <Modal visible={open} animationType="slide" presentationStyle="pageSheet" onRequestClose={() => { setDone(null); setOpen(false) }}>
        <SafeAreaView style={{ flex: 1, backgroundColor: colors.bg }}>
          {done ? (
            <View style={[s.center, { padding: 24, gap: 8 }]}>
              <Icon name="checkmark-circle" size={64} color={colors.primary} />
              <Text style={s.h2}>{done.duplicate ? 'Already recorded' : 'Payment completed'}</Text>
              <Text style={s.muted}>{done.transaction}</Text>
              {done.change > 0 ? <Text style={{ fontSize: 22, fontWeight: '700', marginTop: 4 }}>Change: {m(done.change)}</Text> : null}
              <Button title="New sale" onPress={() => { setDone(null); setOpen(false) }} style={{ alignSelf: 'stretch', marginTop: 12 }} />
            </View>
          ) : (<>
          <View style={[s.between, { padding: 16, paddingBottom: 8 }]}>
            <Text style={s.h2}>Cart ({t.items})</Text>
            <Pressable accessibilityRole="button" accessibilityLabel="Close cart" onPress={() => setOpen(false)} hitSlop={12}>
              <Icon name="close" size={26} color={colors.text} />
            </Pressable>
          </View>
          <ScrollView contentContainerStyle={{ padding: 16, paddingTop: 0, gap: 12 }} keyboardShouldPersistTaps="handled">
            {cart.map(({ product: p, quantity }) => (
              <View key={p.id} style={[s.card, { gap: 8, padding: 12 }]}>
                <View style={s.between}>
                  <View style={{ flex: 1 }}>
                    <Text style={{ fontWeight: '600' }}>{p.name}</Text>
                    <Text style={[s.muted, { fontSize: 12 }]}>{m(p.selling_price)} each</Text>
                  </View>
                  <Text style={{ fontWeight: '700' }}>{m(toCents(p.selling_price) * quantity / 100)}</Text>
                </View>
                <View style={[s.row, { gap: 12 }]}>
                  <Pressable accessibilityRole="button" accessibilityLabel={`Remove one ${p.name}`} onPress={() => change(p.id, -1)} hitSlop={8}>
                    <Icon name="remove-circle-outline" size={30} color={colors.primary} />
                  </Pressable>
                  <Text style={{ fontSize: 16, fontWeight: '600', minWidth: 24, textAlign: 'center' }}>{quantity}</Text>
                  <Pressable accessibilityRole="button" accessibilityLabel={`Add one ${p.name}`} onPress={() => change(p.id, 1)} hitSlop={8}
                    disabled={quantity >= p.stock_quantity}>
                    <Icon name="add-circle-outline" size={30} color={quantity >= p.stock_quantity ? '#CBD5E1' : colors.primary} />
                  </Pressable>
                  <Pressable accessibilityRole="button" accessibilityLabel={`Remove ${p.name}`} onPress={() => change(p.id, -quantity)} style={{ marginLeft: 'auto' }} hitSlop={8}>
                    <Icon name="trash-outline" size={22} color={colors.red} />
                  </Pressable>
                </View>
              </View>
            ))}
            {!cart.length ? <Empty title="Cart is empty" icon="cart-outline" /> : null}

            {canDiscount && cart.length ? (
              <View style={{ gap: 8 }}>
                <Text style={s.label}>Discount</Text>
                <View style={[s.row, { gap: 8, flexWrap: 'wrap' }]}>
                  <Chip label="None" active={discountType === 'none'} onPress={() => setDiscountType('none')} />
                  <Chip label="Percent %" active={discountType === 'percent'} onPress={() => setDiscountType('percent')} />
                  <Chip label="Amount" active={discountType === 'amount'} onPress={() => setDiscountType('amount')} />
                </View>
                {discountType !== 'none' ? (
                  <Field label={discountType === 'percent' ? `Discount % (max ${discountLimit}%)` : 'Discount amount'}
                    value={discountValue} onChangeText={setDiscountValue} keyboardType="decimal-pad" />
                ) : null}
              </View>
            ) : null}

            {cart.length ? (
              <View style={{ gap: 8 }}>
                <Text style={s.label}>Payment method</Text>
                <View style={[s.row, { gap: 8, flexWrap: 'wrap' }]}>
                  {METHODS.map(([key, icon, label]) => <Chip key={key} label={label} icon={icon} active={method === key} onPress={() => setMethod(key)} />)}
                </View>
                {cashLike
                  ? <Field label="Amount received (optional)" value={received} onChangeText={setReceived} keyboardType="decimal-pad" placeholder={t.total.toFixed(2)} />
                  : <Field label="Reference number (optional)" value={reference} onChangeText={setReference} autoCapitalize="characters" maxLength={100} />}
              </View>
            ) : null}

            <View style={[s.card, { gap: 6 }]}>
              <View style={s.between}><Text style={s.muted}>Subtotal</Text><Text>{m(t.subtotal)}</Text></View>
              {t.discount > 0 ? <View style={s.between}><Text style={s.muted}>Discount</Text><Text>−{m(t.discount)}</Text></View> : null}
              {t.tax > 0 ? <View style={s.between}><Text style={s.muted}>Tax{store.tax_inclusive ? ' (included)' : ''}</Text><Text>{m(t.tax)}</Text></View> : null}
              <View style={s.between}><Text style={{ fontWeight: '700', fontSize: 18 }}>Total</Text><Text style={{ fontWeight: '700', fontSize: 18 }}>{m(t.total)}</Text></View>
              {cashLike && received !== '' && receivedCents >= t.totalCents
                ? <View style={s.between}><Text style={s.muted}>Change</Text><Text style={{ fontWeight: '600', color: colors.primaryDark }}>{m((receivedCents - t.totalCents) / 100)}</Text></View> : null}
            </View>
            <Alert text={payError} />
            <Button title={`Complete payment · ${m(t.total)}`} onPress={pay} busy={paying} disabled={!cart.length} />
          </ScrollView>
          </>)}
        </SafeAreaView>
      </Modal>

    </View>
  )
}
