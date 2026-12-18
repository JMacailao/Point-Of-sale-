import { Field } from './ui'

export type StoreForm = { full_name: string; store_name: string; contact_number: string; store_address: string }
export const emptyStore: StoreForm = { full_name: '', store_name: '', contact_number: '', store_address: '' }

export function storeErrors(f: StoreForm) {
  const e: Record<string, string> = {}
  if (!f.full_name.trim()) e.full_name = 'Your name is required.'
  if (!f.store_name.trim()) e.store_name = 'Store name is required.'
  return e
}

/** Payload for the register_store database function (same as the website's sign-up). */
export const storePayload = (f: StoreForm) => ({
  p_full_name: f.full_name.trim(),
  p_store: {
    store_name: f.store_name.trim(), contact_number: f.contact_number.trim(), store_address: f.store_address.trim(),
    business_type: '', timezone: 'Asia/Manila',
  },
})

type Props = { value: StoreForm; onChange: (v: StoreForm) => void; errors: Record<string, string> }
export function StoreFields({ value, onChange, errors }: Props) {
  const set = (k: keyof StoreForm) => (t: string) => onChange({ ...value, [k]: t })
  return (
    <>
      <Field label="Your name" value={value.full_name} onChangeText={set('full_name')} autoComplete="name" maxLength={120} error={errors.full_name} />
      <Field label="Store name" value={value.store_name} onChangeText={set('store_name')} maxLength={120} error={errors.store_name} />
      <Field label="Contact number (optional)" value={value.contact_number} onChangeText={set('contact_number')} keyboardType="phone-pad" maxLength={40} />
      <Field label="Store address (optional)" value={value.store_address} onChangeText={set('store_address')} maxLength={300} />
    </>
  )
}
