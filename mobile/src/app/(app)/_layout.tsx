import { Tabs } from 'expo-router'
import { Icon, colors, type IconName } from '../../components/ui'
import { useSession } from '../../lib/session'

function icon(name: IconName) {
  const TabIcon = ({ color }: { color: unknown }) => <Icon name={name} color={typeof color === 'string' ? color : undefined} size={22} />
  return TabIcon
}

export default function AppTabs() {
  const { can, ctx } = useSession()
  // Tabs the user's role cannot use are hidden; the database refuses them anyway.
  const show = (...perms: string[]) => (can(...perms) ? undefined : null)
  return (
    <Tabs screenOptions={{
      tabBarActiveTintColor: colors.primary, headerTitleStyle: { fontWeight: '600' },
      headerRight: undefined, sceneStyle: { backgroundColor: colors.bg },
    }}>
      <Tabs.Screen name="index" options={{ title: ctx?.store?.store_name || 'Dashboard', tabBarLabel: 'Dashboard', tabBarIcon: icon('grid-outline'), href: show('dashboard.view') }} />
      <Tabs.Screen name="cashier" options={{ title: 'Cashier', tabBarIcon: icon('cart-outline'), href: show('pos.use') }} />
      <Tabs.Screen name="products" options={{ title: 'Products', tabBarIcon: icon('cube-outline'), href: show('products.view', 'pos.use') }} />
      <Tabs.Screen name="sales" options={{ title: 'Sales', tabBarIcon: icon('receipt-outline'), href: show('sales.view_all', 'sales.view_own') }} />
      <Tabs.Screen name="account" options={{ title: 'Account', tabBarIcon: icon('person-circle-outline') }} />
    </Tabs>
  )
}
