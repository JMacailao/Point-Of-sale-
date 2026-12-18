import { Stack } from 'expo-router'
import { StatusBar } from 'expo-status-bar'
import { Text, View } from 'react-native'
import { SafeAreaProvider } from 'react-native-safe-area-context'
import { Button, Loading, colors, s } from '../components/ui'
import { SessionProvider, useSession } from '../lib/session'

function RootNavigator() {
  const { phase, error, retry } = useSession()
  if (phase === 'loading') return <Loading />
  if (phase === 'offline') {
    return (
      <View style={[s.center, { padding: 24, gap: 12, backgroundColor: colors.bg }]}>
        <Text style={s.h2}>Cannot reach the database</Text>
        <Text style={[s.muted, { textAlign: 'center' }]}>{error}</Text>
        <Button title="Try again" onPress={retry} />
      </View>
    )
  }
  return (
    <Stack screenOptions={{ headerShown: false, contentStyle: { backgroundColor: colors.bg } }}>
      <Stack.Protected guard={phase === 'signedOut'}>
        <Stack.Screen name="(auth)" />
      </Stack.Protected>
      <Stack.Protected guard={phase === 'needsStore'}>
        <Stack.Screen name="finish-store" />
      </Stack.Protected>
      <Stack.Protected guard={phase === 'webSetup'}>
        <Stack.Screen name="web-setup" />
      </Stack.Protected>
      <Stack.Protected guard={phase === 'ready'}>
        <Stack.Screen name="(app)" />
        <Stack.Screen name="sale/[id]" options={{ headerShown: true, title: 'Sale', presentation: 'modal' }} />
      </Stack.Protected>
    </Stack>
  )
}

export default function RootLayout() {
  return (
    <SafeAreaProvider>
      <SessionProvider>
        <StatusBar style="dark" />
        <RootNavigator />
      </SessionProvider>
    </SafeAreaProvider>
  )
}
