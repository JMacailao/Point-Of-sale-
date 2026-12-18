import type { ReactNode } from 'react'
import { KeyboardAvoidingView, Platform, ScrollView, Text, View } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import { Button, Divider, Icon, colors, s } from './ui'
import { googleEnabled } from '../lib/firebase'

export function AuthScreen({ title, subtitle, children }: { title: string; subtitle?: string; children: ReactNode }) {
  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: colors.bg }}>
      <KeyboardAvoidingView style={{ flex: 1 }} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
        <ScrollView contentContainerStyle={{ padding: 20, gap: 16, flexGrow: 1, justifyContent: 'center' }} keyboardShouldPersistTaps="handled">
          <View style={{ alignItems: 'center', gap: 8 }}>
            <View style={{ width: 72, height: 72, borderRadius: 18, backgroundColor: colors.primary, alignItems: 'center', justifyContent: 'center' }}>
              <Icon name="bag-handle-outline" size={38} color="#fff" />
            </View>
            <Text style={s.h1}>{title}</Text>
            {subtitle ? <Text style={[s.muted, { textAlign: 'center' }]}>{subtitle}</Text> : null}
          </View>
          <View style={[s.card, { gap: 14, backgroundColor: '#fff', borderRadius: 16, borderWidth: 1, borderColor: colors.border, padding: 20 }]}>
            {children}
          </View>
          <View style={[s.row, { justifyContent: 'center', gap: 6 }]}>
            <Icon name="flame-outline" size={14} />
            <Text style={[s.muted, { fontSize: 12 }]}>Powered by Firebase &amp; Supabase</Text>
          </View>
        </ScrollView>
      </KeyboardAvoidingView>
    </SafeAreaView>
  )
}

/** "Continue with Google" plus an "or" divider; renders nothing when Google sign-in is not configured. */
export function GoogleButton({ label, busy, onPress }: { label: string; busy?: boolean; onPress: () => void }) {
  if (!googleEnabled) return null
  return (
    <>
      <Button variant="secondary" title={label} busy={busy} onPress={onPress} icon={<Icon name="logo-google" color="#4285F4" />} />
      <Divider text="or use your email" />
    </>
  )
}
