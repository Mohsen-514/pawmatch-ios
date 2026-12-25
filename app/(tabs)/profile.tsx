import { Ionicons } from '@expo/vector-icons';
import { useFocusEffect, useRouter } from 'expo-router';
import React, { useCallback, useState } from 'react';
import { Alert, Pressable, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import Svg, { Circle } from 'react-native-svg';
import * as api from '../../src/lib/api';
import { pickPhoto } from '../../src/lib/image';
import { t, tv } from '../../src/i18n';
import { LangSwitch } from '../../src/LangSwitch';
import { useSession } from '../../src/Session';
import { dateText } from '../../src/time';
import { realName, realText } from '../../src/validate';
import { C, T } from '../../src/theme';
import { Btn, Field, IconName, PetPic, Sheet, TopBar, s } from '../../src/ui';
import type { Payment } from '../../src/types';

export default function Profile() {
  const router = useRouter();
  const { user, profile, pets, pet, matches, setActive, reload, signOut } = useSession();
  const [mode, setMode] = useState<'owner' | 'provider'>('owner');
  const [bookings, setBookings] = useState(0);
  const [editMe, setEditMe] = useState(false);
  const [name, setName] = useState('');
  const [city, setCity] = useState('');
  const [receipts, setReceipts] = useState<Payment[]>([]);
  const [biz, setBiz] = useState<api.Business | null>(null);
  useFocusEffect(useCallback(() => {
    if (!user) return;
    api.myBookings(user.uid).then((b) => setBookings(b.filter((x) => x.status === 'booked' && (x.startsAt ?? x.at) >= Date.now()).length)).catch(() => {});
    api.myPayments().then(setReceipts).catch(() => {});
    api.myBusiness(user.uid).then(setBiz).catch(() => {});
  }, [user?.uid]));
  if (!pet || !user) return null;

  const fields = [pet.photo, pet.about, pet.breed && pet.breed !== pet.species, pet.tags?.length, pet.prompts?.length === 2, profile?.city, pet.weightKg, pet.favActivity, pet.favFood, pet.lat != null];
  const incomplete = !pet.photo || pet.weightKg == null || !pet.favActivity || !pet.favFood;
  const pct = Math.round((fields.filter(Boolean).length / fields.length) * 100);
  const c = 2 * Math.PI * 58;

  // 1.5.3: up to 5 extra photos shown on the profile card (tap to see the next one).
  async function addPhoto() {
    if (!pet) return;
    if ((pet.photos ?? []).length >= 5) return Alert.alert(t('5 extra photos at most'), t('Remove one to add another.'));
    const p = await pickPhoto();
    if (!p) return;
    try { await api.savePet({ ...pet, photos: [...(pet.photos ?? []), p] }); await reload(); } catch (e: any) { Alert.alert(t('Upload failed'), e.message); }
  }
  function removePhoto(ph: string) {
    if (!pet) return;
    Alert.alert(t('Remove this photo?'), '', [{ text: t('Cancel') }, { text: t('Remove'), style: 'destructive', onPress: async () => {
      try { await api.savePet({ ...pet, photos: (pet.photos ?? []).filter((x) => x !== ph) }); await reload(); } catch (e: any) { Alert.alert(t('Not saved'), e.message); }
    } }]);
  }

  async function changePhoto() {
    const p = await pickPhoto();
    if (!p || !pet) return;
    try { await api.savePet({ ...pet, photo: p }); await reload(); } catch (e: any) { Alert.alert(t('Upload failed'), e.message); }
  }

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top']}>
      <TopBar title={t('Profile')} />
      <ScrollView contentContainerStyle={{ paddingHorizontal: 18, paddingBottom: 40 }}>
        <View style={{ alignItems: 'center' }}>
          <Pressable onPress={changePhoto} style={{ width: 128, height: 128, alignItems: 'center', justifyContent: 'center' }}>
            <PetPic photo={pet.photo} art={pet.art} style={{ width: 114, height: 114, borderRadius: 57 }} />
            <Svg viewBox="0 0 128 128" style={{ position: 'absolute', width: 128, height: 128 }}>
              <Circle cx={64} cy={64} r={58} fill="none" stroke={C.line} strokeWidth={5} />
              <Circle cx={64} cy={64} r={58} fill="none" stroke={C.hy} strokeWidth={5} strokeLinecap="round"
                strokeDasharray={`${c}`} strokeDashoffset={c * (1 - pct / 100)} transform="rotate(-90 64 64)" />
            </Svg>
            <View style={{ position: 'absolute', bottom: -6, backgroundColor: C.ink, borderRadius: 999, paddingHorizontal: 10, paddingVertical: 2 }}>
              <Text style={{ color: '#fff', fontWeight: '800', fontSize: 12 }}>{pct}%</Text>
            </View>
          </Pressable>
          <Text style={[T.h1, { marginTop: 16 }]}>{pet.name}, {pet.age}</Text>
          <Text style={[T.mut, { fontSize: 15, marginTop: 4 }]}>{pet.breed} · {t('with {name}', { name: profile?.name })}</Text>
          <View style={[s.row, { gap: 8, marginTop: 14 }]}>
            <Btn title={t('Edit profile')} kind="outline" icon="create-outline" style={{ height: 44 }}
              onPress={() => router.push({ pathname: '/onboarding', params: { edit: pet.id } })} />
             <Btn title={t('Photo')} kind="outline" icon="image-outline" style={{ height: 44 }} onPress={changePhoto} />
          </View>
        </View>
        <Text style={[T.sec, { marginTop: 22 }]}>{t('MORE PHOTOS')}</Text>
        <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginHorizontal: -18 }} contentContainerStyle={{ paddingHorizontal: 18, gap: 10 }}>
          {(pet.photos ?? []).map((ph) => (
            <Pressable key={ph} onLongPress={() => removePhoto(ph)} onPress={() => removePhoto(ph)} testID="extra-photo">
              <PetPic photo={ph} art={pet.art} style={{ width: 84, height: 105, borderRadius: 14 }} />
              <View style={{ position: 'absolute', top: 4, end: 4, backgroundColor: 'rgba(0,0,0,0.55)', borderRadius: 10, width: 20, height: 20, alignItems: 'center', justifyContent: 'center' }}>
                <Text style={{ color: '#fff', fontWeight: '800', fontSize: 12 }}>✕</Text>
              </View>
            </Pressable>
          ))}
          {(pet.photos ?? []).length < 5 && (
            <Pressable onPress={addPhoto} testID="add-photo"
              style={{ width: 84, height: 105, borderRadius: 14, borderWidth: 1.5, borderStyle: 'dashed', borderColor: C.line, alignItems: 'center', justifyContent: 'center' }}>
              <Text style={{ fontSize: 28, color: C.mut }}>+</Text>
              <Text style={[T.mut, { fontSize: 12 }]}>{t('Add photo')}</Text>
            </Pressable>
          )}
        </ScrollView>
        <Text style={[T.mut, { fontSize: 12, marginTop: 6 }]}>{t('Up to 5 more photos. Others tap the photo on your card to see them.')}</Text>

        {incomplete && (
          <Pressable testID="complete-profile" onPress={() => router.push({ pathname: '/onboarding', params: { edit: pet.id } })}
            style={[s.row, { marginTop: 22, padding: 16, borderRadius: 18, borderWidth: 1.5, borderColor: C.no, backgroundColor: '#FFF1F1' }]}>
            <Ionicons name="alert-circle" size={24} color={C.no} />
            <View style={{ flex: 1, marginLeft: 12 }}>
              <Text style={T.h3}>{t('Complete {name}\'s profile', { name: pet.name })}</Text>
              <Text style={[T.mut, { color: C.ink }]}>{t('Add a photo, weight and favourites so others can find {name}.', { name: pet.name })}</Text>
            </View>
            <Ionicons name="chevron-forward" size={20} color={C.ink} />
          </Pressable>
        )}
        {/* Plan (Silver is free; Gold/Premium are DEMO purchases in Early Access) */}
        <Pressable testID="plan-card" onPress={() => router.push('/plans')}
          style={[s.row, { marginTop: 22, padding: 16, borderRadius: 18, backgroundColor: api.isGold(profile) ? C.hy : C.hyS, borderWidth: 1.5, borderColor: C.hy }]}>
          <Ionicons name={api.isGold(profile) ? 'star' : 'star-outline'} size={26} color={C.ink} />
          <View style={{ flex: 1, marginLeft: 12 }}>
            <Text style={T.h3}>{profile?.tier === 'premium' ? t('Premium') : profile?.tier === 'gold' ? t('Gold') : t('Silver (free)')}</Text>
            <Text style={[T.mut, { color: C.ink, marginTop: 2 }]}>
              {api.isGold(profile) && profile?.tierUntil ? t('Active until {date}', { date: dateText(profile.tierUntil) }) : t('Get Gold to start chats and see who liked you')}
            </Text>
          </View>
          <Ionicons name="chevron-forward" size={20} color={C.ink} />
        </Pressable>
        {receipts.length > 0 && (
          <View style={{ marginTop: 10 }}>
            <Text style={T.sec}>{t('RECEIPTS')}</Text>
            {receipts.slice(0, 5).map((r) => (
              <View key={r.id} style={[s.row, { paddingVertical: 8, borderBottomWidth: 1, borderBottomColor: C.line }]}>
                <View style={{ flex: 1 }}>
                  <Text style={T.h3}>{t(r.title)}</Text>
                  <Text style={[T.mut, { fontSize: 12 }]}>{r.id} · {t(r.method)} · {dateText(r.at)}</Text>
                </View>
                <Text style={T.h3}>{t('{price} EGP', { price: r.total })}</Text>
              </View>
            ))}
            <Text style={[T.mut, { fontSize: 12, marginTop: 6 }]}>{t('Demo payments: nothing was charged.')}</Text>
          </View>
        )}

        <View style={{ flexDirection: 'row', backgroundColor: C.soft, borderRadius: 999, padding: 4, marginTop: 22 }}>
          {([['owner', 'Owner'], ['provider', 'Service provider']] as const).map(([k, l]) => (
            <Pressable key={k} onPress={() => setMode(k)} style={{ flex: 1, alignItems: 'center', paddingVertical: 10, borderRadius: 999, backgroundColor: mode === k ? C.card : 'transparent' }}>
              <Text style={{ fontWeight: '700', color: C.ink }}>{t(l)}</Text>
            </Pressable>
          ))}
        </View>

        {mode === 'owner' ? <>
          <Text style={T.sec}>{t('My pets')}</Text>
          <ScrollView horizontal showsHorizontalScrollIndicator={false}>
            {pets.map((p) => (
              <Pressable key={p.id} onPress={() => setActive(p.id)} style={{ width: 96, alignItems: 'center' }}>
                <View style={{ padding: 3, borderRadius: 50, borderWidth: 3, borderColor: p.id === pet.id ? C.hy : 'transparent' }}>
                  <PetPic photo={p.photo} art={p.art} style={{ width: 76, height: 76, borderRadius: 38 }} />
                </View>
                <Text style={[T.h3, { fontSize: 13, marginTop: 6 }]}>{p.name}</Text>
                <Text style={[T.mut, { fontSize: 12 }]}>{p.id === pet.id ? t('Swiping as') : t('Switch')}</Text>
              </Pressable>
            ))}
            <Pressable onPress={() => router.push('/onboarding')} style={{ width: 96, alignItems: 'center' }}>
              <View style={{ width: 82, height: 82, borderRadius: 41, borderWidth: 2, borderStyle: 'dashed', borderColor: C.line, alignItems: 'center', justifyContent: 'center' }}>
                <Ionicons name="add" size={30} color={C.ink} />
              </View>
              <Text style={[T.h3, { fontSize: 13, marginTop: 6 }]}>{t('Add pet')}</Text>
            </Pressable>
          </ScrollView>
          <Pressable testID="my-appointments" onPress={() => router.push('/bookings')}
            style={[s.row, { marginTop: 22, padding: 16, borderRadius: 18, backgroundColor: C.hyS }]}>
            <Ionicons name="calendar" size={24} color={C.ink} />
            <View style={{ flex: 1, marginLeft: 12 }}>
              <Text style={T.h3}>{t('My appointments')}</Text>
              <Text style={[T.mut, { color: C.ink }]}>{bookings ? t('{n} booked · reminders on', { n: bookings }) : t('Grooming, vet visits and walks you book')}</Text>
            </View>
            <Ionicons name="chevron-forward" size={20} color={C.ink} />
          </Pressable>
          <Text style={T.sec}>{t('Your stats')}</Text>
          <View style={{ flexDirection: 'row', gap: 10 }}>
            {[[matches.length, t('Matches')], [pets.length, t('Pets')], [bookings, t('Upcoming')]].map(([n, l]) => (
              <View key={String(l)} style={{ flex: 1, backgroundColor: C.soft, borderRadius: 18, padding: 14, alignItems: 'center' }}>
                <Text style={{ fontSize: 26, fontWeight: '800', color: C.ink }}>{n}</Text><Text style={T.mut}>{l}</Text>
              </View>
            ))}
          </View>
        </> : (
          <View style={{ backgroundColor: C.hyS, borderRadius: 22, padding: 22, marginTop: 16 }}>
            <Text style={T.h2}>{biz ? biz.name : t('List your pet business')}</Text>
            <Text style={[T.body, { marginVertical: 10 }]}>
              {biz ? `${tv(biz.type)} · ${biz.area}. ${api.bizLiveUntil(biz) > Date.now() ? t('Live until {date}.', { date: dateText(api.bizLiveUntil(biz)) }) : t('Hidden: choose a plan to show it again.')}`
                : t('Vets, groomers, pet shops, walkers, trainers and boarding: get found by pet owners in Egypt. Free for 2 months.')}
            </Text>
            <Btn title={biz ? t('Manage my business') : t('List my business')} kind="yellow" icon="storefront-outline" onPress={() => router.push('/my-business')} />
          </View>
        )}

        <Text style={T.sec}>{t('Settings')}</Text>
        <View style={[s.row, { paddingVertical: 12, borderBottomWidth: 1, borderBottomColor: C.line, justifyContent: 'space-between' }]}>
          <View style={s.row}><Ionicons name="language-outline" size={22} color={C.ink} /><Text style={[T.body, { marginLeft: 12 }]}>{t('Language')}</Text></View>
          <View style={{ backgroundColor: C.soft, borderRadius: 999 }}><LangSwitch /></View>
        </View>
        <Row icon="calendar-outline" label={t('My appointments')} onPress={() => router.push('/bookings')} />
        <Row icon="person-outline" label={t('My details')} onPress={() => { setName(profile?.name ?? ''); setCity(profile?.city ?? ''); setEditMe(true); }} />
        <Row icon="notifications-outline" label={t('Notifications')} onPress={() => router.push('/notifications')} />
        <Row icon="shield-checkmark-outline" label={t('Safety tips')} onPress={() => Alert.alert(t('Meet safely'), t('Meet in public parks first, keep pets on a leash, and check vaccination records before playdates. PawMatch is not for breeding or selling animals.'))} />
        <Row icon="log-out-outline" label={t('Sign out')} onPress={() => Alert.alert(t('Sign out?'), '', [{ text: t('Cancel') }, { text: t('Sign out'), style: 'destructive', onPress: signOut }])} />
        <Row icon="trash-outline" label={t('Remove {name}', { name: pet.name })} onPress={() => {
          if (pets.length === 1) return Alert.alert(t('Add another pet first'), t('You need at least one pet profile.'));
          Alert.alert(t('Remove {name}?', { name: pet.name }), t('Their profile will be deleted.'), [{ text: t('Cancel') }, { text: t('Remove'), style: 'destructive', onPress: async () => { await api.deletePet(pet.id); await reload(); } }]);
        }} />
        {/* FIX (Google Play account-deletion policy): in-app path to delete the account and its data */}
        <Row icon="close-circle-outline" label={t('Delete my account')} onPress={() => Alert.alert(
          t('Delete your account?'),
          t('This deletes your profile, your pets, your likes, posts and bookings, and closes your chats. It cannot be undone.'),
          [{ text: t('Cancel') }, {
            text: t('Delete'), style: 'destructive', onPress: async () => {
              try { await api.deleteMyAccount(user.uid); }
              catch (e: any) {
                Alert.alert(t('Not finished'), t('Something went wrong. Please try again.'));
              }
            },
          }],
        )} />
      </ScrollView>

      <Sheet visible={editMe} onClose={() => setEditMe(false)}>
        <Text style={T.h2}>{t('My details')}</Text>
        <Text style={T.sec}>{t('Name')}</Text><Field value={name} onChangeText={setName} maxLength={40} />
        {!!name && !!realName(name, 40) && <Text style={{ color: C.no, marginTop: 4 }}>{t(realName(name, 40)!)}</Text>}
        <Text style={T.sec}>{t('City / area')}</Text><Field value={city} onChangeText={setCity} maxLength={60} testID="details-city" />
        {!!city && !!realText(city, 3, 60) && <Text style={{ color: C.no, marginTop: 4 }}>{t(realText(city, 3, 60)!)}</Text>}
        <Text style={[T.mut, { marginTop: 10 }]}>{user.email}</Text>
        <Btn title={t('Save')} testID="details-save" style={{ marginTop: 18 }} disabled={!!realName(name, 40) || !!realText(city, 3, 60)} onPress={async () => {
          try {
            await api.saveUser(user.uid, { name: name.trim(), city: city.trim() });
            await api.updateOwnerOnPets(user.uid, name.trim(), city.trim());
            await reload(); setEditMe(false);
          } catch (e: any) { Alert.alert(t('Not saved'), t('Check your internet and try again.')); }
        }} />
      </Sheet>
    </SafeAreaView>
  );
}

function Row({ icon, label, onPress }: { icon: IconName; label: string; onPress: () => void }) {
  return (
    <Pressable onPress={onPress} style={[s.row, { paddingVertical: 15, borderBottomWidth: 1, borderBottomColor: C.line }]}>
      <Ionicons name={icon} size={22} color={C.ink} />
      <Text style={[T.body, { flex: 1, marginLeft: 12 }]}>{label}</Text>
      <Ionicons name="chevron-forward" size={18} color={C.mut} />
    </Pressable>
  );
}
