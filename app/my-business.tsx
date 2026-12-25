import { Ionicons } from '@expo/vector-icons';
import * as Location from 'expo-location';
import { useFocusEffect, useRouter } from 'expo-router';
import React, { useCallback, useState } from 'react';
import { ActivityIndicator, Alert, KeyboardAvoidingView, Linking, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { t, tv } from '../src/i18n';
import { dateText } from '../src/time';
import { SafeAreaView } from 'react-native-safe-area-context';
import * as api from '../src/lib/api';
import { useSession } from '../src/Session';
import { C, T } from '../src/theme';
import { Btn, Chip, Field, IconBtn, s } from '../src/ui';

// Service providers list their business here. Egypt only. 2 months free, then Basic / Pro (DEMO payment).

const STEPS: [string, string][] = [
  ['Fill in your details', 'Name, type, area, phone and a short description. About 2 minutes.'],
  ['Pin your location', 'Add your address and tap "Use my current location" while you are at the shop or clinic.'],
  ['Get verified', 'Vets send their Veterinary Syndicate card; others their commercial register. We check within 2 working days.'],
  ['Answer customers fast', 'Owners call or WhatsApp you from your listing. Fast replies get more customers.'],
  ['2 months free, then a plan', 'Your listing is free for 2 months. After that choose Basic or Pro to stay listed.'],
  ['Follow the rules', 'No selling or breeding animals and honest prices. Breaking the rules hides your listing.'],
];
type Form = { name: string; type: string; area: string; address: string; phone: string; link: string; hours: string; price: string; about: string; lat: number | null; lng: number | null };
const EMPTY: Form = { name: '', type: '', area: '', address: '', phone: '', link: '', hours: '', price: '', about: '', lat: null, lng: null };
const day = (ms: number) => dateText(ms);
const normPhone = (p: string) => p.replace(/[\s-]/g, '').replace(/^(\+|00)?20(?=1)/, '0');

function check(f: Form) {
  const e: Partial<Record<keyof Form, string>> = {};
  if (f.name.trim().length < 2) e.name = 'Enter the business name';
  if (!f.type) e.type = 'Choose a type';
  if (f.area.trim().length < 2) e.area = 'Enter the area';
  if (f.address.trim().length < 5) e.address = 'Enter street, building or landmark';
  if (!/^01[0125]\d{8}$/.test(normPhone(f.phone))) e.phone = 'Enter an 11-digit Egyptian mobile number';
  if (f.link.trim() && !/^https:\/\/\S+$/i.test(f.link.trim())) e.link = 'Start the link with https://';
  if (f.price.trim() && !/^\d{1,6}$/.test(f.price.trim())) e.price = 'Numbers only';
  return e;
}

export default function MyBusiness() {
  const router = useRouter();
  const { user } = useSession();
  const [biz, setBiz] = useState<api.Business | null>(null);
  const [loading, setLoading] = useState(true);
  const [editing, setEditing] = useState(false);
  const [f, setF] = useState<Form>(EMPTY);
  const [errs, setErrs] = useState<Partial<Record<keyof Form, string>>>({});
  const [busy, setBusy] = useState(false);
  const [locating, setLocating] = useState(false);
  const [plan, setPlan] = useState<'basic' | 'pro'>('basic');

  const load = useCallback(async () => {
    if (!user) return;
    try { const b = await api.myBusiness(user.uid); setBiz(b); if (!b) setEditing(true); }
    catch (e: any) { Alert.alert(t('Could not load'), e.message); } finally { setLoading(false); }
  }, [user?.uid]);
  useFocusEffect(useCallback(() => { load(); }, [load]));

  const set = (k: keyof Form) => (v: string) => setF((x) => ({ ...x, [k]: v }));
  function startEdit() {
    if (biz) setF({ name: biz.name, type: biz.type, area: biz.area, address: biz.address, phone: biz.phone, link: biz.link ?? '',
      hours: biz.hours ?? '', price: biz.priceFrom == null ? '' : String(biz.priceFrom), about: biz.about, lat: biz.lat, lng: biz.lng });
    setEditing(true);
  }

  async function locate() {
    setLocating(true);
    try {
      const perm = await Location.requestForegroundPermissionsAsync();
      if (!perm.granted) { Alert.alert(t('Location is off'), t('Allow location for PawMatch, or just type your address.')); return; }
      const p = await Location.getCurrentPositionAsync({ accuracy: Location.Accuracy.Balanced });
      const { latitude: lat, longitude: lng } = p.coords;
      if (lat < 21.5 || lat > 31.8 || lng < 24.5 || lng > 37) { Alert.alert(t('Outside Egypt'), t('Business listings are only in Egypt for now.')); return; }
      setF((x) => ({ ...x, lat: Math.round(lat * 1e5) / 1e5, lng: Math.round(lng * 1e5) / 1e5 }));
    } catch { Alert.alert(t('No location'), t('Could not get your location. Type your address instead.')); }
    finally { setLocating(false); }
  }

  async function save() {
    const e = check(f); setErrs(e);
    if (Object.keys(e).length || !user) return;
    setBusy(true);
    try {
      await api.saveBusiness(user.uid, {
        name: f.name.trim(), type: f.type as api.Business['type'], area: f.area.trim(), address: f.address.trim(), phone: normPhone(f.phone),
        link: f.link.trim() || null, hours: f.hours.trim() || null, priceFrom: f.price.trim() ? Number(f.price) : null, about: f.about.trim(),
        lat: f.lat, lng: f.lng,
      }, biz?.id);
      setEditing(false); await load();
    } catch (e: any) { Alert.alert(t('Not saved'), e.message); } finally { setBusy(false); }
  }

  async function buy() {
    setBusy(true);
    try { const r = await api.businessDemoPurchase(plan, 'Card (demo)'); Alert.alert(t('Plan active'), `${r.title} · EGP ${r.total}\nDemo payment: nothing was charged.`); await load(); }
    catch (e: any) { Alert.alert(t('Payment not completed'), e.message); } finally { setBusy(false); }
  }

  function remove() {
    if (!biz) return;
    Alert.alert(t('Remove your listing?'), t('Owners will no longer see it. You can list again later.'), [
      { text: t('Cancel'), style: 'cancel' },
      { text: t('Remove'), style: 'destructive', onPress: async () => { try { await api.deleteBusiness(biz.id); setBiz(null); setF(EMPTY); setEditing(true); } catch (e: any) { Alert.alert(t('Not removed'), e.message); } } },
    ]);
  }

  const err = (k: keyof Form) => (errs[k] ? <Text style={st.err}>{t(errs[k]!)}</Text> : null);
  const label = (txt: string, req?: boolean) => <Text style={T.sec}>{t(txt)}{req ? <Text style={{ color: C.no }}> *</Text> : null}</Text>;

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top', 'bottom']}>
      <View style={[s.row, { paddingHorizontal: 12, paddingVertical: 6 }]}>
        <IconBtn name="chevron-back" onPress={() => router.back()} />
        <Text style={[T.h2, { marginLeft: 6 }]}>{t('My business')}</Text>
      </View>
      <KeyboardAvoidingView behavior="padding" style={{ flex: 1 }}>
        {loading ? <ActivityIndicator style={{ marginTop: 40 }} color={C.ink} /> : (
          <ScrollView contentContainerStyle={{ padding: 18, paddingBottom: 40 }} keyboardShouldPersistTaps="handled">
            {biz && !editing && (
              <>
                <View style={st.card} testID="business-card">
                  <View style={[s.row, { justifyContent: 'space-between', alignItems: 'flex-start' }]}>
                    <View style={{ flex: 1 }}>
                      <Text style={T.h2}>{biz.name}</Text>
                      <Text style={T.mut}>{tv(biz.type)} · {biz.area}</Text>
                    </View>
                    <View style={[st.pill, { backgroundColor: api.bizLiveUntil(biz) > Date.now() ? C.ok : C.no }]}>
                      <Text style={{ color: '#fff', fontWeight: '800', fontSize: 12 }}>{api.bizLiveUntil(biz) > Date.now() ? t('Live') : t('Hidden')}</Text>
                    </View>
                  </View>
                  <Text style={[T.body, { marginTop: 10 }]}>
                    {biz.paidUntil && biz.paidUntil > Date.now() ? t('{plan} plan until {date}', { plan: biz.plan === 'pro' ? 'Pro' : 'Basic', date: day(biz.paidUntil) }) : t('Free until {date}', { date: day(biz.freeUntil) })}
                  </Text>
                  <Text style={[T.mut, { marginTop: 4 }]}>{biz.verified ? t('Verified by PawMatch ✓') : t('Not verified yet: send your papers to get the badge')}</Text>
                  <Text style={[T.mut, { marginTop: 4 }]}>{biz.lat != null ? t('Location pinned ✓') : t('No map pin yet: add it so owners get exact directions')}</Text>
                  <View style={[s.row, { gap: 8, marginTop: 14 }]}>
                    <Btn title={t('Edit details')} kind="outline" icon="create-outline" style={{ flex: 1, height: 44 }} onPress={startEdit} />
                    <Btn title={t('See listing')} kind="outline" icon="eye-outline" style={{ flex: 1, height: 44 }} onPress={() => router.push(`/business/${biz.id}`)} />
                  </View>
                </View>

                <Text style={T.sec}>{t('AFTER THE FREE 2 MONTHS')}</Text>
                <View style={[s.row, { gap: 10 }]}>
                  {api.BIZ_PLANS.map((p) => (
                    <Pressable key={p.id} onPress={() => setPlan(p.id)} style={[st.plan, plan === p.id && st.planOn]}>
                      <Text style={T.h3}>{t(p.label)}</Text>
                      <Text style={[T.h2, { marginTop: 2 }]}>{t('{price} EGP', { price: p.price })}</Text>
                      <Text style={[T.mut, { fontSize: 12 }]}>{t('per month')}</Text>
                      {p.perks.map((x) => <Text key={x} style={{ color: C.ink, fontSize: 13, marginTop: 4 }}>• {t(x)}</Text>)}
                    </Pressable>
                  ))}
                </View>
                <Btn title={t('Pay EGP {price} (demo)', { price: plan === 'pro' ? 599 : 299 })} kind="yellow" loading={busy} onPress={buy} style={{ marginTop: 12 }} />
                <Text style={[T.mut, { textAlign: 'center', fontSize: 12, marginTop: 6 }]}>{t('Early Access demo payment: nothing is charged. Time is added after your free period.')}</Text>
                <Btn title={t('Remove my listing')} kind="ghost" onPress={remove} style={{ marginTop: 10 }} />
              </>
            )}

            {editing && (
              <>
                <Text style={T.h2}>{biz ? t('Edit your business') : t('List your business')}</Text>
                <Text style={[T.mut, { marginTop: 4 }]}>{t('Free for 2 months. Egypt only. Fields with')} <Text style={{ color: C.no }}>*</Text> {t('are required.')}</Text>
                {label('Business name', true)}<Field value={f.name} onChangeText={set('name')} placeholder={t('Happy Paws Pet Shop')} maxLength={50} testID="biz-name" />{err('name')}
                {label('Type', true)}
                <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 8 }}>
                  {api.BIZ_TYPES.map((ty) => <Chip key={ty} label={tv(ty)} on={f.type === ty} onPress={() => setF((x) => ({ ...x, type: ty }))} />)}
                </View>{err('type')}
                {label('Area', true)}<Field value={f.area} onChangeText={set('area')} placeholder={t('Fifth Settlement, New Cairo')} maxLength={60} testID="biz-area" />{err('area')}
                {label('Address', true)}<Field value={f.address} onChangeText={set('address')} placeholder={t('Street, building, landmark')} maxLength={120} testID="biz-address" />{err('address')}
                <Pressable onPress={locate} style={[s.row, st.locate]} testID="biz-locate">
                  {locating ? <ActivityIndicator color={C.ink} /> : <Ionicons name={f.lat != null ? 'checkmark-circle' : 'location-outline'} size={20} color={C.ink} />}
                  <Text style={[T.h3, { marginLeft: 8 }]}>{f.lat != null ? t('Location pinned ({lat}, {lng})', { lat: f.lat, lng: f.lng }) : t('Use my current location')}</Text>
                </Pressable>
                {label('Phone or WhatsApp', true)}<Field value={f.phone} onChangeText={set('phone')} placeholder="010 1234 5678" keyboardType="phone-pad" maxLength={16} testID="biz-phone" />{err('phone')}
                {label('Opening hours')}<Field value={f.hours} onChangeText={set('hours')} placeholder={t('Sat–Thu 10am–10pm')} maxLength={80} />
                {label('Prices from (EGP)')}<Field value={f.price} onChangeText={set('price')} placeholder="250" keyboardType="number-pad" maxLength={6} />{err('price')}
                {label('Facebook, Instagram or website')}<Field value={f.link} onChangeText={set('link')} placeholder={t('https://facebook.com/yourpage')} autoCapitalize="none" maxLength={120} />{err('link')}
                {label('About your business')}<Field value={f.about} onChangeText={set('about')} placeholder={t('What you offer, who you are')} multiline maxLength={400} style={{ height: 96, textAlignVertical: 'top' }} />
                <Btn title={biz ? t('Save changes') : t('List my business')} loading={busy} onPress={save} style={{ marginTop: 18 }} />
                {biz && <Btn title={t('Cancel')} kind="ghost" onPress={() => setEditing(false)} style={{ marginTop: 4 }} />}
              </>
            )}

            <Text style={[T.sec, { marginTop: 28 }]}>{t('GUIDE FOR BUSINESSES')}</Text>
            {STEPS.map(([h, d], i) => (
              <View key={h} style={[s.row, { alignItems: 'flex-start', marginBottom: 12 }]}>
                <View style={st.num}><Text style={{ fontWeight: '800', color: C.ink }}>{i + 1}</Text></View>
                <View style={{ flex: 1, marginLeft: 10 }}><Text style={T.h3}>{t(h)}</Text><Text style={[T.mut, { marginTop: 2 }]}>{t(d)}</Text></View>
              </View>
            ))}
            <Pressable onPress={() => Linking.openURL('mailto:?subject=PawMatch business verification')}>
              <Text style={[T.mut, { textDecorationLine: 'underline' }]}>{t('Questions? Contact PawMatch support (email coming soon).')}</Text>
            </Pressable>
          </ScrollView>
        )}
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  card: { borderRadius: 20, padding: 16, backgroundColor: C.hyS, borderWidth: 1.5, borderColor: C.hy },
  pill: { borderRadius: 999, paddingHorizontal: 10, paddingVertical: 3 },
  plan: { flex: 1, borderWidth: 1.5, borderColor: C.line, borderRadius: 18, padding: 12 },
  planOn: { borderColor: C.ink, backgroundColor: C.hyS },
  locate: { marginTop: 10, padding: 12, borderRadius: 14, backgroundColor: C.soft },
  num: { width: 30, height: 30, borderRadius: 15, backgroundColor: C.hy, alignItems: 'center', justifyContent: 'center' },
  err: { color: C.no, marginTop: 4, fontSize: 13 },
});
