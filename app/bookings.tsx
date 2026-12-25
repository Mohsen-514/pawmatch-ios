import { Ionicons } from '@expo/vector-icons';
import { useFocusEffect, useRouter } from 'expo-router';
import React, { useCallback, useState } from 'react';
import { ActivityIndicator, Alert, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { t, tv } from '../src/i18n';
import * as api from '../src/lib/api';
import { cancelReminders, restoreReminders } from '../src/lib/reminders';
import { useSession } from '../src/Session';
import { C, T } from '../src/theme';
import type { Booking } from '../src/types';
import { Btn, Empty, IconBtn, TopBar, s } from '../src/ui';

/** Profile → My appointments: upcoming first, then past and cancelled ones. */
export default function Bookings() {
  const router = useRouter();
  const { user } = useSession();
  const [list, setList] = useState<Booking[] | null>(null);
  const load = useCallback(async () => {
    if (!user) return;
    try {
      const b = await api.myBookings(user.uid);
      setList(b);
      restoreReminders(b).catch(() => {});
    } catch (e: any) { setList([]); Alert.alert(t('Could not load'), e.message); }
  }, [user?.uid]);
  useFocusEffect(useCallback(() => { load(); }, [load]));

  const now = Date.now();
  const when = (b: Booking) => b.startsAt ?? b.at;
  const upcoming = (list ?? []).filter((b) => b.status === 'booked' && when(b) >= now - 3600_000).sort((a, b) => when(a) - when(b));
  const other = (list ?? []).filter((b) => !upcoming.includes(b)).sort((a, b) => when(b) - when(a));

  function cancel(b: Booking) {
    Alert.alert(t('Cancel this appointment?'), `${b.providerName} · ${b.day} ${b.time}`, [
      { text: t('Keep it') },
      { text: t('Cancel appointment'), style: 'destructive', onPress: async () => {
        try { await api.cancelBooking(b.id); await cancelReminders(b.id); load(); }
        catch (e: any) { Alert.alert(t('Not cancelled'), e.message); }
      } },
    ]);
  }

  const Card = ({ b, past }: { b: Booking; past?: boolean }) => (
    <View style={[st.card, past && { opacity: 0.6 }]} testID="booking-card">
      <View style={s.row}>
        <View style={st.icon}><Ionicons name={b.category === 'Vet' ? 'medkit-outline' : 'calendar-outline'} size={22} color={C.ink} /></View>
        <View style={{ flex: 1, marginLeft: 12 }}>
          <Text style={T.h3}>{b.providerName}</Text>
          <Text style={{ color: C.ink, marginTop: 2 }}>{t('{day} at {time}', { day: b.day, time: b.time })}</Text>
          <Text style={[T.mut, { marginTop: 2 }]}>{tv(b.category)} · {t('for {pet}', { pet: b.petName })}{b.location ? ` · ${b.location}` : ''}</Text>
        </View>
        <Text style={T.h3}>{t('{price} EGP', { price: b.price })}</Text>
      </View>
      {b.status === 'cancelled' ? <Text style={[T.mut, { marginTop: 10, color: C.no, fontWeight: '700' }]}>{t('Cancelled')}</Text>
        : !past && <View style={[s.row, { marginTop: 12, justifyContent: 'space-between' }]}>
          <View style={s.row}><Ionicons name="notifications-outline" size={16} color={C.mut} />
            <Text style={[T.mut, { marginLeft: 6, fontSize: 13 }]}>{t('Reminders on this phone')}</Text></View>
          <Btn title={t('Cancel')} kind="outline" style={{ height: 38, paddingHorizontal: 16 }} onPress={() => cancel(b)} />
        </View>}
    </View>
  );

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }}>
      <TopBar title={t('My appointments')} left={<IconBtn name="chevron-back" onPress={() => router.back()} />} />
      {list == null ? <ActivityIndicator color={C.ink} style={{ flex: 1 }} /> : list.length === 0 ? (
        <Empty icon="calendar-outline" title={t('No appointments yet')} text={t('Book grooming, a vet visit or a walker in Explore.')}>
          <Btn title={t('Go to Explore')} kind="yellow" onPress={() => router.replace('/(tabs)/explore')} />
        </Empty>
      ) : (
        <ScrollView contentContainerStyle={{ padding: 18, paddingBottom: 40 }}>
          <Text style={T.sec}>{t('Upcoming')}</Text>
          {upcoming.length === 0 && <Text style={T.mut}>{t('Nothing booked.')}</Text>}
          {upcoming.map((b) => <Card key={b.id} b={b} />)}
          {other.length > 0 && <Text style={T.sec}>{t('Past and cancelled')}</Text>}
          {other.map((b) => <Card key={b.id} b={b} past />)}
        </ScrollView>
      )}
    </SafeAreaView>
  );
}

const st = {
  card: { backgroundColor: C.hyS, borderRadius: 18, padding: 14, marginBottom: 12 },
  icon: { width: 44, height: 44, borderRadius: 14, backgroundColor: C.hy, alignItems: 'center' as const, justifyContent: 'center' as const },
};
