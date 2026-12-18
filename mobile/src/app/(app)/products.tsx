import { useCallback, useEffect, useState } from 'react'
import { FlatList, Image, RefreshControl, Text, TextInput, View } from 'react-native'
import { Alert, Empty, Icon, colors, s } from '../../components/ui'
import { rpc } from '../../lib/api'
import { money } from '../../lib/format'
import { useReady } from '../../lib/session'
import type { Product } from '../../lib/types'

export default function ProductsScreen() {
  const { store } = useReady()
  const [search, setSearch] = useState('')
  const [rows, setRows] = useState<Product[] | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [refreshing, setRefreshing] = useState(false)

  const load = useCallback(async (q: string) => {
    try {
      const res = await rpc<{ rows: Product[] }>('list_products', { p_store_id: store.id, p_search: q.trim() || null, p_status: 'active', p_limit: 200 })
      setRows(res.rows); setError(null)
    } catch (err) { setError((err as Error).message) }
  }, [store.id])

  useEffect(() => {
    const t = setTimeout(() => { void load(search) }, 250)
    return () => clearTimeout(t)
  }, [search, load])

  return (
    <View style={{ flex: 1 }}>
      <View style={{ padding: 12, paddingBottom: 4 }}>
        <View style={[s.row, s.input, { gap: 8 }]}>
          <Icon name="search-outline" />
          <TextInput value={search} onChangeText={setSearch} placeholder="Search name, SKU or barcode" placeholderTextColor="#94A3B8"
            accessibilityLabel="Search products" style={{ flex: 1, fontSize: 16, minHeight: 46 }} autoCorrect={false} />
        </View>
      </View>
      {error ? <View style={{ padding: 12 }}><Alert text={error} /></View> : null}
      <FlatList
        data={rows ?? []}
        keyExtractor={(p) => p.id}
        contentContainerStyle={{ padding: 12, gap: 8 }}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={async () => { setRefreshing(true); await load(search); setRefreshing(false) }} />}
        ListEmptyComponent={rows ? <Empty title="No products found" text={search ? 'Try another search.' : 'Add products on the website.'} icon="cube-outline" /> : undefined}
        renderItem={({ item: p }) => (
          <View style={[s.card, s.row, { gap: 12, padding: 12 }]}>
            {p.image_url ? <Image source={{ uri: p.image_url }} style={{ width: 48, height: 48, borderRadius: 8 }} accessibilityIgnoresInvertColors />
              : <View style={{ width: 48, height: 48, borderRadius: 8, backgroundColor: colors.primarySoft, alignItems: 'center', justifyContent: 'center' }}><Icon name="cube-outline" color={colors.primary} /></View>}
            <View style={{ flex: 1, gap: 2 }}>
              <Text style={{ fontWeight: '600' }} numberOfLines={1}>{p.name}</Text>
              <Text style={[s.muted, { fontSize: 12 }]} numberOfLines={1}>{[p.category_name, p.sku].filter(Boolean).join(' · ') || 'No category'}</Text>
            </View>
            <View style={{ alignItems: 'flex-end', gap: 2 }}>
              <Text style={{ fontWeight: '600' }}>{money(p.selling_price, store.currency)}</Text>
              <Text style={{ fontSize: 12, color: p.is_low_stock ? colors.amber : colors.muted }}>{p.stock_quantity} in stock</Text>
            </View>
          </View>
        )}
      />
    </View>
  )
}
