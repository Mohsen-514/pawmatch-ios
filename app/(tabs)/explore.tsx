import { Ionicons } from '@expo/vector-icons';
import * as Location from 'expo-location';
import { useFocusEffect, useRouter } from 'expo-router';
import React, { useCallback, useEffect, useState } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { SvgXml } from 'react-native-svg';
import { Alert, Image, Linking, Pressable, ScrollView, Share, StyleSheet, Text, TextInput, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { PROVIDERS } from '../../src/data';
import { CHECKED, CLINICS, contestTheme, cairoWeek, type Directory, PLACE_RULES, PLACES } from '../../src/explore-data';
import { PostPhoto } from '../../src/explore-ui';
import { EditPostSheet, KindBadge, LikersSheet, postMenu } from '../../src/community-ui';
import { GUIDES } from '../../src/guides';
import { isAr, t, tv } from '../../src/i18n';
import * as api from '../../src/lib/api';
import { pickPhoto } from '../../src/lib/image';
import { useSession } from '../../src/Session';
import { C, T } from '../../src/theme';
import { shortTime } from '../../src/time';
import type { Booking, Post, PostKind } from '../../src/types';
import { usePets } from '../../src/usePets';
import { Btn, Chip, Field, IconBtn, PetPic, Sheet, TopBar, s } from '../../src/ui';
import { realText } from '../../src/validate';

type Seg = 'Services' | 'Places' | 'Guides' | 'Community';

export default function Explore() {
  const [seg, setSeg] = useState<Seg>('Services');
  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top']}>
      <TopBar title={t('Explore')} />
      <View style={st.seg}>
        {(['Services', 'Places', 'Guides', 'Community'] as const).map((v) => (
          <Pressable key={v} onPress={() => setSeg(v)} style={[st.segBtn, seg === v && st.segOn]} testID={`seg-${v}`}>
            <Text numberOfLines={1} style={{ fontWeight: '700', color: C.ink, fontSize: 14 }}>{t(v)}</Text>
          </Pressable>
        ))}
      </View>
      {seg === 'Services' ? <Services goPlaces={() => setSeg('Places')} /> : seg === 'Places' ? <Places /> : seg === 'Guides' ? <Guides /> : <Community />}
    </SafeAreaView>
  );
}

const inEgypt = (lat: number, lng: number) => lat >= 22 && lat <= 31.8 && lng >= 24.6 && lng <= 36.95;

/** Where am I? The pet's saved approximate place, or the phone's location for this visit only (not saved). */
function useOrigin() {
  const { pet } = useSession();
  const [here, setHere] = useState<{ lat: number; lng: number } | null>(null);
  const [busy, setBusy] = useState(false);
  const origin = here ?? (pet?.lat != null && pet?.lng != null ? { lat: pet.lat, lng: pet.lng } : null);
  async function locate() {
    setBusy(true);
    try {
      const perm = await Location.requestForegroundPermissionsAsync();
      if (!perm.granted) return Alert.alert(t('Location is off'), t('Turn on location to see shops and clinics near you.'));
      const p = await Location.getCurrentPositionAsync({ accuracy: Location.Accuracy.Balanced });
      if (!inEgypt(p.coords.latitude, p.coords.longitude)) return Alert.alert(t('Outside Egypt'), t('PawMatch services are in Egypt for now.'));
      setHere({ lat: p.coords.latitude, lng: p.coords.longitude });
    } catch { Alert.alert(t('Could not get your location'), t('Check that location is on, then try again.')); }
    finally { setBusy(false); }
  }
  const header = (title: string, soft = true) => (
    <View style={[s.row, soft ? st.nearBar : { marginTop: 4, marginBottom: 10 }]}>
      {soft && <Ionicons name="navigate-outline" size={20} color={C.hyD} style={{ marginEnd: 10 }} />}
      <View style={{ flex: 1 }}>
        <Text style={T.h3}>{title}</Text>
        <Text style={[T.mut, { fontSize: 13 }]} numberOfLines={1}>{origin ? (here ? t('Using your current location') : t('Using {name}\'s area', { name: pet?.name })) : t('Turn on location to sort by distance')}</Text>
      </View>
      <Pressable onPress={locate} style={st.locBtn} testID="use-location">
        <Ionicons name="navigate-outline" size={15} color={C.ink} />
        <Text style={{ marginStart: 6, fontWeight: '700', color: C.ink, fontSize: 13 }}>{busy ? t('Finding…') : t('Use my location')}</Text>
      </Pressable>
    </View>
  );
  return { origin, header, pet };
}

const nearestFirst = (list: Directory[], origin: { lat: number; lng: number } | null) =>
  list.map((d) => ({ d, km: api.kmBetween(origin, d) })).sort((a, b) => (a.km ?? 1e9) - (b.km ?? 1e9));

const KIND_ICON: Record<Directory['kind'], keyof typeof Ionicons.glyphMap> = { clinic: 'medkit-outline', park: 'leaf-outline', cafe: 'cafe-outline', beach: 'sunny-outline' };

const openNow = (d: Directory) => !!d.is24;
const call = (phone?: string) => phone && Linking.openURL(`tel:${phone}`).catch(() => {});

/** Compact clinic row (mockup): icon tile, name, area · km · Open 24/7, and a "Call now" button. */
function ClinicRow({ d, km }: { d: Directory; km: number | null }) {
  const router = useRouter();
  return (
    <Pressable onPress={() => router.push(`/place/${d.id}`)} style={[s.row, st.rowCard]} testID={`dir-${d.id}`}>
      <View style={[st.tile, d.is24 && { backgroundColor: C.noS }]}><Ionicons name={d.homeVisits ? 'home-outline' : 'medkit-outline'} size={22} color={d.is24 ? C.no : C.hyD} /></View>
      <View style={{ flex: 1, marginHorizontal: 12 }}>
        <Text style={[T.h3, { fontSize: 15 }]} numberOfLines={2}>{d.name}</Text>
        <Text style={[T.mut, { fontSize: 13 }]} numberOfLines={1}>
          {tv(d.area)}{km != null ? ` · ${api.kmText(km)}` : ''} · {d.is24 ? t('Open 24/7') : tv(d.hours)}
        </Text>
      </View>
      {d.phone && (
        <Pressable onPress={() => call(d.phone)} style={st.callBtn} hitSlop={6} testID={`call-${d.id}`}>
          <Ionicons name="call-outline" size={15} color={C.ink} />
          <Text style={{ marginStart: 5, fontWeight: '700', fontSize: 13, color: C.ink }}>{t('Call now')}</Text>
        </Pressable>
      )}
    </Pressable>
  );
}

/** Drawn picture for a place (no copyrighted photos): sky, sun, hills, and a café or water. */
function placeSvg(kind: Directory['kind']) {
  const c = { park: ['#CDEFD3', '#4FA84A', '#FFD36B'], cafe: ['#FBD9CC', '#B8664A', '#FFE08A'], beach: ['#CDEBF6', '#F3D49B', '#FFD36B'], clinic: ['#FFE8A3', '#C98A34', '#FFD36B'] }[kind];
  const extra = kind === 'cafe'
    ? '<rect x="22" y="40" width="56" height="40" rx="4" fill="#fff" opacity=".92"/><rect x="18" y="34" width="64" height="9" rx="3" fill="#B8664A"/><rect x="34" y="54" width="12" height="26" rx="2" fill="#B8664A" opacity=".5"/><rect x="54" y="52" width="16" height="12" rx="2" fill="#7FC8F8"/>'
    : kind === 'beach' ? '<path d="M0 72q25-8 50 0t50 0V100H0z" fill="#5BB6E0"/><path d="M0 84q25-6 50 0t50 0V100H0z" fill="#F3D49B"/>'
    : '<circle cx="30" cy="58" r="12" fill="#3E8E3A"/><rect x="28" y="66" width="4" height="14" fill="#7A4E2D"/><circle cx="70" cy="54" r="15" fill="#3E8E3A"/><rect x="68" y="64" width="4" height="16" fill="#7A4E2D"/>';
  return `<svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg"><rect width="100" height="100" fill="${c[0]}"/><circle cx="78" cy="22" r="10" fill="${c[2]}"/><path d="M0 78q30-16 60-6t40-4V100H0z" fill="${c[1]}" opacity=".45"/>${extra}<circle cx="50" cy="88" r="4" fill="#E5484D"/></svg>`;
}
const PLACE_TAG: Record<Directory['kind'], [keyof typeof Ionicons.glyphMap, string]> = {
  park: ['leaf-outline', 'Park · Dog friendly'], cafe: ['cafe-outline', 'Café · Pet friendly'], beach: ['water-outline', 'Beach · Pets welcome'], clinic: ['medkit-outline', 'Vet clinic'],
};

/** Place card (mockup): picture, tag, name, area · km, hours, call and save buttons. Rating shows only real PawMatch reviews. */
function PlaceCard({ d, km, saved, onSave, rating }: { d: Directory; km: number | null; saved: boolean; onSave: () => void; rating?: [number, number] }) {
  const router = useRouter();
  const [icon, tag] = PLACE_TAG[d.kind];
  return (
    <Pressable onPress={() => router.push(`/place/${d.id}`)} style={[s.row, st.placeCard]} testID={`place-${d.id}`}>
      <View style={st.thumb}>{d.photo ? <Image source={{ uri: d.photo }} style={{ width: '100%', height: '100%' }} resizeMode="cover" /> : <SvgXml xml={placeSvg(d.kind)} width="100%" height="100%" />}</View>
      <View style={{ flex: 1, marginStart: 12 }}>
        <View style={[s.row, { justifyContent: 'space-between' }]}>
          <View style={[s.row, st.tag]}><Ionicons name={icon} size={12} color={C.ink} /><Text style={{ marginStart: 4, fontSize: 12, fontWeight: '600', color: C.ink }}>{t(tag)}</Text></View>
          {rating && <View style={[s.row, st.tag]}><Ionicons name="star" size={12} color={C.hyD} /><Text style={{ marginStart: 3, fontSize: 12, fontWeight: '800', color: C.ink }}>{rating[0].toFixed(1)}</Text><Text style={{ fontSize: 11, color: C.mut }}> ({rating[1]})</Text></View>}
        </View>
        <Text style={[T.h3, { marginTop: 4 }]} numberOfLines={1}>{d.name}</Text>
        <Text style={[T.mut, { fontSize: 13 }]} numberOfLines={1}>{tv(d.area)}{km != null ? ` · ${api.kmText(km)}` : ''}</Text>
        <View style={[s.row, { marginTop: 2 }]}>
          <Text style={{ fontSize: 13, flex: 1 }} numberOfLines={1}>
            {openNow(d) ? <Text style={{ color: C.ok, fontWeight: '700' }}>{t('Open now')} · </Text> : null}
            <Text style={{ color: C.mut }}>{tv(d.hours)}</Text>
          </Text>
          {d.phone && <Pressable onPress={() => call(d.phone)} hitSlop={8} style={{ marginStart: 10 }}><Ionicons name="call-outline" size={19} color={C.ink} /></Pressable>}
          <Pressable onPress={onSave} hitSlop={8} style={{ marginStart: 12 }} testID={`save-${d.id}`}><Ionicons name={saved ? 'bookmark' : 'bookmark-outline'} size={19} color={saved ? C.hyD : C.ink} /></Pressable>
        </View>
      </View>
    </Pressable>
  );
}

/** Places the owner saved (kept on this phone). */
const SAVED_KEY = 'pawmatch.savedPlaces';
function useSaved() {
  const [saved, setSaved] = useState<string[]>([]);
  useEffect(() => { AsyncStorage.getItem(SAVED_KEY).then((v) => v && setSaved(JSON.parse(v))).catch(() => {}); }, []);
  const toggle = (id: string) => setSaved((cur) => {
    const next = cur.includes(id) ? cur.filter((x) => x !== id) : [...cur, id];
    AsyncStorage.setItem(SAVED_KEY, JSON.stringify(next)).catch(() => {});
    return next;
  });
  return { saved, toggle };
}

function Services({ goPlaces }: { goPlaces: () => void }) {
  const router = useRouter();
  const { user } = useSession();
  const { origin, header } = useOrigin();
  const { saved, toggle } = useSaved();
  const [cat, setCat] = useState('All');
  const [allSamples, setAllSamples] = useState(false);
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [biz, setBiz] = useState<api.Business[]>([]);
  useFocusEffect(useCallback(() => {
    if (user) api.myBookings(user.uid).then(setBookings).catch(() => {});
    api.listBusinesses().then(setBiz).catch(() => {});
  }, [user?.uid]));
  const BIZ_CAT: Record<string, string[]> = { Grooming: ['Grooming'], Vet: ['Vet clinic'], Walking: ['Walking'], Training: ['Training'], Boarding: ['Boarding'],
    Shops: ['Pet shop / market', 'Pet food and supplies'] };
  const emergency = cat === 'Emergency';
  // Nearest first (listings without a map pin after them); Pro and verified first among equals.
  const realList = emergency ? [] : biz.filter((b) => cat === 'All' || (BIZ_CAT[cat] ?? []).includes(b.type))
    .map((b) => ({ b, km: api.kmBetween(origin, b) }))
    .sort((x, y) => (x.km ?? 1e9) - (y.km ?? 1e9) || Number(y.b.plan === 'pro') - Number(x.b.plan === 'pro') || Number(y.b.verified) - Number(x.b.verified));
  const clinics = nearestFirst(CLINICS.filter((c) => !emergency || c.is24), origin);
  const near24 = clinics.filter((x) => x.km != null && x.km <= 15);
  const showClinics = emergency || cat === 'All' || cat === 'Vet';
  const list = emergency ? [] : PROVIDERS.filter((p) => cat === 'All' || p.cat === cat);
  const places = nearestFirst(PLACES, origin).slice(0, 3);
  const next = bookings.filter((b) => b.status === 'booked' && (b.startsAt ?? b.at) >= Date.now() - 3600_000)
    .sort((a, b) => (a.startsAt ?? a.at) - (b.startsAt ?? b.at))[0];
  const SampleCard = ({ p, wide }: { p: (typeof PROVIDERS)[number]; wide?: boolean }) => (
    <Pressable onPress={() => router.push(`/provider/${p.id}`)} style={[st.sample, wide && { width: '100%', marginEnd: 0, marginBottom: 12 }]} testID={`sample-${p.id}`}>
      <View>
        <PetPic photo={p.photo} art={p.art} v={1} style={{ aspectRatio: 16 / 10, borderRadius: 14 }} />
        <View style={[st.tag, { position: 'absolute', top: 8, start: 8, backgroundColor: C.card }]}><Text style={{ fontSize: 12, fontWeight: '700', color: C.ink }}>{t(p.cat)}</Text></View>
      </View>
      <Text style={[T.h3, { marginTop: 8, fontSize: 15 }]} numberOfLines={1}>{p.name}</Text>
      <View style={s.row}><Ionicons name="star" size={13} color={C.hyD} /><Text style={{ marginStart: 3, fontWeight: '800', color: C.ink }}>{p.rate}</Text><Text style={[T.mut, { fontSize: 13 }]}> ({p.rev})</Text></View>
      <View style={[s.row, { justifyContent: 'space-between', marginTop: 2 }]}>
        <Text style={[T.mut, { fontSize: 13 }]}>{tv(p.area)}</Text>
        <Text style={{ color: C.ink, fontSize: 13 }}><Text style={{ fontWeight: '800' }}>{t('{price} EGP', { price: p.price })}</Text> / {t(p.unit)}</Text>
      </View>
    </Pressable>
  );
  return (
    <ScrollView contentContainerStyle={{ paddingHorizontal: 18, paddingBottom: 30 }}>
      <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginHorizontal: -18, marginBottom: 10 }} contentContainerStyle={{ paddingHorizontal: 18, alignItems: 'center' }}>
        <Pressable onPress={() => setCat(emergency ? 'All' : 'Emergency')} style={[st.sos, emergency && { backgroundColor: C.no }]} testID="chip-emergency">
          <View style={[st.sosDot, emergency && { backgroundColor: '#fff' }]} />
          <Text style={{ marginStart: 7, fontWeight: '700', color: emergency ? '#fff' : C.no }}>{t('Emergency 24/7')}</Text>
        </Pressable>
        <View style={st.divider} />
        {['All', 'Vet', 'Shops', 'Grooming', 'Walking', 'Training', 'Boarding'].map((c) => <Chip key={c} label={t(c)} on={cat === c} onPress={() => setCat(c)} />)}
      </ScrollView>
      {header(emergency ? t('24-hour vets near you') : t('Near you'))}
      {next && !emergency && (
        <Pressable onPress={() => router.push('/bookings')} style={[s.row, st.upcoming]} testID="next-booking">
          <Ionicons name="calendar-outline" size={22} color={C.ink} />
          <View style={{ marginHorizontal: 12, flex: 1 }}>
            <Text style={T.h3}>{next.providerName}</Text>
            <Text style={{ color: C.ink }}>{t('{day} at {time}', { day: next.day, time: next.time })} · {next.petName}</Text>
          </View>
          <IconBtn name="chevron-forward" size={18} />
        </Pressable>
      )}
      {emergency && (
        <View style={st.sosNote}>
          <Text style={{ color: C.ink }}>{origin && near24.length === 0 ? t('No 24-hour vet within 15 km of this area. Nearest ones below.') : t('Call on the way so the clinic is ready. Hours can change.')}</Text>
        </View>
      )}

      {list.length > 0 && (
        <>
          <View style={[s.row, st.secRow]}>
            <View style={{ flex: 1 }}><Text style={T.h2}>{t('Recommended near you')}</Text><Text style={[T.mut, { fontSize: 13 }]}>{t('Sample providers')}</Text></View>
            {list.length > 1 && <Pressable onPress={() => setAllSamples(!allSamples)} hitSlop={8}><Text style={st.seeAll}>{allSamples ? t('Show less') : t('See all')}</Text></Pressable>}
          </View>
          {allSamples ? list.map((p) => <SampleCard key={p.id} p={p} wide />) : (
            <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginHorizontal: -18 }} contentContainerStyle={{ paddingHorizontal: 18 }}>
              {list.map((p) => <SampleCard key={p.id} p={p} />)}
            </ScrollView>
          )}
        </>
      )}

      {(showClinics || realList.length > 0) && (
        <View style={[s.row, st.secRow]}><Text style={[T.h2, { flex: 1 }]}>{emergency ? t('24-hour vets') : t('Clinics & animal hospitals')}</Text></View>
      )}
      {realList.map(({ b, km }) => (
        <Pressable key={b.id} onPress={() => router.push(`/business/${b.id}`)} style={[s.row, st.rowCard]}>
          <View style={st.tile}><Ionicons name={b.type === 'Vet clinic' ? 'medkit-outline' : 'storefront-outline'} size={22} color={C.hyD} /></View>
          <View style={{ flex: 1, marginHorizontal: 12 }}>
            <Text style={[T.h3, { fontSize: 15 }]} numberOfLines={1}>{b.name}{b.verified ? '  ✓' : ''}</Text>
            <Text style={[T.mut, { fontSize: 13 }]} numberOfLines={1}>{tv(b.type)} · {b.area}{km != null ? ` · ${api.kmText(km)}` : ''}</Text>
          </View>
          {b.priceFrom != null && <View style={st.pricePill}><Text style={{ color: C.hyD, fontWeight: '800', fontSize: 13 }}>{t('from {price} EGP', { price: b.priceFrom })}</Text></View>}
        </Pressable>
      ))}
      {showClinics && clinics.map(({ d, km }) => <ClinicRow key={d.id} d={d} km={km} />)}
      {showClinics && <Text style={[T.mut, { fontSize: 12, marginBottom: 6 }]}>{t('From public sources, checked {date}. Call before you go.', { date: CHECKED })}</Text>}

      {!emergency && cat === 'All' && (
        <>
          <View style={[s.row, st.secRow]}>
            <View style={{ flex: 1 }}><Text style={T.h2}>{t('Pet-friendly places')}</Text><Text style={[T.mut, { fontSize: 13 }]}>{t('Places nearby')}</Text></View>
            <Pressable onPress={goPlaces} hitSlop={8}><Text style={st.seeAll}>{t('See all')}</Text></Pressable>
          </View>
          {places.map(({ d, km }) => <PlaceCard key={d.id} d={d} km={km} saved={saved.includes(d.id)} onSave={() => toggle(d.id)} />)}
        </>
      )}
    </ScrollView>
  );
}

function Places() {
  const { origin, header } = useOrigin();
  const { saved, toggle } = useSaved();
  const [kind, setKind] = useState<'all' | 'saved' | Directory['kind']>('all');
  const [ratings, setRatings] = useState<Record<string, [number, number]>>({});
  useEffect(() => { api.reviewSummary(PLACES.map((p) => p.id)).then(setRatings).catch(() => {}); }, []);
  const list = nearestFirst(PLACES.filter((p) => kind === 'all' || (kind === 'saved' ? saved.includes(p.id) : p.kind === kind)), origin);
  const o = origin ?? { lat: 30.03, lng: 31.47 };
  const FILTERS: [typeof kind, string, keyof typeof Ionicons.glyphMap | undefined][] = [['all', 'All', undefined], ['park', 'Parks', 'leaf-outline'], ['cafe', 'Cafés', 'cafe-outline'], ['beach', 'Beaches', 'water-outline'], ['saved', 'Saved', 'bookmark-outline']];
  return (
    <ScrollView contentContainerStyle={{ paddingHorizontal: 18, paddingBottom: 30 }}>
      <Text style={[T.mut, { marginBottom: 10, textAlign: 'center' }]}>{t('Parks, cafés and beaches where pets are welcome.')}</Text>
      <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginHorizontal: -18, marginBottom: 6 }} contentContainerStyle={{ paddingHorizontal: 18 }}>
        {FILTERS.map(([k, l, icon]) => <Chip key={k} label={t(l)} icon={icon} on={kind === k} onPress={() => setKind(k)} testID={`pfilter-${k}`} />)}
      </ScrollView>
      {header(t('Nearest first'), false)}
      <Pressable onPress={() => Linking.openURL(`https://www.google.com/maps/search/pet+friendly/@${o.lat},${o.lng},12z`).catch(() => {})} style={[s.row, st.mapStrip]}>
        <Ionicons name="map-outline" size={20} color={C.ink} />
        <Text style={{ marginStart: 10, fontWeight: '700', color: C.ink, flex: 1 }}>{t('View on map')}</Text>
        <Ionicons name="paw" size={18} color={C.hyD} /><Ionicons name="location" size={18} color={C.mut} style={{ marginStart: 8 }} /><Ionicons name="expand-outline" size={18} color={C.ink} style={{ marginStart: 12 }} />
      </Pressable>
      {list.length === 0 && <Text style={[T.mut, { textAlign: 'center', marginTop: 24 }]}>{t('Tap the bookmark on a place to save it here.')}</Text>}
      {list.map(({ d, km }) => <PlaceCard key={d.id} d={d} km={km} saved={saved.includes(d.id)} onSave={() => toggle(d.id)} rating={ratings[d.id]} />)}
      {(kind === 'beach' || kind === 'all') && PLACE_RULES.beach.map((r) => <Text key={r} style={[T.mut, { fontSize: 13, marginTop: 4 }]}>• {t(r)}</Text>)}
      <Text style={[T.mut, { fontSize: 12, marginTop: 10 }]}>{t('From public sources, checked {date}. Call before you go.', { date: CHECKED })}</Text>
    </ScrollView>
  );
}

function Guides() {
  const router = useRouter();
  const ar = isAr();
  return (
    <ScrollView contentContainerStyle={{ paddingHorizontal: 18, paddingBottom: 30 }}>
      <Text style={[T.mut, { marginBottom: 12 }]}>{t('Short care and safety guides for pet owners in Egypt.')}</Text>
      {GUIDES.map((g) => (
        <Pressable key={g.id} onPress={() => router.push(`/guide/${g.id}`)} style={[s.row, st.dirRow]} testID={`guide-${g.id}`}>
          <View style={st.bizIcon}><Ionicons name={g.icon as any} size={24} color={C.ink} /></View>
          <View style={{ flex: 1, marginHorizontal: 12 }}>
            <Text style={T.h3}>{(ar ? g.ar : g.en).title}</Text>
            <Text style={T.mut}>{tv(g.forWho)} · {t('{n} min read', { n: g.minutes })}</Text>
          </View>
          <IconBtn name="chevron-forward" size={18} />
        </Pressable>
      ))}
      <Text style={[T.mut, { fontSize: 12, marginTop: 8 }]}>{t('General advice, not a diagnosis. A partner vet will review these guides before Early Access.')}</Text>
    </ScrollView>
  );
}

// ---------------- Community ----------------
const KINDS: { k: PostKind; label: string; icon: keyof typeof Ionicons.glyphMap; hint: string }[] = [
  { k: 'moment', label: 'Moment', icon: 'camera-outline', hint: 'Share a moment with {name}' },
  { k: 'question', label: 'Ask a vet', icon: 'help-circle-outline', hint: 'Your question about care, food or health' },
  { k: 'contest', label: 'Photo contest', icon: 'trophy-outline', hint: 'A caption for your contest photo' },
  { k: 'sitter', label: 'Sitter or walker', icon: 'walk-outline', hint: 'What help do you need? (sitting or walking)' },
  { k: 'adoption', label: 'Free adoption', icon: 'home-outline', hint: 'About the pet: age, health, character' },
  { k: 'lost', label: 'Lost pet', icon: 'alert-circle-outline', hint: 'Describe {name}: colour, collar, character' },
];
const FILTERS = ['All', 'Dogs', 'Cats', 'Questions', 'Contest', 'Sitters', 'Adoption', 'Lost'] as const;
type Filter = (typeof FILTERS)[number];
const FILTER_KIND: Partial<Record<Filter, PostKind>> = { Questions: 'question', Contest: 'contest', Sitters: 'sitter', Adoption: 'adoption', Lost: 'lost' };

function Community() {
  const router = useRouter();
  const { user, profile, pet } = useSession();
  const [posts, setPosts] = useState<Post[]>([]);
  const [text, setText] = useState('');
  const [details, setDetails] = useState('');
  const [kind, setKind] = useState<PostKind>('moment');
  const [photo, setPhoto] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [filter, setFilter] = useState<Filter>('All');
  const [breed, setBreed] = useState('');
  const [editing, setEditing] = useState<Post | null>(null);
  const [likers, setLikers] = useState<string | null>(null);
  const [freeOk, setFreeOk] = useState(false);
  useEffect(() => api.watchPosts(setPosts), []);
  const pets = usePets(posts.map((p) => p.petId));
  const ar = isAr();
  const week = cairoWeek();
  const k = KINDS.find((x) => x.k === kind)!;

  // Lost pets reported in the last 7 days within 5 km of my pet's area (not mine, not found yet).
  const lostNear = posts.filter((p) => p.kind === 'lost' && !p.resolved && p.ownerId !== user?.uid && Date.now() - p.at < 7 * 86400_000)
    .map((p) => ({ p, km: api.kmBetween(pet, { lat: p.lat ?? null, lng: p.lng ?? null }) })).filter((x) => x.km != null && x.km <= 5).sort((a, b) => a.km! - b.km!);

  async function post() {
    if (!user || !pet) return;
    if (kind === 'contest' && !photo) return Alert.alert(t('Add a photo'), t('Contest posts need a photo.'));
    if (kind === 'adoption' && !freeOk) return Alert.alert(t('Adoption is free'), t('Tick the box to confirm there is no price.'));
    if (kind === 'lost' && (pet.lat == null)) return Alert.alert(t('Set your area first'), t('Add your pet\'s area in Profile so neighbours nearby see the alert.'));
    if (text.trim()) { const why = realText(text, 1, 1000); if (why) return Alert.alert(t('Not posted'), t(why)); }
    if (!text.trim() && !photo) return;
    setBusy(true);
    try {
      await api.createPost({ ownerId: user.uid, ownerName: profile?.name ?? '', petId: pet.id, petName: pet.name, text: text.trim(), photo, kind, details: details.trim() });
      setText(''); setPhoto(null); setDetails(''); setKind('moment'); setFreeOk(false);
    } catch (e: any) { Alert.alert(t('Not posted'), t(e.message)); } finally { setBusy(false); }
  }

  const shown = posts.filter((p) => {
    const fk = FILTER_KIND[filter];
    if (fk && p.kind !== fk) return false;
    if (fk === 'contest' && p.contestWeek !== week) return false;
    const species = p.petSpecies || pets[p.petId]?.species;
    if (filter === 'Dogs' && species !== 'Dog') return false;
    if (filter === 'Cats' && species !== 'Cat') return false;
    if (breed.trim() && !(pets[p.petId]?.breed ?? '').toLowerCase().includes(breed.trim().toLowerCase())) return false;
    return true;
  });
  if (filter === 'Contest') shown.sort((a, b) => b.likes.length - a.likes.length || a.at - b.at);

  return (
    <ScrollView contentContainerStyle={{ paddingHorizontal: 18, paddingBottom: 30 }} keyboardShouldPersistTaps="handled">
      {lostNear.slice(0, 2).map(({ p, km }) => (
        <View key={p.id} style={st.lost} testID="lost-banner">
          <Ionicons name="alert-circle" size={22} color={C.no} />
          <View style={{ flex: 1, marginHorizontal: 10 }}>
            <Text style={[T.h3, { color: C.no }]}>{t('Lost {species} near you – {km} away', { species: tv(p.petSpecies || 'pet').toLowerCase(), km: api.kmText(km) })}</Text>
            <Text style={{ color: C.ink }} numberOfLines={2}>{p.petName}{p.details ? ` · ${p.details}` : ''}</Text>
          </View>
          <Chip label={t('I\'ve seen it')} onPress={() => router.push(`/post/${p.id}`)} style={{ backgroundColor: C.card }} />
        </View>
      ))}

      <Pressable style={st.contest} onPress={() => { setFilter('Contest'); }} testID="contest-banner">
        <Ionicons name="trophy" size={26} color={C.hyD} />
        <View style={{ flex: 1, marginHorizontal: 12 }}>
          <Text style={T.h3}>{t('This week: {theme}', { theme: contestTheme(week, ar) })}</Text>
          <Text style={{ color: C.mut, fontSize: 13 }}>{t('Most liked photo wins a badge on its profile.')}</Text>
        </View>
        <Pressable onPress={() => setKind('contest')} style={st.enter} testID="contest-enter"><Text style={{ color: C.white, fontWeight: '800' }}>{t('Enter')}</Text></Pressable>
      </Pressable>

      <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginHorizontal: -18, marginBottom: 6 }} contentContainerStyle={{ paddingHorizontal: 18 }} keyboardShouldPersistTaps="handled">
        {KINDS.map((x) => (
          <Pressable key={x.k} onPress={() => setKind(x.k)} style={[s.row, st.kindBox, kind === x.k && st.kindOn]} testID={`kind-${x.k}`}>
            <Ionicons name={x.icon} size={17} color={C.ink} /><Text style={{ marginStart: 7, fontWeight: '700', color: C.ink }}>{t(x.label)}</Text>
          </Pressable>
        ))}
      </ScrollView>
      <View style={[s.row, { gap: 10, marginBottom: 8 }]}>
        <PetPic photo={pet?.photo} art={pet?.art} style={{ width: 46, height: 46, borderRadius: 23 }} />
        <View style={[s.row, st.inputBox]}>
          <TextInput value={text} onChangeText={setText} placeholder={t(k.hint, { name: pet?.name })} placeholderTextColor={C.mut} maxLength={1000}
            style={{ flex: 1, fontSize: 16, color: C.ink, paddingVertical: 10 }} testID="post-text" />
          <Pressable onPress={async () => { const p = await pickPhoto([1, 1]); if (p) setPhoto(p); }} hitSlop={8} accessibilityLabel={t('Add a photo')} testID="post-photo">
            <Ionicons name="camera-outline" size={22} color={C.ink} />
          </Pressable>
        </View>
      </View>
      {(kind === 'sitter' || kind === 'lost') && (
        <Field value={details} onChangeText={setDetails} maxLength={300} placeholder={t(kind === 'lost' ? 'Last seen where and when?' : 'Dates and area')} style={{ marginBottom: 8 }} />
      )}
      {kind === 'adoption' && (
        <Pressable onPress={() => setFreeOk(!freeOk)} style={[s.row, { marginBottom: 8 }]}>
          <Ionicons name={freeOk ? 'checkbox' : 'square-outline'} size={22} color={C.ink} />
          <Text style={[T.body, { marginStart: 8, flex: 1 }]}>{t('Free adoption, no price. Selling and breeding are not allowed.')}</Text>
        </Pressable>
      )}
      {kind === 'question' && <Text style={[T.mut, { fontSize: 13, marginBottom: 8 }]}>{t('Answers from verified vet clinics are marked. For emergencies, call a 24-hour vet.')}</Text>}
      {photo && <Image source={{ uri: photo }} style={{ width: 120, height: 120, borderRadius: 14, marginBottom: 8 }} />}
      {(text.trim() || photo) && <Chip label={busy ? t('Posting…') : t('Post')} on onPress={post} style={{ alignSelf: 'flex-end' }} testID="post-send" />}

      <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginHorizontal: -18, marginTop: 14 }} contentContainerStyle={{ paddingHorizontal: 18 }}>
        {FILTERS.map((f) => <Chip key={f} label={(f === 'Dogs' ? '🐶 ' : f === 'Cats' ? '🐱 ' : '') + t(f)} on={filter === f} onPress={() => setFilter(f)} testID={`filter-${f}`} />)}
      </ScrollView>
      {(filter === 'Dogs' || filter === 'Cats') && <Field value={breed} onChangeText={setBreed} placeholder={t('Breed (optional)')} style={{ marginTop: 8 }} />}

      {shown.length === 0 && <Text style={[T.mut, { textAlign: 'center', marginTop: 30 }]}>{posts.length ? t('No posts here yet.') : t('No posts yet. Share the first one!')}</Text>}
      {shown.map((p) => {
        const pp = pets[p.petId];
        const liked = !!user && p.likes.includes(user.uid);
        return (
          <View key={p.id} style={st.postCard} testID="post">
            <View style={[s.row, { marginBottom: 10 }]}>
              <PetPic photo={pp?.photo} art={pp?.art} style={{ width: 40, height: 40, borderRadius: 20 }} />
              <View style={{ marginHorizontal: 10, flex: 1 }}>
                <Text style={T.h3} numberOfLines={1}>{p.ownerName}</Text>
                <Text style={[T.mut, { fontSize: 13 }]} numberOfLines={1}>{t('with {pet}', { pet: p.petName })} · {shortTime(p.at)}{p.edited ? ` · ${t('Edited')}` : ''}</Text>
              </View>
              <KindBadge p={p} />
              {p.ownerId === user?.uid && <Pressable onPress={() => postMenu(p, () => setEditing(p), () => setPosts((ps) => ps.filter((x) => x.id !== p.id)))} hitSlop={10} style={{ paddingHorizontal: 4 }} testID="post-menu">
                <Ionicons name="ellipsis-horizontal" size={20} color={C.mut} /></Pressable>}
            </View>
            {!!p.text && <Pressable onPress={() => router.push(`/post/${p.id}`)}><Text style={[T.body, { marginBottom: 8 }]}>{p.text}</Text></Pressable>}
            {!!p.details && <Text style={[T.mut, { marginBottom: 8 }]}>{p.kind === 'lost' ? t('Last seen: {d}', { d: p.details }) : p.details}</Text>}
            {p.photo && <Pressable onPress={() => router.push(`/post/${p.id}`)}><PostPhoto uri={p.photo} style={{ width: '62%', aspectRatio: 1.55, borderRadius: 12 }} /></Pressable>}
            <View style={[s.row, { marginTop: 10, flexWrap: 'wrap' }]}>
              <Chip label={String(p.likes.length)} icon={liked ? 'heart' : 'heart-outline'} onPress={() => user && api.toggleLike(p.id, user.uid, liked)} style={liked ? { borderColor: C.no } : undefined} />
              <Chip label={String(p.commentCount)} icon="chatbubble-outline" onPress={() => router.push(`/post/${p.id}`)} testID="post-comments" />
              <Chip label={t('Share')} icon="share-outline" onPress={() => Share.share({ message: t('{pet} on PawMatch: {text}', { pet: p.petName, text: p.text }) })} />
            </View>
            {p.likes.length > 0 && <Pressable onPress={() => setLikers(p.id)} hitSlop={6}><Text style={[T.mut, { fontWeight: '700', fontSize: 13 }]}>{t('See who liked')}</Text></Pressable>}
          </View>
        );
      })}
      <EditPostSheet post={editing} onClose={() => setEditing(null)} />
      <LikersSheet postId={likers} onClose={() => setLikers(null)} />
    </ScrollView>
  );
}

const st = StyleSheet.create({
  nearBar: { backgroundColor: C.hyS, borderRadius: 16, padding: 12, marginBottom: 12 },
  locBtn: { flexDirection: 'row', alignItems: 'center', borderWidth: 1, borderColor: C.line, backgroundColor: C.card, borderRadius: 999, paddingHorizontal: 12, height: 36 },
  sosDot: { width: 9, height: 9, borderRadius: 5, backgroundColor: C.no },
  divider: { width: 1, height: 26, backgroundColor: C.line, marginEnd: 8, marginBottom: 8 },
  secRow: { marginTop: 18, marginBottom: 10, alignItems: 'flex-end' },
  seeAll: { color: C.hyD, fontWeight: '700' },
  sample: { width: 200, marginEnd: 12, padding: 10, borderRadius: 18, borderWidth: 1, borderColor: C.line, backgroundColor: C.card },
  rowCard: { padding: 12, borderRadius: 16, borderWidth: 1, borderColor: C.line, backgroundColor: C.card, marginBottom: 10 },
  tile: { width: 46, height: 46, borderRadius: 14, backgroundColor: C.hyS, alignItems: 'center', justifyContent: 'center' },
  callBtn: { flexDirection: 'row', alignItems: 'center', borderWidth: 1, borderColor: C.line, borderRadius: 999, paddingHorizontal: 11, height: 34 },
  pricePill: { backgroundColor: C.hyS, borderRadius: 999, paddingHorizontal: 10, paddingVertical: 5 },
  placeCard: { padding: 10, borderRadius: 18, borderWidth: 1, borderColor: C.line, backgroundColor: C.card, marginBottom: 12, alignItems: 'stretch' },
  thumb: { width: 92, height: 100, borderRadius: 12, overflow: 'hidden' },
  tag: { flexDirection: 'row', alignItems: 'center', backgroundColor: C.hyS, borderRadius: 8, paddingHorizontal: 7, paddingVertical: 3 },
  mapStrip: { borderWidth: 1, borderColor: C.line, borderRadius: 14, padding: 14, marginBottom: 12, backgroundColor: C.soft },
  enter: { backgroundColor: C.ink, borderRadius: 999, paddingHorizontal: 20, height: 42, justifyContent: 'center' },
  kindBox: { borderWidth: 1, borderColor: C.line, borderRadius: 12, paddingHorizontal: 14, height: 44, marginEnd: 8, backgroundColor: C.card },
  kindOn: { backgroundColor: C.soft, borderColor: C.mut },
  inputBox: { flex: 1, borderWidth: 1, borderColor: C.line, borderRadius: 14, paddingHorizontal: 14, backgroundColor: C.card, gap: 10 },
  postCard: { marginTop: 14, padding: 14, borderRadius: 18, borderWidth: 1, borderColor: C.line, backgroundColor: C.card },
  bizRow: { padding: 12, borderRadius: 18, backgroundColor: C.hyS, marginBottom: 10 },
  dirRow: { padding: 12, borderRadius: 18, backgroundColor: C.soft, marginBottom: 10 },
  bizIcon: { width: 52, height: 52, borderRadius: 16, backgroundColor: C.hy, alignItems: 'center', justifyContent: 'center' },
  badge24: { backgroundColor: C.no, color: '#fff', fontWeight: '800', fontSize: 11, paddingHorizontal: 7, paddingVertical: 1, borderRadius: 999, overflow: 'hidden' },
  seg: { flexDirection: 'row', backgroundColor: C.soft, borderRadius: 999, padding: 4, marginHorizontal: 18, marginBottom: 14 },
  segBtn: { flex: 1, alignItems: 'center', paddingVertical: 10, borderRadius: 999, paddingHorizontal: 2 },
  segOn: { backgroundColor: C.card, shadowColor: '#000', shadowOpacity: 0.08, shadowRadius: 4, shadowOffset: { width: 0, height: 1 }, elevation: 2 },
  upcoming: { backgroundColor: C.hyS, borderRadius: 18, padding: 14, marginBottom: 16 },
  sos: { flexDirection: 'row', alignItems: 'center', borderWidth: 1.5, borderColor: C.no, borderRadius: 999, paddingHorizontal: 14, height: 40, marginEnd: 8, marginBottom: 8 },
  sosNote: { backgroundColor: C.noS, borderRadius: 14, padding: 12, marginBottom: 10 },
  lost: { flexDirection: 'row', alignItems: 'center', backgroundColor: C.noS, borderRadius: 18, padding: 12, marginBottom: 10 },
  contest: { flexDirection: 'row', alignItems: 'center', backgroundColor: C.hyS, borderRadius: 18, padding: 14, marginBottom: 12, borderWidth: 1, borderColor: '#F3D49B' },
  kind: { backgroundColor: C.hyS, borderRadius: 999, paddingHorizontal: 9, paddingVertical: 3, marginHorizontal: 4 },
  initial: { width: 34, height: 34, borderRadius: 17, backgroundColor: C.hyS, alignItems: 'center', justifyContent: 'center' },
});
