// firebase/auth's type entry omits the React Native build, but Metro loads
// @firebase/auth's "react-native" entry, which exports this function.
import type { Persistence } from 'firebase/auth'

declare module 'firebase/auth' {
  export function getReactNativePersistence(storage: {
    getItem(key: string): Promise<string | null>
    setItem(key: string, value: string): Promise<void>
    removeItem(key: string): Promise<void>
  }): Persistence
}
