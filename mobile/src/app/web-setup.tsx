import { Text } from 'react-native'
import { AuthScreen } from '../components/AuthScreen'
import { Button, s } from '../components/ui'
import { useSession } from '../lib/session'

// First-time setup (administrator + first store) is done once on the website.
export default function WebSetup() {
  const { firebaseUser, logout, retry } = useSession()
  return (
    <AuthScreen title="Finish setup on the website" subtitle="This POS has not been set up yet.">
      <Text style={s.muted}>
        Open the POS website on a computer and complete first-time setup (administrator account and store details).
        Then come back and sign in here.
      </Text>
      <Button title="I've finished setup" onPress={retry} />
      {firebaseUser ? <Button variant="secondary" title="Sign out" onPress={logout} /> : null}
    </AuthScreen>
  )
}
