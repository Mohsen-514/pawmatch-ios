import { Redirect } from 'expo-router';
import { View } from 'react-native';
import { useSession } from '../src/Session';
import { C } from '../src/theme';

// FIX (blank yellow screen at start): the gate in _layout sometimes navigated a moment before the
// navigator was ready, the jump was lost, and the app stayed on this blank screen. <Redirect> waits
// until navigation is ready, so this first screen now always moves on by itself.
export default function Index() {
  const { user, ready, loadError, profile, pets } = useSession();
  if (!ready || (user && loadError)) return <View style={{ flex: 1, backgroundColor: C.hy }} />;
  if (!user) return <Redirect href="/welcome" />;
  if (!profile || pets.length === 0) return <Redirect href="/onboarding" />;
  return <Redirect href="/(tabs)" />;
}
