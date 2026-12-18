// Public configuration, shared with the website (web/js/config.js). These values are
// meant to be visible: access is enforced by Firebase Authentication + Supabase row
// level security, exactly as on the website.
export const firebaseConfig = {
  apiKey: 'AIzaSyDNakwbCd0VrU6MEC0cfuinXRV5lEVzRwU',
  authDomain: 'pointofsale-c6771.firebaseapp.com',
  projectId: 'pointofsale-c6771',
  appId: '1:660647215701:web:bcf950065bbfd5490e8adc',
}

export const SUPABASE_URL = 'https://qnkknretbojqohiitjje.supabase.co'
export const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_5OIrWy_kR-UsGO34-iDPkw_MkWxXJuz'

// Google sign-in: the "Web client" OAuth ID of the Firebase project
// (Firebase console > Authentication > Sign-in method > Google > Web SDK configuration).
// Set it in mobile/.env as EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID. Without it the Google
// button is hidden and email + password still works.
export const GOOGLE_WEB_CLIENT_ID = process.env.EXPO_PUBLIC_GOOGLE_WEB_CLIENT_ID ?? ''
