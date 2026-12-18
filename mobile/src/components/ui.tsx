import Ionicons from '@expo/vector-icons/Ionicons'
import type { ComponentProps, ReactNode } from 'react'
import {
  ActivityIndicator, Pressable, StyleSheet, Text, TextInput, View, type StyleProp, type TextInputProps, type ViewStyle,
} from 'react-native'

export const colors = {
  primary: '#16A34A', primaryDark: '#15803D', primarySoft: '#DCFCE7',
  bg: '#F6F8F7', card: '#FFFFFF', border: '#E2E8F0', text: '#0F172A', muted: '#64748B',
  red: '#DC2626', redSoft: '#FEE2E2', amber: '#B45309', amberSoft: '#FEF3C7',
}

export type IconName = ComponentProps<typeof Ionicons>['name']
export const Icon = (p: { name: IconName; size?: number; color?: string }) =>
  <Ionicons name={p.name} size={p.size ?? 20} color={p.color ?? colors.muted} />

type ButtonProps = {
  title: string
  onPress: () => void
  variant?: 'primary' | 'secondary' | 'danger'
  busy?: boolean
  disabled?: boolean
  icon?: ReactNode
  style?: StyleProp<ViewStyle>
}
export function Button({ title, onPress, variant = 'primary', busy, disabled, icon, style }: ButtonProps) {
  const off = disabled || busy
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityState={{ disabled: off, busy }}
      onPress={onPress}
      disabled={off}
      style={({ pressed }) => [s.btn, s[variant], off && s.off, pressed && !off && s.pressed, style]}>
      {busy ? <ActivityIndicator color={variant === 'secondary' ? colors.text : '#fff'} /> : icon}
      <Text style={[s.btnText, variant === 'secondary' && { color: colors.text }]}>{title}</Text>
    </Pressable>
  )
}

export function Field({ label, error, ...props }: TextInputProps & { label: string; error?: string | null }) {
  return (
    <View style={{ gap: 6 }}>
      <Text style={s.label}>{label}</Text>
      <TextInput
        placeholderTextColor="#94A3B8"
        accessibilityLabel={label}
        {...props}
        style={[s.input, error ? { borderColor: colors.red } : null, props.style]}
      />
      {error ? <Text style={s.fieldErr}>{error}</Text> : null}
    </View>
  )
}

export const Alert = ({ text, tone = 'error' }: { text?: string | null; tone?: 'error' | 'info' }) =>
  text ? (
    <View accessibilityRole="alert" style={[s.alert, tone === 'info' && { backgroundColor: colors.primarySoft }]}>
      <Text style={{ color: tone === 'info' ? colors.primaryDark : colors.red }}>{text}</Text>
    </View>
  ) : null

export const Card = ({ children, style }: { children: ReactNode; style?: StyleProp<ViewStyle> }) =>
  <View style={[s.card, style]}>{children}</View>

export const Loading = () => <View style={s.center}><ActivityIndicator size="large" color={colors.primary} /></View>

export function Empty({ title, text, icon = 'file-tray-outline' }: { title: string; text?: string; icon?: IconName }) {
  return (
    <View style={[s.center, { padding: 32, gap: 6 }]}>
      <Icon name={icon} size={36} color="#94A3B8" />
      <Text style={{ fontWeight: '600', color: colors.text }}>{title}</Text>
      {text ? <Text style={{ color: colors.muted, textAlign: 'center' }}>{text}</Text> : null}
    </View>
  )
}

export function Divider({ text }: { text: string }) {
  return (
    <View style={s.divider}>
      <View style={s.line} /><Text style={{ color: colors.muted, fontSize: 12 }}>{text}</Text><View style={s.line} />
    </View>
  )
}

export const s = StyleSheet.create({
  btn: { minHeight: 48, borderRadius: 10, paddingHorizontal: 16, flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 8 },
  primary: { backgroundColor: colors.primary },
  secondary: { backgroundColor: '#fff', borderWidth: 1, borderColor: colors.border },
  danger: { backgroundColor: colors.red },
  off: { opacity: 0.55 },
  pressed: { opacity: 0.85 },
  btnText: { color: '#fff', fontSize: 16, fontWeight: '600' },
  label: { fontSize: 14, fontWeight: '500', color: colors.text },
  input: { minHeight: 48, borderWidth: 1, borderColor: colors.border, borderRadius: 10, paddingHorizontal: 14, fontSize: 16, color: colors.text, backgroundColor: '#fff' },
  fieldErr: { color: colors.red, fontSize: 13 },
  alert: { backgroundColor: colors.redSoft, borderRadius: 10, padding: 12 },
  card: { backgroundColor: colors.card, borderRadius: 14, borderWidth: 1, borderColor: colors.border, padding: 16 },
  center: { flex: 1, alignItems: 'center', justifyContent: 'center' },
  divider: { flexDirection: 'row', alignItems: 'center', gap: 10, marginVertical: 4 },
  line: { flex: 1, height: 1, backgroundColor: colors.border },
  h1: { fontSize: 22, fontWeight: '700', color: colors.primaryDark },
  h2: { fontSize: 17, fontWeight: '600', color: colors.text },
  muted: { color: colors.muted },
  row: { flexDirection: 'row', alignItems: 'center' },
  between: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' },
})
