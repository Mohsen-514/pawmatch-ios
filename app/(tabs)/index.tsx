import { useRouter } from 'expo-router';
import React, { useCallback, useEffect, useRef, useState } from 'react';
import { ActivityIndicator, Alert, Pressable, Share, StyleSheet, Text, View } from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { SafeAreaView } from 'react-native-safe-area-context';
import * as api from '../../src/lib/api';
import MatchModal from '../../src/MatchModal';
import { SwipeCard, SwipeHandle } from '../../src/ProfileCard';
import ReportSheet from '../../src/ReportSheet';
import { SPECIES } from '../../src/types';
import { t, tv } from '../../src/i18n';
import { useSession } from '../../src/Session';
import { C, T, shadow } from '../../src/theme';
import type { Pet } from '../../src/types';
import { Btn, Chip, Empty, IconBtn, Sheet, TopBar, s } from '../../src/ui';

const KM = [0, 5, 10, 25, 50];

export default function Discover() {
  const router = useRouter();
  const { user, pet, profile } = useSession();
  const [all, setAll] = useState<Pet[]>([]);
  const [loading, setLoading] = useState(true);
  const [filters, setFilters] = useState<api.DiscoverFilters>(api.NO_FILTERS);
  const [draft, setDraft] = useState<api.DiscoverFilters>(api.NO_FILTERS);
  const [showFilters, setShowFilters] = useState(false);
  const [match, setMatch] = useState<{ id: string; pet: Pet } | null>(null);
  const [reportPet, setReportPet] = useState<Pet | null>(null);
  const top = useRef<SwipeHandle>(null);
  const seen = useRef(new Set<string>());

  const load = useCallback(async () => {
    if (!user || !pet) return;
    setLoading(true);
    seen.current = new Set();
    try { setAll(await api.discoverPets(user.uid, pet.id, 15, filters)); }
    catch (e: any) { Alert.alert(t('Could not load pets'), e.message); }
    finally { setLoading(false); }
  }, [user?.uid, pet?.id, filters]);
  useEffect(() => { load(); }, [load]);

  const deck = all;
  const [refreshing, setRefreshing] = useState(false);
  // Refresh: pets you passed on come back, so you get a second chance (likes and matches stay).
  async function refresh() {
    if (!pet) return;
    setRefreshing(true);
    try {
      const n = await api.bringBackPassed(pet.id);
      await load();
      if (n === 0) Alert.alert(t('No new pets yet'), t('Everyone nearby has been seen. Try again later or change the filters.'));
    } catch (e: any) { Alert.alert(t('Could not refresh'), e.message); }
    finally { setRefreshing(false); }
  }

  const onDone = useCallback(async (p: Pet, like: boolean) => {
    seen.current.add(p.id);
    setAll((d) => d.filter((x) => x.id !== p.id));
    if (!user || !pet) return;
    try {
      const id = await api.swipe(user.uid, pet, p, like);
      if (id) setMatch({ id, pet: p });
    } catch (e: any) { Alert.alert(t('Swipe not saved'), e.message); }
  }, [user?.uid, pet?.id]);

  // Top up the deck in the background when it runs low
  useEffect(() => {
    if (loading || all.length > 2 || !user || !pet) return;
    api.discoverPets(user.uid, pet.id, 15, filters, all.map((p) => p.id)).then((more) =>
      setAll((cur) => [...cur, ...more.filter((m) => !seen.current.has(m.id) && !cur.some((c) => c.id === m.id))])).catch(() => {});
  }, [all.length]);

  const nFilters = [filters.species, filters.gender, filters.look, filters.km].filter(Boolean).length;

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top']}>
      <TopBar
        left={<IconBtn name="options-outline" onPress={() => { setDraft(filters); setShowFilters(true); }} dot={nFilters > 0} />}
        right={<IconBtn name="notifications-outline" onPress={() => router.push('/notifications')} />}
      />
      <View style={{ flex: 1, marginHorizontal: 12, marginBottom: 12 }}>
        {loading && deck.length === 0 ? <ActivityIndicator color={C.ink} style={{ flex: 1 }} />
          : deck.length === 0 ? (
            <Empty icon="paw-outline" title={t("You've seen everyone for now")}
              text={nFilters ? t('Try removing a filter to meet more pets.') : t('Tap Refresh to see the pets you passed on again, or invite friends with pets near you.')}>
              <Btn title={t('Refresh')} kind="yellow" icon="refresh" loading={refreshing} style={{ alignSelf: 'stretch' }} onPress={refresh} />
              {nFilters > 0 && <Btn title={t('Clear filters')} kind="outline" style={{ alignSelf: 'stretch', marginTop: 8 }} onPress={() => setFilters(api.NO_FILTERS)} />}
              <Btn title={t('Invite friends')} kind="ghost" style={{ marginTop: 6 }} onPress={() =>
                Share.share({ message: t('Join me on PawMatch, the app where pets find friends and playmates 🐾') })} />
            </Empty>
          ) : deck.slice(0, 2).reverse().map((p, i, arr) => (
            <SwipeCard key={p.id} ref={i === arr.length - 1 ? top : undefined} pet={p} me={pet} top={i === arr.length - 1}
              onDone={onDone} onReport={() => setReportPet(p)} />
          ))}
        {deck.length > 0 && (
          <View style={st.acts} pointerEvents="box-none">
            <Pressable style={st.act} accessibilityLabel={t('Pass')} testID="pass-button" onPress={() => top.current?.swipe(false)}><Ionicons name="close" size={32} color={C.ink} /></Pressable>
            <Pressable style={[st.act, { backgroundColor: '#F0A43A', width: 76, height: 76, borderRadius: 38 }]} accessibilityLabel={t('Like')} testID="like-button" onPress={() => top.current?.swipe(true)}><Ionicons name="checkmark" size={36} color="#fff" /></Pressable>
          </View>
        )}
      </View>

      <Sheet visible={showFilters} onClose={() => setShowFilters(false)}>
        <Text style={T.h2}>{t('Filters')}</Text>
        <Text style={[T.mut, { marginTop: 4 }]}>{t('Pets of the same kind as {name} and pets near you come first.', { name: pet?.name })}</Text>
        <Text style={T.sec}>{t('Species')}</Text>
        <View style={s.wrap}>{['', ...SPECIES].map((v) =>
          <Chip key={v || 'any'} label={v ? tv(v) : t('Any')} on={draft.species === v} onPress={() => setDraft({ ...draft, species: v })} />)}</View>
        <Text style={T.sec}>{t('Gender')}</Text>
        <View style={s.wrap}>{['', 'Female', 'Male'].map((v) =>
          <Chip key={v || 'any'} label={v ? tv(v) : t('Any')} on={draft.gender === v} onPress={() => setDraft({ ...draft, gender: v })} />)}</View>
        <Text style={T.sec}>{t('Distance')}</Text>
        {pet?.lat == null ? (
          <Pressable onPress={() => { setShowFilters(false); router.push({ pathname: '/onboarding', params: { edit: pet?.id } }); }}>
            <Text style={[T.mut, { marginBottom: 6 }]}>{t('Add your location in your pet profile to filter by distance.')}</Text>
          </Pressable>
        ) : (
          <View style={s.wrap}>{KM.map((v) =>
            <Chip key={v} label={v ? t('Within {n} km', { n: v }) : t('Any distance')} on={draft.km === v} onPress={() => setDraft({ ...draft, km: v })} />)}</View>
        )}
        <Text style={T.sec}>{t('Looking for')}</Text>
        <View style={s.wrap}>{['', 'Playdates', 'Friends'].map((v) =>
          <Chip key={v || 'any'} label={v ? tv(v) : t('Any')} on={draft.look === v} onPress={() => setDraft({ ...draft, look: v })} />)}</View>
        <Btn title={t('Apply')} onPress={() => { setFilters(draft); setShowFilters(false); }} style={{ marginTop: 18 }} testID="apply-filters" />
        <Btn title={t('Clear filters')} kind="ghost" onPress={() => { setDraft(api.NO_FILTERS); setFilters(api.NO_FILTERS); setShowFilters(false); }} style={{ marginTop: 4 }} />
      </Sheet>

      <MatchModal mine={match ? pet : null} other={match?.pet ?? null}
        onClose={() => setMatch(null)}
        onChat={() => { const id = match!.id; setMatch(null); router.push(`/chat/${id}`); }}
        gold={api.isGold(profile)} uid={user?.uid ?? ''} matchId={match?.id ?? ''}
        onGetGold={() => { setMatch(null); router.push('/plans'); }}
        onSent={() => { const id = match!.id; setMatch(null); router.push(`/chat/${id}`); }} />

      {user && <ReportSheet uid={user.uid} petId={reportPet?.id ?? null} petName={reportPet?.name}
        onClose={() => setReportPet(null)}
        onDone={() => { if (reportPet && pet) { setAll((d) => d.filter((x) => x.id !== reportPet.id)); api.swipe(user.uid, pet, reportPet, false).catch(() => {}); } }} />}
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  acts: { position: 'absolute', left: 0, right: 0, bottom: 18, flexDirection: 'row', justifyContent: 'center', gap: 22 },
  act: { width: 64, height: 64, borderRadius: 32, backgroundColor: C.card, alignItems: 'center', justifyContent: 'center', ...shadow },
});
