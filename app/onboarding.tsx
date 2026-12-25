import { Ionicons } from '@expo/vector-icons';
import * as Location from 'expo-location';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useMemo, useState } from 'react';
import { Alert, KeyboardAvoidingView, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { randomArt } from '../src/art';
import { ACTIVITIES, FOODS, PROMPTS, TAGS } from '../src/data';
import { t, tv } from '../src/i18n';
import * as api from '../src/lib/api';
import { pickPhoto } from '../src/lib/image';
import { useSession } from '../src/Session';
import { C, T } from '../src/theme';
import { SPECIES } from '../src/types';
import type { LookingFor, Pet, Prompt } from '../src/types';
import { Btn, Chip, Field, IconBtn, PetPic, s } from '../src/ui';
import { parseWeight, realName, realText, sizeFromWeight, weightError, weightText } from '../src/validate';

type Draft = Partial<Omit<Pet, 'prompts'>> & { owner?: string; ownerCity?: string; prompts: Prompt[]; weightStr: string };

// Egypt, roughly: locations outside are not saved (the database refuses them too).
const inEgypt = (lat: number, lng: number) => lat >= 22 && lat <= 31.8 && lng >= 24.6 && lng <= 36.95;

export default function Onboarding() {
  const { edit } = useLocalSearchParams<{ edit?: string }>();
  const router = useRouter();
  const { user, profile, pets, reload, setActive } = useSession();
  const existing = pets.find((p) => p.id === edit);

  const steps = useMemo(() => [
    ...(profile ? [] : ['owner']), 'name', 'species', 'basics', 'look', 'favourites', 'photo', 'personality', 'prompts', 'place', 'done',
  ], [!!profile]);
  const [i, setI] = useState(0);
  const [d, setD] = useState<Draft>(() => existing
    ? { ...existing, prompts: existing.prompts ?? [], weightStr: existing.weightKg ? String(existing.weightKg) : '' }
    : { owner: '', ownerCity: '', species: undefined, tags: [], prompts: [], vaccinated: undefined, weightStr: '', lat: null, lng: null });
  const [busy, setBusy] = useState(false);
  const [locBusy, setLocBusy] = useState(false);
  const [tried, setTried] = useState(false);
  const set = (p: Partial<Draft>) => setD((x) => ({ ...x, ...p }));
  const step = steps[i];
  const art = useMemo(() => d.art ?? (d.species ? randomArt(d.species) : undefined), [d.species, d.art]);

  // ---- checks for each step: field -> reason (only shown after "Continue" was pressed) ----
  const errs: Record<string, string | null> = ((): Record<string, string | null> => {
    switch (step) {
      case 'owner': return { owner: realName(d.owner, 40), city: realText(d.ownerCity, 3, 60) };
      case 'name': return { name: realName(d.name, 20) };
      case 'species': return { species: !d.species ? 'Choose one' : null, kind: d.species === 'Other' ? realName(d.kind, 24) : null };
      case 'basics': return {
        gender: d.gender ? null : 'Choose one', age: d.age == null ? 'Choose one' : null,
        weight: weightError(d.species, d.weightStr), breed: realText(d.breed, 3, 60),
        vacc: d.vaccinated == null ? 'Choose one' : null,
      };
      case 'look': return { look: d.lookingFor ? null : 'Choose one' };
      case 'favourites': return { act: d.favActivity ? null : 'Choose one', food: d.favFood ? null : 'Choose one' };
      case 'photo': return { photo: d.photo ? null : 'A clear photo of your pet is required' };
      case 'personality': return { tags: d.tags?.length ? null : 'Pick at least one', about: realText(d.about, 15, 300) };
      case 'prompts': {
        const [a, b] = d.prompts;
        const same = !!a && !!b && a.a.trim().toLowerCase() === b.a.trim().toLowerCase() && !!a.a.trim();
        return {
          p0: !a ? 'Choose a prompt' : realText(a.a, 3, 90),
          p1: !b ? 'Choose a prompt' : same ? 'Write a different answer for each prompt' : realText(b.a, 3, 90),
        };
      }
      default: return {};
    }
  })();
  const ok = Object.values(errs).every((v) => !v);
  const E = ({ k }: { k: string }) => (tried && errs[k] ? <Text style={st.err} testID={`err-${k}`}>{t(errs[k]!)}</Text> : null);

  async function useMyLocation() {
    setLocBusy(true);
    try {
      const perm = await Location.requestForegroundPermissionsAsync();
      if (!perm.granted) { Alert.alert(t('Location is off'), t('You can still use PawMatch. Distance will not be shown.')); return; }
      const pos = await Location.getCurrentPositionAsync({ accuracy: Location.Accuracy.Balanced });
      const { latitude: lat, longitude: lng } = pos.coords;
      if (!inEgypt(lat, lng)) { Alert.alert(t('Outside Egypt'), t('PawMatch works in Egypt for now, so your location was not saved.')); return; }
      set({ lat: Math.round(lat * 100) / 100, lng: Math.round(lng * 100) / 100 });
    } catch { Alert.alert(t('Could not get your location'), t('Check that location is on, then try again.')); }
    finally { setLocBusy(false); }
  }

  async function finish() {
    if (!user) return;
    setBusy(true);
    try {
      if (!profile) await api.saveUser(user.uid, { name: d.owner!.trim(), city: d.ownerCity?.trim() ?? '' });
      const ownerName = profile?.name ?? d.owner!.trim();
      const kg = parseWeight(d.weightStr)!;
      const id = await api.savePet({
        id: existing?.id, createdAt: existing?.createdAt,
        ownerId: user.uid, ownerName, name: d.name!.trim(), species: d.species!, ...(d.species === 'Other' ? { kind: d.kind!.trim() } : {}),
        breed: d.breed!.trim(), age: d.age!, gender: d.gender!, size: sizeFromWeight(d.species!, kg), weightKg: kg,
        favActivity: d.favActivity!, favFood: d.favFood!, lat: d.lat ?? null, lng: d.lng ?? null,
        lookingFor: d.lookingFor!, tags: d.tags ?? [], vaccinated: !!d.vaccinated, about: d.about!.trim(),
        prompts: d.prompts.map((p) => ({ q: p.q, a: p.a.trim() })),
        photo: d.photo ?? null, art: art!, city: profile?.city ?? d.ownerCity?.trim() ?? '',
      });
      await reload();
      setActive(id);
      router.replace('/(tabs)');
    } catch (e: any) {
      Alert.alert(t('Could not save'), /pets_v150_required/.test(String(e.message)) ? t('Please add a photo and fill in every step.') : e.message);
    } finally { setBusy(false); }
  }

  function next() {
    if (step === 'done') return finish();
    if (!ok) { setTried(true); return; }
    setTried(false);
    setI(i + 1);
  }
  const canClose = pets.length > 0;
  const choosePhoto = async () => { const p = await pickPhoto(); if (p) set({ photo: p }); };

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }}>
      <KeyboardAvoidingView behavior="padding" style={{ flex: 1 }}>
        <View style={st.progress}><View style={[st.fill, { width: `${Math.round((i / (steps.length - 1)) * 100)}%` }]} /></View>
        <View style={[s.row, { justifyContent: 'space-between', paddingHorizontal: 12 }]}>
          {i > 0 && step !== 'done' ? <IconBtn name="chevron-back" onPress={() => { setTried(false); setI(i - 1); }} /> : <View style={{ width: 44 }} />}
          {canClose ? <IconBtn name="close" onPress={() => router.back()} /> : <View />}
        </View>
        <ScrollView contentContainerStyle={{ padding: 22, paddingTop: 6, flexGrow: 1 }} keyboardShouldPersistTaps="handled">
          {step === 'owner' && <>
            <Text style={T.h1}>{t("First, what's your name?")}</Text>
            <Text style={[T.mut, { marginTop: 6, marginBottom: 18 }]}>{t('Other owners see this next to your pet.')}</Text>
            <Field big value={d.owner} onChangeText={(v) => set({ owner: v })} placeholder={t('Sara')} autoFocus maxLength={40} testID="owner-name" />
            <E k="owner" />
            <Text style={[T.h3, { marginTop: 28 }]}>{t('Where do you live?')}</Text>
            <Field big value={d.ownerCity} onChangeText={(v) => set({ ownerCity: v })} placeholder={t('Maadi, Cairo')} maxLength={60} testID="owner-city" />
            <E k="city" />
          </>}

          {step === 'name' && <>
            <Text style={T.h1}>{t("What's your pet called?")}</Text>
            <Text style={[T.mut, { marginTop: 6, marginBottom: 18 }]}>{t('You can add more pets later.')}</Text>
            <Field big value={d.name} onChangeText={(v) => set({ name: v })} placeholder={t('Luna')} autoFocus maxLength={20} testID="pet-name" />
            <E k="name" />
          </>}

          {step === 'species' && <>
            <Text style={[T.h1, { marginBottom: 20 }]}>{t('{name} is a…', { name: d.name })}</Text>
            <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 10 }}>{SPECIES.map((v) =>
              <View key={v} style={{ width: '47%' }}><BigOption label={v === 'Other' ? t('Other animal') : tv(v)} on={d.species === v} onPress={() => set({ species: v, art: existing?.species === v ? existing.art : undefined })} /></View>)}</View>
            <E k="species" />
            {d.species === 'Other' && <>
              <Text style={T.sec}>{t('What animal is it?')}</Text>
              <Field value={d.kind} onChangeText={(v) => set({ kind: v })} placeholder={t('For example: guinea pig, goat, chameleon')} maxLength={24} />
              <E k="kind" />
            </>}
          </>}

          {step === 'basics' && <>
            <Text style={T.h1}>{t('A few basics')}</Text>
            <Text style={T.sec}>{t('Gender')}</Text>
            <View style={s.wrap}>{(['Female', 'Male'] as const).map((v) => <Chip key={v} label={tv(v)} on={d.gender === v} onPress={() => set({ gender: v })} />)}</View>
            <E k="gender" />
            <Text style={T.sec}>{t('Age (years)')}</Text>
            <View style={s.wrap}>{[0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 12].map((v) =>
              <Chip key={v} label={v === 0 ? t('Under 1') : v === 12 ? '12+' : String(v)} on={d.age === v} onPress={() => set({ age: v })} />)}</View>
            <E k="age" />
            <Text style={T.sec}>{t('Weight (kg)')}</Text>
            <View style={s.row}>
              <Field value={d.weightStr} onChangeText={(v) => set({ weightStr: v.replace(/[^\d.,]/g, '').slice(0, 7) })} placeholder={t('For example 4.5')}
                keyboardType="decimal-pad" style={{ flex: 1 }} testID="pet-weight" />
              <Text style={[T.h3, { marginLeft: 10 }]}>{t('kg')}</Text>
            </View>
            {!tried && !!parseWeight(d.weightStr) && !weightError(d.species, d.weightStr) &&
              <Text style={[T.mut, { marginTop: 6 }]}>{weightText(parseWeight(d.weightStr))}</Text>}
            <E k="weight" />
            <Text style={T.sec}>{t('Breed')}</Text>
            <Field value={d.breed} onChangeText={(v) => set({ breed: v })} placeholder={d.species === 'Cat' ? t('Persian, or Mixed') : t('Golden Retriever, or Mixed')} maxLength={60} testID="pet-breed" />
            <E k="breed" />
            <Text style={T.sec}>{t('Vaccinations')}</Text>
            <View style={s.wrap}>
              <Chip label={t('Up to date')} on={d.vaccinated === true} onPress={() => set({ vaccinated: true })} />
              <Chip label={t('Not yet')} on={d.vaccinated === false} onPress={() => set({ vaccinated: false })} />
            </View>
            <E k="vacc" />
          </>}

          {step === 'look' && <>
            <Text style={[T.h1, { marginBottom: 20 }]}>{t('What is {name} looking for?', { name: d.name })}</Text>
            {([['Playdates', 'Fun with other pets nearby'], ['Friends', 'Calm company and walks']] as [LookingFor, string][]).map(([v, sub]) =>
              <BigOption key={v} label={tv(v)} sub={t(sub)} on={d.lookingFor === v} onPress={() => set({ lookingFor: v })} />)}
            <E k="look" />
          </>}

          {step === 'favourites' && <>
            <Text style={T.h1}>{t("{name}'s favourites", { name: d.name })}</Text>
            <Text style={[T.mut, { marginTop: 6 }]}>{t('This helps us suggest pets who enjoy the same things.')}</Text>
            <Text style={T.sec}>{t('Favourite activity')}</Text>
            <View style={s.wrap}>{ACTIVITIES.map((v) => <Chip key={v} label={tv(v)} on={d.favActivity === v} onPress={() => set({ favActivity: v })} />)}</View>
            <E k="act" />
            <Text style={T.sec}>{t('Favourite food')}</Text>
            <View style={s.wrap}>{FOODS.map((v) => <Chip key={v} label={tv(v)} on={d.favFood === v} onPress={() => set({ favFood: v })} />)}</View>
            <E k="food" />
          </>}

          {step === 'photo' && <>
            <Text style={T.h1}>{t('Add a photo')}</Text>
            <Text style={[T.mut, { marginTop: 6 }]}>{t("A real photo of {name} is required. Clear faces get far more likes.", { name: d.name })}</Text>
            <Pressable onPress={choosePhoto} style={{ alignSelf: 'center', marginTop: 22, alignItems: 'center' }} testID="photo-box">
              {d.photo ? <PetPic photo={d.photo} style={st.photoBox} /> : (
                <View style={[st.photoBox, st.photoEmpty, tried && { borderColor: C.no }]}>
                  <Ionicons name="camera-outline" size={44} color={C.ink} />
                  <Text style={[T.h3, { marginTop: 8 }]}>{t('Tap to choose a photo')}</Text>
                </View>
              )}
              <Chip label={d.photo ? t('Change photo') : t('Upload photo')} icon="image-outline" style={{ marginTop: 14 }} onPress={choosePhoto} />
            </Pressable>
            <E k="photo" />
          </>}

          {step === 'personality' && <>
            <Text style={T.h1}>{t("Describe {name}'s personality", { name: d.name })}</Text>
            <Text style={[T.mut, { marginTop: 6, marginBottom: 14 }]}>{t('Pick up to 4.')}</Text>
            <View style={s.wrap}>{TAGS.map((tag) => {
              const on = d.tags?.includes(tag);
              return <Chip key={tag} label={tv(tag)} on={on} onPress={() => set({ tags: on ? d.tags!.filter((x) => x !== tag) : (d.tags!.length < 4 ? [...d.tags!, tag] : d.tags) })} />;
            })}</View>
            <E k="tags" />
            <Text style={T.sec}>{t('Tell others about {name}', { name: d.name })}</Text>
            <Field value={d.about} onChangeText={(v) => set({ about: v })} placeholder={t('Loves fetch, a bit shy with cats')} multiline style={{ minHeight: 90, textAlignVertical: 'top' }} maxLength={300} testID="pet-about" />
            <E k="about" />
          </>}

          {step === 'prompts' && <>
            <Text style={T.h1}>{t('Answer two prompts')}</Text>
            <Text style={[T.mut, { marginTop: 6, marginBottom: 6 }]}>{t('They give people something to talk about.')}</Text>
            {[0, 1].map((k) => {
              const p = d.prompts[k];
              return (
                <View key={k} style={st.promptBox}>
                  <Text style={[T.mut, { fontWeight: '700', marginBottom: 8 }]}>{t('Prompt {n}', { n: k + 1 })}</Text>
                  <ScrollView horizontal showsHorizontalScrollIndicator={false}>
                    {PROMPTS.filter((q) => q === p?.q || !d.prompts.some((x) => x.q === q)).map((q) =>
                      <Chip key={q} label={tv(q)} on={p?.q === q} onPress={() => {
                        const arr = [...d.prompts]; arr[k] = { q, a: p?.a ?? '' }; set({ prompts: arr.filter(Boolean) });
                      }} />)}
                  </ScrollView>
                  {p && <Field value={p.a} onChangeText={(a) => { const arr = [...d.prompts]; arr[k] = { ...p, a }; set({ prompts: arr }); }}
                    placeholder={t('Your answer')} maxLength={90} style={{ marginTop: 6, backgroundColor: '#fff' }} testID={`prompt-answer-${k}`} />}
                  <E k={`p${k}`} />
                </View>
              );
            })}
          </>}

          {step === 'place' && <>
            <Text style={T.h1}>{t('Meet pets near you')}</Text>
            <Text style={[T.mut, { marginTop: 6, fontSize: 15 }]}>{t('Share your approximate location (about 1 km) to see distance and nearby pets first. Your exact address is never saved or shown.')}</Text>
            <View style={[st.placeBox, d.lat != null && { borderColor: C.ok }]}>
              <Ionicons name={d.lat != null ? 'checkmark-circle' : 'location-outline'} size={34} color={d.lat != null ? C.ok : C.ink} />
              <Text style={[T.h3, { marginTop: 8, textAlign: 'center' }]}>{d.lat != null ? t('Location added') : t('Location not shared')}</Text>
            </View>
            <Btn title={d.lat != null ? t('Update my location') : t('Use my location')} kind="outline" icon="navigate-outline" loading={locBusy} onPress={useMyLocation} />
            {d.lat != null && <Btn title={t('Remove location')} kind="ghost" onPress={() => set({ lat: null, lng: null })} style={{ marginTop: 4 }} />}
          </>}

          {step === 'done' && (
            <View style={{ alignItems: 'center', flex: 1, justifyContent: 'center' }}>
              <PetPic photo={d.photo} art={art} style={[st.photoBox, { marginBottom: 24 }]} />
              <Text style={[T.h1, { textAlign: 'center' }]}>{t('{name} is ready to meet friends', { name: d.name })}</Text>
              <Text style={[T.mut, { textAlign: 'center', marginTop: 10, fontSize: 15 }]}>{t('Swipe right to like, left to pass. When two pets like each other, you can chat.')}</Text>
            </View>
          )}
        </ScrollView>
        <View style={{ padding: 22, paddingTop: 8 }}>
          {tried && !ok && <Text style={[st.err, { textAlign: 'center', marginBottom: 8 }]}>{t('Please fix the fields marked in red.')}</Text>}
          <Btn title={step === 'done' ? (existing ? t('Save changes') : t('Start swiping')) : step === 'place' && d.lat == null ? t('Skip for now') : t('Continue')}
            kind={step === 'done' ? 'yellow' : 'ink'} loading={busy} onPress={next} />
        </View>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}

function BigOption({ label, sub, on, onPress }: { label: string; sub?: string; on: boolean; onPress: () => void }) {
  return (
    <Pressable onPress={onPress} style={[st.big, on && { borderColor: C.ink, backgroundColor: C.hyS }]}>
      <Text style={{ fontSize: 17, fontWeight: '700', color: C.ink }}>{label}</Text>
      {sub && <Text style={T.mut}>{sub}</Text>}
    </Pressable>
  );
}

const st = StyleSheet.create({
  progress: { height: 4, backgroundColor: C.line, borderRadius: 2, marginHorizontal: 22, marginTop: 10 },
  fill: { height: 4, backgroundColor: C.hy, borderRadius: 2 },
  big: { borderWidth: 1.5, borderColor: C.line, borderRadius: 18, padding: 18, marginBottom: 10 },
  photoBox: { width: 220, height: 275, borderRadius: 24 },
  photoEmpty: { borderWidth: 2, borderStyle: 'dashed', borderColor: C.line, backgroundColor: C.soft, alignItems: 'center', justifyContent: 'center' },
  promptBox: { backgroundColor: C.hyS, borderRadius: 18, padding: 14, marginTop: 14 },
  placeBox: { borderWidth: 1.5, borderColor: C.line, borderRadius: 20, padding: 22, alignItems: 'center', marginVertical: 22 },
  err: { color: C.no, fontSize: 13, marginTop: 6, fontWeight: '600' },
});
