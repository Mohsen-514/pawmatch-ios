import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useCallback, useEffect, useState } from 'react';
import { Alert, Linking, ScrollView, StyleSheet, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { CHECKED, CLINICS, PLACE_RULES, PLACES } from '../../src/explore-data';
import { PostPhoto, Reviews } from '../../src/explore-ui';
import { isAr, t, tv } from '../../src/i18n';
import * as api from '../../src/lib/api';
import { useSession } from '../../src/Session';
import { C, T } from '../../src/theme';
import { Btn, Chip, Empty, IconBtn, s } from '../../src/ui';

const SLOTS = ['08:00', '10:00', '12:00', '15:00', '17:00', '19:00', '21:00'];

/** A real clinic or pet-friendly place from the PawMatch directory. */
export default function PlacePage() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const { pet } = useSession();
  const d = [...CLINICS, ...PLACES].find((x) => x.id === id);
  const [going, setGoing] = useState<{ slot: string; species: string; n: number }[]>([]);
  const [mine, setMine] = useState<{ id: string; slot: string } | null>(null);
  const [slot, setSlot] = useState('17:00');
  const [busy, setBusy] = useState(false);
  const isPlace = d && d.kind !== 'clinic';
  const load = useCallback(() => {
    if (!d || d.kind === 'clinic') return;
    api.placeGoing(d.id).then(setGoing).catch(() => {});
    api.myCheckIn(d.id).then(setMine).catch(() => {});
  }, [d?.id]);
  useEffect(load, [load]);
  if (!d) return <SafeAreaView style={{ flex: 1 }}><Empty icon="map-outline" title={t('Place not found')} /></SafeAreaView>;

  const km = api.kmBetween(pet, d);
  const open = (url: string) => Linking.openURL(url).catch(() => {});
  const maps = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(`${d.name}, ${d.address}, Egypt`)}`;
  const total = going.reduce((a, g) => a + g.n, 0);
  const bySlot = SLOTS.map((sl) => ({ sl, list: going.filter((g) => g.slot === sl) })).filter((x) => x.list.length);
  const speciesText = (list: { species: string; n: number }[]) =>
    list.map((g) => t('{n} {species} owners', { n: g.n, species: tv(g.species).toLowerCase() })).join(', ');

  async function checkIn() {
    if (!pet) return;
    setBusy(true);
    try { await api.checkIn(d!.id, slot, pet.species); load(); }
    catch (e: any) { Alert.alert(t('Not saved'), t(e.message)); } finally { setBusy(false); }
  }

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top', 'bottom']}>
      <View style={[s.row, { paddingHorizontal: 12, paddingVertical: 6 }]}><IconBtn name="chevron-back" onPress={() => router.back()} /></View>
      <ScrollView contentContainerStyle={{ padding: 18, paddingTop: 4, paddingBottom: 40 }}>
        {d.photo ? (
          <View>
            <PostPhoto uri={d.photo} style={{ aspectRatio: 16 / 10, borderRadius: 22 }} />
            <View style={st.sample}><Text style={{ color: '#fff', fontSize: 11, fontWeight: '700' }}>{t('Sample photo')}</Text></View>
          </View>
        ) : (
          <View style={[st.hero, d.is24 && { backgroundColor: C.noS }]}>
            <Ionicons name={d.kind === 'clinic' ? 'medkit-outline' : d.kind === 'park' ? 'leaf-outline' : d.kind === 'cafe' ? 'cafe-outline' : 'sunny-outline'} size={48} color={d.is24 ? C.no : C.ink} />
          </View>
        )}
        <Text style={[T.h1, { marginTop: 16 }]}>{d.name}</Text>
        <View style={[s.row, { gap: 6, marginTop: 6, flexWrap: 'wrap' }]}>
          {d.is24 && <Text style={st.b24}>{t('24/7')}</Text>}
          {d.homeVisits && <Text style={st.bSoft}>{t('Home visits')}</Text>}
          <Text style={T.mut}>{tv(d.area)}{km != null ? ` · ${api.kmText(km)}` : ''}</Text>
        </View>
        {!!d.note && <Text style={[T.body, { marginTop: 12 }]}>{isAr() && d.noteAr ? d.noteAr : d.note}</Text>}

        <View style={st.box}>
          <View style={[s.row, { alignItems: 'flex-start' }]}><Ionicons name="location-outline" size={20} color={C.ink} /><Text style={[T.body, { marginStart: 8, flex: 1 }]}>{d.address}</Text></View>
          <View style={[s.row, { marginTop: 8 }]}><Ionicons name="time-outline" size={20} color={C.ink} /><Text style={[T.body, { marginStart: 8 }]}>{tv(d.hours)}</Text></View>
        </View>
        <Btn title={t('Directions')} icon="navigate-outline" kind="yellow" style={{ marginTop: 16 }} onPress={() => open(maps)} />
        {d.phone && (
          <View style={[s.row, { gap: 8, marginTop: 8 }]}>
            <Btn title={t('Call')} icon="call-outline" kind="outline" style={{ flex: 1 }} onPress={() => open(`tel:${d.phone}`)} />
            {d.phone.startsWith('01') && <Btn title={t('WhatsApp')} icon="logo-whatsapp" kind="outline" style={{ flex: 1 }}
              onPress={() => open(`https://wa.me/20${d.phone!.slice(1)}?text=${encodeURIComponent(t('Hello, I found you on PawMatch'))}`)} />}
          </View>
        )}

        {isPlace && (
          <View style={st.going}>
            <Text style={T.h2}>{t('Who\'s going today?')}</Text>
            <Text style={[T.mut, { marginTop: 4 }]}>{total ? t('{n} owners plan to come today', { n: total }) : t('Nobody has said they are coming yet. Be the first!')}</Text>
            {bySlot.map(({ sl, list }) => <Text key={sl} style={[T.body, { marginTop: 6 }]}>• {sl} — {speciesText(list)}</Text>)}
            {mine ? (
              <View style={[s.row, { marginTop: 12, justifyContent: 'space-between' }]}>
                <Text style={[T.h3, { flex: 1 }]}>{t('You are going at {time}', { time: mine.slot })}</Text>
                <Chip label={t('Cancel')} onPress={() => api.cancelCheckIn(mine.id).then(load).catch(() => {})} />
              </View>
            ) : (
              <>
                <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginTop: 12, marginHorizontal: -4 }}>
                  {SLOTS.map((x) => <Chip key={x} label={x} on={slot === x} onPress={() => setSlot(x)} />)}
                </ScrollView>
                <Btn title={busy ? t('Saving…') : t('I\'m going with {pet}', { pet: pet?.name })} kind="ink" style={{ marginTop: 10 }} disabled={busy || !pet} onPress={checkIn} testID="going" />
                <Text style={[T.mut, { fontSize: 12, marginTop: 6 }]}>{t('Others only see how many owners and which pets are coming, not who.')}</Text>
              </>
            )}
          </View>
        )}

        <Reviews targetId={d.id} />

        {(d.kind === 'beach' ? [...PLACE_RULES.beach, ...PLACE_RULES.all] : PLACE_RULES.all).map((r) =>
          <Text key={r} style={[T.mut, { fontSize: 12, marginTop: 10 }]}>{t(r)}</Text>)}
        <Text style={[T.mut, { fontSize: 12, marginTop: 4 }]}>{t('From public sources, checked {date}. Call before you go.', { date: CHECKED })}</Text>
      </ScrollView>
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  sample: { position: 'absolute', bottom: 10, end: 10, backgroundColor: 'rgba(0,0,0,0.5)', borderRadius: 8, paddingHorizontal: 8, paddingVertical: 3 },
  hero: { height: 140, borderRadius: 22, backgroundColor: C.hyS, alignItems: 'center', justifyContent: 'center' },
  box: { marginTop: 16, padding: 14, borderRadius: 16, backgroundColor: C.soft },
  going: { marginTop: 20, padding: 16, borderRadius: 18, borderWidth: 1, borderColor: C.line },
  b24: { backgroundColor: C.no, color: '#fff', fontWeight: '800', fontSize: 12, paddingHorizontal: 8, paddingVertical: 2, borderRadius: 999, overflow: 'hidden' },
  bSoft: { backgroundColor: C.soft, color: C.ink, fontWeight: '800', fontSize: 12, paddingHorizontal: 8, paddingVertical: 2, borderRadius: 999, overflow: 'hidden' },
});
