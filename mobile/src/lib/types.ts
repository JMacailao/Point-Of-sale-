export type Store = {
  id: string
  store_name: string
  currency: string
  timezone: string
  tax_enabled: boolean
  tax_rate: number | string
  tax_inclusive: boolean
  allow_cashier_discount: boolean
  max_discount_percent: number | string
  low_stock_alerts?: boolean
  logo_url?: string | null
}

export type Context = {
  user: { id: string; email: string; fullName: string | null }
  store: Store | null
  role: { key: string; name: string } | null
  permissions: string[]
  memberships: { storeId: string; storeName: string; role: string }[] | null
  setup: { completed: boolean; isInitialAdmin: boolean; pendingStoreSetup: boolean }
}

export type SetupStatus = { adminClaimed: boolean; setupCompleted: boolean; store: Store | null }

export type Product = {
  id: string
  name: string
  sku: string | null
  barcode: string | null
  selling_price: number | string
  stock_quantity: number
  minimum_stock: number
  category_name: string | null
  image_url: string | null
  is_active: boolean
  is_low_stock: boolean
}

export type SaleRow = {
  id: string
  transaction_number: string
  created_at: string
  cashier_name: string | null
  total_amount: number | string
  payment_method: string
  status: 'completed' | 'refunded'
  item_count: number
}

export type SaleDetail = SaleRow & {
  subtotal: number | string
  discount: number | string
  tax_amount: number | string
  amount_received: number | string | null
  change_amount: number | string | null
  items: { id: string; product_name: string; quantity: number; unit_price: number | string; subtotal: number | string }[]
}

export type Dashboard = {
  total_sales: number | string
  transactions: number
  items_sold: number
  cash_sales: number | string
  non_cash_sales: number | string
  refunded_count: number
  total_products: number
  low_stock_count: number
  recent_sales: SaleRow[]
  best_sellers: { product_name: string; quantity: number; revenue: number | string }[]
}
