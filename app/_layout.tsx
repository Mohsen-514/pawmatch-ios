import { Stack, useRootNavigationState, useRouter, useSegments } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import React, { useEffect, useState } from 'react';
import { ActivityIndicator, Text, View } from 'react-native';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { isConfigured } from '../src/lib/supabase';
import { LangProvider, t } from '../src/i18n';
import { SessionProvider, useSession } from '../src/Session';
import { C, T } from '../src/theme';
import { Btn } from '../src/ui';

function Gate() {
  const { user, ready, loadError, pets, profile, retry, signOut } = useSession();
  const seg = useSegments();
  const router = useRouter();
  const [busy, setBusy] = useState(false);
  const navReady = !!useRootNavigationState()?.key;

  useEffect(() => {
    // FIX: wait until the navigator is mounted, or router.replace() can be dropped
    if (!ready || loadError || !navReady) return; // FIX: never route to onboarding when we simply could not load
    const top = seg[0] as string | undefined;
    const inAuth = top === 'welcome' || top === 'auth';
    if (!user) { if (!inAuth) router.replace('/welcome'); return; }
    if (!profile || pets.length === 0) { if (top !== 'onboarding') router.replace('/onboarding'); return; }
    if (inAuth || !top) router.replace('/(tabs)');
  }, [ready, loadError, navReady, user?.uid, pets.length, profile, seg[0]]);

  if (!ready) {
    return <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: C.hy }}><ActivityIndicator color={C.ink} /></View>;
  }
  if (user && loadError) {
    return (
      <View style={{ flex: 1, justifyContent: 'center', padding: 28, backgroundColor: C.bg }}>
        <Text style={T.h1}>{t('No connection')}</Text>
        <Text style={[T.body, { marginTop: 10, marginBottom: 24 }]}>{t("We couldn't load your profile. Check your internet and try again.")}</Text>
        <Btn title={t('Try again')} loading={busy} onPress={async () => { setBusy(true); await retry(); setBusy(false); }} />
        <Btn title={t('Sign out')} kind="ghost" style={{ marginTop: 6 }} onPress={signOut} />
      </View>
    );
  }
  return (
    <Stack screenOptions={{ headerShown: false, contentStyle: { backgroundColor: C.bg } }}>
      <Stack.Screen name="pet/[id]" options={{ presentation: 'modal' }} />
      <Stack.Screen name="notifications" />
      <Stack.Screen name="plans" options={{ presentation: 'modal' }} />
      <Stack.Screen name="post/[id]" />
      <Stack.Screen name="place/[id]" />
      <Stack.Screen name="guide/[id]" />
      <Stack.Screen name="bookings" />
    </Stack>
  );
}

export default function Root() {
  if (!isConfigured) {
    return (
      <View style={{ flex: 1, justifyContent: 'center', padding: 28, backgroundColor: C.hy }}>
        <Text style={T.h1}>Almost there</Text>
        <Text style={[T.body, { marginTop: 12 }]}>Paste your Supabase keys into src/supabase-config.ts, then build again.</Text>
      </View>
    );
  }
  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
    <SafeAreaProvider>
      <LangProvider>
      <SessionProvider>
        <StatusBar style="dark" />
        <Gate />
      </SessionProvider>
      </LangProvider>
    </SafeAreaProvider>
    </GestureHandlerRootView>
  );
}
