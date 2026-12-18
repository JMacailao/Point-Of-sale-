import { fromCents, toCents } from './format'
import type { Product, Store } from './types'

export type CartLine = { product: Product; quantity: number }
export type DiscountType = 'none' | 'percent' | 'amount'

/** Same arithmetic as the website's cashier (web/js/pages/cashier.js); the database recomputes and enforces it. */
export function cartTotals(store: Store, cart: CartLine[], discountType: DiscountType, discountValue: string) {
  const subtotal = cart.reduce((a, l) => a + toCents(l.product.selling_price) * l.quantity, 0)
  const value = Number(discountValue) || 0
  let discount = 0
  if (discountType === 'amount') discount = Math.min(subtotal, toCents(value))
  if (discountType === 'percent') discount = Math.round(subtotal * Math.min(100, value) / 100)
  const taxable = subtotal - discount
  let tax = 0
  let total = taxable
  const rate = Number(store.tax_rate)
  if (store.tax_enabled && rate > 0) {
    if (store.tax_inclusive) tax = Math.round(taxable * rate / (100 + rate))
    else { tax = Math.round(taxable * rate / 100); total = taxable + tax }
  }
  return {
    subtotal: fromCents(subtotal), discount: fromCents(discount), tax: fromCents(tax), total: fromCents(total),
    totalCents: total, discountPct: subtotal ? discount * 100 / subtotal : 0,
    items: cart.reduce((a, l) => a + l.quantity, 0), subtotalCents: subtotal, discountCents: discount,
  }
}
