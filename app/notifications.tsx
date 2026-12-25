import { Ionicons } from '@expo/vector-icons';
import { useRouter } from 'expo-router';
import React, { useEffect, useState } from 'react';
import { Pressable, ScrollView, Text, View } from 'react-native';
import { t } from '../src/i18n';
import { SafeAreaView } from 'react-native-safe-area-context';
import * as api from '../src/lib/api';
import { useSession } from '../src/Session';
import { C, T } from '../src/theme';
import { shortTime } from '../src/time';
import type { Booking } from '../src/types';
import { usePets } from '../src/usePets';
import { IconBtn, IconName, s } from '../src/ui';

interface Item { key: string; icon: IconName; title: string; at: number; fresh: boolean; go?: () => void }

export default function Notifications() {
  const router = useRouter();
  const { user, matches } = useSession();
  const uid = user?.uid ?? '';
  const [bookings, setBookings] = useState<Booking[]>([]);
  useEffect(() => { if (uid) api.myBookings(uid).then(setBookings).catch(() => {}); }, [uid]);
  const other = (m: (typeof matches)[number]) => (m.ownerIds[0] === uid ? m.petIds[1] : m.petIds[0]);
  const pets = usePets(matches.map(other));

  const items: Item[] = [
    ...matches.map((m) => ({ key: 'm' + m.id, icon: 'heart' as IconName, title: t('New match with {name}', { name: pets[other(m)]?.name ?? t('a pet') }), at: m.createdAt, fresh: !m.lastSender, go: () => router.push(`/chat/${m.id}`) })),
    ...matches.filter((m) => api.isUnread(m, uid)).map((m) => ({ key: 'u' + m.id, icon: 'chatbubble' as IconName, title: `${pets[other(m)]?.ownerName ?? t('Someone')}: ${m.lastText}`, at: m.lastAt, fresh: true, go: () => router.push(`/chat/${m.id}`) })),
    ...bookings.map((b) => ({ key: 'b' + b.id, icon: 'calendar' as IconName, title: t('{cat} booked with {place}, {day} at {time}', { cat: t(b.category), place: b.providerName, day: b.day, time: b.time }), at: b.at, fresh: false })),
  ].sort((a, b) => b.at - a.at);

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }}>
      <View style={[s.row, { paddingHorizontal: 8 }]}>
        <IconBtn name="chevron-back" onPress={() => router.back()} />
        <Text style={T.h2}>{t('Notifications')}</Text>
      </View>
      <ScrollView contentContainerStyle={{ paddingHorizontal: 18 }}>
        {items.length === 0 && <Text style={[T.mut, { marginTop: 30, textAlign: 'center' }]}>{t('Matches, messages and appointments show up here.')}</Text>}
        {items.map((n) => (
          <Pressable key={n.key} onPress={n.go} style={[s.row, { paddingVertical: 14, borderBottomWidth: 1, borderBottomColor: C.line }]}>
            <View style={{ width: 44, height: 44, borderRadius: 22, backgroundColor: n.fresh ? C.hyS : C.soft, alignItems: 'center', justifyContent: 'center' }}>
              <Ionicons name={n.icon} size={20} color={C.ink} />
            </View>
            <View style={{ flex: 1, marginLeft: 12 }}>
              <Text style={{ fontSize: 15, color: C.ink, fontWeight: n.fresh ? '800' : '600' }} numberOfLines={2}>{n.title}</Text>
              <Text style={[T.mut, { fontSize: 13 }]}>{shortTime(n.at)}</Text>
            </View>
          </Pressable>
        ))}
      </ScrollView>
    </SafeAreaView>
  );
}
