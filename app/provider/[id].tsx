import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useMemo, useState } from 'react';
import { Alert, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { PROVIDERS } from '../../src/data';
import * as api from '../../src/lib/api';
import { lang, t, tv } from '../../src/i18n';
import { scheduleReminders } from '../../src/lib/reminders';
import { Reviews } from '../../src/explore-ui';
import { useSession } from '../../src/Session';
import { C, T } from '../../src/theme';
import { Btn, Chip, Field, IconBtn, PetPic, Sheet, s } from '../../src/ui';

const TIMES = ['09:00', '10:00', '11:30', '13:00', '16:00', '18:00'];

export default function Provider() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const { user, pets, pet } = useSession();
  const p = PROVIDERS.find((x) => x.id === id)!;
  const days = useMemo(() => [...Array(7)].map((_, i) => { const d = new Date(); d.setDate(d.getDate() + i + 1); return d; }), []);
  const label = (d: Date) => d.toLocaleDateString(lang() === 'ar' ? 'ar-EG' : 'en-GB', { weekday: 'short', day: 'numeric', month: 'short' });
  const [open, setOpen] = useState(false);
  const [done, setDone] = useState(false);
  const [busy, setBusy] = useState(false);
  const [petId, setPetId] = useState(pet?.id ?? '');
  const [dayI, setDayI] = useState(0);
  const day = label(days[dayI]);
  const [reminders, setReminders] = useState(0);
  const [time, setTime] = useState('10:00');
  const [loc, setLoc] = useState(p?.area ?? '');

  if (!p) return null;
  const chosen = pets.find((x) => x.id === petId) ?? pet;

  async function confirm() {
    if (!user || !chosen) return;
    setBusy(true);
    try {
      const start = new Date(days[dayI]); const [hh, mm] = time.split(':').map(Number); start.setHours(hh, mm, 0, 0);
      const b = { ownerId: user.uid, providerId: p.id, providerName: p.name, category: p.cat, petId: chosen.id, petName: chosen.name, day, time, location: loc, price: p.price, startsAt: start.getTime() };
      const id = await api.createBooking(b);
      setDone(true);
      setReminders(await scheduleReminders({ ...b, id }));
    } catch (e: any) { Alert.alert(t('Booking failed'), e.message); } finally { setBusy(false); }
  }

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }}>
      <ScrollView contentContainerStyle={{ padding: 18, paddingBottom: 110 }}>
        <IconBtn name="chevron-back" onPress={() => router.back()} />
        <PetPic photo={p.photo} art={p.art} v={1} style={{ aspectRatio: 16 / 10, borderRadius: 22, marginVertical: 10 }} />
        <Text style={T.h1}>{p.name}</Text>
        <View style={[s.row, { marginVertical: 8 }]}>
          <Ionicons name="star" size={16} color={C.hyD} /><Text style={[T.h3, { marginLeft: 4 }]}>{p.rate}</Text>
          <Text style={T.mut}>  · {t('{n} reviews', { n: p.rev })} · {p.area}</Text>
        </View>
        <Text style={[T.body, { fontSize: 17 }]}>{p.desc}</Text>
        <Reviews targetId={p.id} canBook />
        <View style={{ height: 90 }} />
      </ScrollView>
      <View style={{ position: 'absolute', left: 18, right: 18, bottom: 24 }}>
        <Btn title={t('Book · from {price} EGP', { price: p.price })} kind="yellow" onPress={() => { setDone(false); setOpen(true); }} />
      </View>

      <Sheet visible={open} onClose={() => setOpen(false)}>
        {done ? (
          <View style={{ alignItems: 'center', paddingVertical: 10 }}>
            <View style={{ width: 96, height: 96, borderRadius: 48, backgroundColor: C.hyS, alignItems: 'center', justifyContent: 'center', marginBottom: 16 }}>
              <Ionicons name="checkmark" size={48} color={C.ink} />
            </View>
            <Text style={T.h2}>{t("You're booked")}</Text>
            <Text style={[T.mut, { textAlign: 'center', marginVertical: 8, fontSize: 15 }]}>{p.name}{'\n'}{t('{day} at {time} for {pet}', { day, time, pet: chosen?.name })}</Text>
            <Text style={[T.mut, { textAlign: 'center', fontSize: 13, marginBottom: 6 }]}>{reminders ? t('We will remind you the evening before and 2 hours before.') : t('Turn on notifications to get reminders.')}</Text>
            <Text style={[T.mut, { textAlign: 'center', fontSize: 13, marginBottom: 14 }]}>{t('See it any time in Profile → My appointments. Payment is arranged with the provider for now.')}</Text>
            <Btn title={t('Done')} onPress={() => setOpen(false)} style={{ alignSelf: 'stretch' }} />
          </View>
        ) : <>
          <Text style={T.h2}>{t('Book {name}', { name: p.name })}</Text>
          <Text style={T.mut}>{tv(p.cat)} · {p.area}</Text>
          {pets.length > 1 && <>
            <Text style={T.sec}>{t('For')}</Text>
            <View style={s.wrap}>{pets.map((x) => <Chip key={x.id} label={x.name} on={chosen?.id === x.id} onPress={() => setPetId(x.id)} />)}</View>
          </>}
          <Text style={T.sec}>{t('Date')}</Text>
          <ScrollView horizontal showsHorizontalScrollIndicator={false}>
            {days.map((d, k) => {
              const on = dayI === k;
              return (
                <Pressable key={d.toDateString()} onPress={() => setDayI(k)}
                  style={{ width: 62, borderWidth: 1.5, borderColor: on ? C.ink : C.line, backgroundColor: on ? C.ink : C.card, borderRadius: 16, paddingVertical: 10, alignItems: 'center', marginRight: 8 }}>
                  <Text style={{ fontSize: 13, color: on ? '#fff' : C.mut }}>{d.toLocaleDateString(lang() === 'ar' ? 'ar-EG' : 'en-GB', { weekday: 'short' })}</Text>
                  <Text style={{ fontSize: 20, fontWeight: '800', color: on ? '#fff' : C.ink }}>{d.getDate()}</Text>
                </Pressable>
              );
            })}
          </ScrollView>
          <Text style={T.sec}>{t('Time')}</Text>
          <View style={s.wrap}>{TIMES.map((t) => <Chip key={t} label={t} on={time === t} onPress={() => setTime(t)} />)}</View>
          <Text style={T.sec}>{t('Location')}</Text>
          <Field value={loc} onChangeText={setLoc} />
          <View style={[s.row, { justifyContent: 'space-between', marginVertical: 18, paddingTop: 14, borderTopWidth: 1, borderTopColor: C.line }]}>
            <Text style={T.mut}>{t('Total')}</Text><Text style={T.h2}>{t('{price} EGP', { price: p.price })}</Text>
          </View>
          <Btn title={t('Confirm booking')} kind="yellow" loading={busy} onPress={confirm} />
        </>}
      </Sheet>
    </SafeAreaView>
  );
}
