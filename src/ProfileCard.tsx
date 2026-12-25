import { Ionicons } from '@expo/vector-icons';
import React, { forwardRef, useImperativeHandle, useMemo, useRef, useState } from 'react';
import { Animated, Dimensions, Pressable, StyleSheet, Text, View } from 'react-native';
// Swipes use react-native-gesture-handler: Android's built-in touch system let the card's scroll view
// steal sideways drags, so swiping did nothing and only the buttons worked.
import { Gesture, GestureDetector, ScrollView } from 'react-native-gesture-handler';
import { t, tv } from './i18n';
import { kmBetween, kmText } from './lib/api';
import { C, T, shadow } from './theme';
import { weightText } from './validate';
import type { Pet } from './types';
import { IconName, PetPic, s as ui } from './ui';
import { useWinners } from './useWinners';

/** The scrollable profile: big photo, about, facts, prompts, second photo, personality, owner, place. */
export function ProfileBody({ pet, me, onReport, bottomSpace = 130 }: { pet: Pet; me?: Pet | null; onReport?: () => void; bottomSpace?: number }) {
  const km = kmBetween(me, pet);
  const winners = useWinners();
  const age = pet.age === 0 ? t('Under 1 year') : pet.age === 1 ? t('1 year') : t('{n} years', { n: pet.age });
  // Light capsules: the key facts in one tidy group (1.5.2 design).
  const facts: [IconName, string][] = [
    ['gift-outline', age],
    [pet.gender === 'Male' ? 'male' : 'female', tv(pet.gender)],
    ...(pet.vaccinated ? [['shield-checkmark-outline', t('Vaccinated')] as [IconName, string]] : []),
    ...(pet.weightKg ? [['barbell-outline', weightText(pet.weightKg)] as [IconName, string]] : pet.size ? [['resize-outline', tv(pet.size)] as [IconName, string]] : []),
    ['heart-outline', tv(pet.lookingFor)],
    ...(winners.has(pet.id) ? [['trophy-outline', t('Photo contest winner')] as [IconName, string]] : []),
  ];
  // Pets without a photo: the drawn portrait gets a warm cream background instead of bright yellow/blue.
  const warm = pet.photo ? pet.art : pet.art && { ...pet.art, bg: '#F6E7D3', bg2: '#EED8BC' };
  const [p1, p2] = pet.prompts ?? [];
  // 1.5.3: several photos. Tap the right side of the photo for the next one, the left side for the previous.
  const all = [pet.photo, ...(pet.photos ?? [])].filter(Boolean) as string[];
  const [i, setI] = useState(0);
  const cur = all.length ? all[Math.min(i, all.length - 1)] : null;
  const [w, setW] = useState(1);
  return (
    <View>
      <View style={st.photo} onLayout={(e) => setW(e.nativeEvent.layout.width)}>
        <PetPic photo={cur} art={warm} style={StyleSheet.absoluteFillObject} />
        {all.length > 1 && (
          <>
            <Pressable style={StyleSheet.absoluteFill} testID="photo-tap"
              onPress={(e) => setI((n) => (e.nativeEvent.locationX > w / 2 ? Math.min(n + 1, all.length - 1) : Math.max(n - 1, 0)))} />
            <View style={st.bars} pointerEvents="none">
              {all.map((_, k) => <View key={k} style={[st.bar, k === Math.min(i, all.length - 1) && { backgroundColor: '#fff' }]} />)}
            </View>
          </>
        )}
        <View style={st.cap} pointerEvents="none">
          <Text style={st.capName} numberOfLines={1}>{pet.name}, {pet.age}</Text>
          <View style={[ui.row, { marginTop: 2 }]}>
            <Ionicons name={pet.gender === 'Male' ? 'male' : 'female'} size={15} color="#fff" />
            <Text style={st.capLine}> {tv(pet.gender)}</Text>
          </View>
          <Text style={st.capLine} numberOfLines={1}>{pet.breed}{km != null ? `  ·  ${t('{km} away', { km: kmText(km) })}` : ''}</Text>
        </View>
      </View>

      <View style={st.pad}>
        <View style={ui.wrap}>{facts.map(([ic, f]) => <Pill key={ic + f} icon={ic} label={f} />)}</View>

        <Text style={st.h}>{t('About {name}', { name: pet.name })}</Text>
        {!!pet.about && <Text style={st.about}>{pet.about}</Text>}
        <Text style={[st.sub]}>{pet.breed}{pet.size ? ` · ${tv(pet.size)}` : ''}</Text>

        {!!pet.tags?.length && (
          <>
            <Text style={st.h}>{t('Personality')}</Text>
            <View style={ui.wrap}>{pet.tags.map((tag) => <Pill key={tag} label={tv(tag)} />)}</View>
          </>
        )}
        {(pet.favActivity || pet.favFood) && (
          <>
            <Text style={st.h}>{t('Favourites')}</Text>
            <View style={ui.wrap}>
              {!!pet.favActivity && <Pill icon="football-outline" label={tv(pet.favActivity)} />}
              {!!pet.favFood && <Pill icon="restaurant-outline" label={tv(pet.favFood)} />}
            </View>
          </>
        )}
        {p1 && <Prompt q={tv(p1.q)} a={p1.a} />}
      </View>

      {!!pet.photos?.[0] && <PetPic photo={pet.photos[0]} art={pet.art} style={st.photo2} />}
      {p2 && <View style={{ paddingHorizontal: 16 }}><Prompt q={tv(p2.q)} a={p2.a} /></View>}
      {(pet.photos ?? []).slice(1).map((ph) => <PetPic key={ph} photo={ph} art={pet.art} style={st.photo2} />)}

      <View style={st.owner}>
        <Text style={[st.h, { marginTop: 0 }]}>{t('Meet the human')}</Text>
        <View style={ui.row}>
          <View style={st.initial}><Text style={{ fontWeight: '800', fontSize: 18, color: C.ink }}>{(pet.ownerName || '?')[0].toUpperCase()}</Text></View>
          <View style={{ marginStart: 12, flex: 1 }}>
            <Text style={T.h3}>{pet.ownerName}</Text>
            <Text style={[T.mut, { fontSize: 13 }]} numberOfLines={1}>{t('Pet owner')}{pet.city ? ` · ${pet.city}` : ''}</Text>
          </View>
        </View>
      </View>
      {onReport && (
        <Pressable onPress={onReport} style={{ alignItems: 'center', paddingVertical: 14 }}>
          <Text style={[T.mut, { fontSize: 13 }]}>{t('Block or report {name}', { name: pet.name })}</Text>
        </Pressable>
      )}
      {/* room for the floating ✕ and ✓ buttons, so they never cover the owner details */}
      <View style={{ height: bottomSpace }} />
    </View>
  );
}

function Pill({ icon, label }: { icon?: IconName; label: string }) {
  return (
    <View style={st.pill}>
      {icon && <Ionicons name={icon} size={14} color={C.ink} style={{ marginEnd: 5 }} />}
      <Text style={{ fontSize: 14, color: C.ink, fontWeight: '500' }}>{label}</Text>
    </View>
  );
}

function Prompt({ q, a }: { q: string; a: string }) {
  return (
    <View style={st.prompt}>
      <Text style={{ fontSize: 13, fontWeight: '600', color: '#9A6B2F', marginBottom: 4 }}>{q}</Text>
      <Text style={{ fontSize: 18, fontWeight: '700', color: C.ink, lineHeight: 24 }}>{a}</Text>
    </View>
  );
}

// ---------------- Swipe card ----------------
const W = Dimensions.get('window').width;
const SWIPE_DISTANCE = Math.round(W * 0.2);
export interface SwipeHandle { swipe: (like: boolean) => void }

export const SwipeCard = forwardRef<SwipeHandle, { pet: Pet; me?: Pet | null; top: boolean; onDone: (pet: Pet, like: boolean) => void; onReport: () => void }>(
  ({ pet, me, top, onDone, onReport }, ref) => {
    const x = useRef(new Animated.Value(0)).current;
    const fly = (like: boolean) =>
      Animated.timing(x, { toValue: (like ? 1 : -1) * W * 1.4, duration: 260, useNativeDriver: true })
        .start(() => onDone(pet, like));
    useImperativeHandle(ref, () => ({ swipe: fly }));

    // Sideways drag of at least 12 px starts a swipe; an up/down move first lets the profile scroll instead.
    const pan = useMemo(() => Gesture.Pan()
      .enabled(top)
      .runOnJS(true)
      .activeOffsetX([-12, 12])
      .failOffsetY([-14, 14])
      .onUpdate((e) => x.setValue(e.translationX))
      .onEnd((e) => {
        // FIX: was 120 px, so a calm drag across the card sprang back and only the buttons seemed to work.
        // Now ~1/5 of the screen width, or a quick flick, is enough (like Bumble).
        if (Math.abs(e.translationX) > SWIPE_DISTANCE || (Math.abs(e.velocityX) > 500 && Math.abs(e.translationX) > 30)) fly(e.translationX > 0);
        else Animated.spring(x, { toValue: 0, useNativeDriver: true }).start();
      }), [top, pet.id]);

    const rotate = x.interpolate({ inputRange: [-W, 0, W], outputRange: ['-14deg', '0deg', '14deg'] });
    const likeO = x.interpolate({ inputRange: [0, 90], outputRange: [0, 1], extrapolate: 'clamp' });
    const passO = x.interpolate({ inputRange: [-90, 0], outputRange: [1, 0], extrapolate: 'clamp' });

    return (
      <GestureDetector gesture={pan}>
      <Animated.View testID={top ? 'swipe-card' : undefined}
        style={[st.card, top ? { transform: [{ translateX: x }, { rotate }] } : { transform: [{ scale: 0.96 }, { translateY: 10 }] }]}>
        <Animated.View style={[st.stamp, st.like, { opacity: likeO }]}><Text style={st.stampT}>{t('LIKE')}</Text></Animated.View>
        <Animated.View style={[st.stamp, st.pass, { opacity: passO }]}><Text style={st.stampT}>{t('PASS')}</Text></Animated.View>
        <ScrollView showsVerticalScrollIndicator={false} scrollEnabled={top}>
          <ProfileBody pet={pet} me={me} onReport={onReport} />
        </ScrollView>
      </Animated.View>
      </GestureDetector>
    );
  });

const st = StyleSheet.create({
  photo: { margin: 12, marginBottom: 4, aspectRatio: 1, borderRadius: 18, overflow: 'hidden', backgroundColor: C.soft },
  bars: { position: 'absolute', top: 8, left: 10, right: 10, flexDirection: 'row', gap: 4 },
  bar: { flex: 1, height: 3, borderRadius: 2, backgroundColor: 'rgba(255,255,255,0.45)' },
  cap: { position: 'absolute', left: 0, right: 0, bottom: 0, padding: 16, paddingTop: 50, backgroundColor: 'rgba(0,0,0,0.30)' },
  capName: { color: '#fff', fontSize: 28, fontWeight: '800', letterSpacing: -0.5 },
  capLine: { color: '#fff', opacity: 0.92, fontSize: 14 },
  pad: { paddingHorizontal: 16, paddingTop: 10 },
  h: { fontSize: 16, fontWeight: '700', color: C.ink, marginTop: 16, marginBottom: 8 },
  about: { fontSize: 16, color: C.ink, lineHeight: 23 },
  sub: { fontSize: 13, color: C.mut, marginTop: 6 },
  pill: { flexDirection: 'row', alignItems: 'center', borderWidth: 1, borderColor: C.line, backgroundColor: C.card, borderRadius: 999, paddingHorizontal: 12, paddingVertical: 6, marginEnd: 8, marginBottom: 8 },
  prompt: { backgroundColor: '#FFF4E2', borderWidth: 1, borderColor: '#F3E1C0', borderRadius: 14, padding: 14, marginTop: 16, marginBottom: 4 },
  photo2: { marginHorizontal: 16, marginTop: 14, aspectRatio: 4 / 5, borderRadius: 18 },
  owner: { marginTop: 16, paddingHorizontal: 16, paddingTop: 14, borderTopWidth: 1, borderTopColor: C.line },
  initial: { width: 44, height: 44, borderRadius: 22, backgroundColor: '#FBE9D0', alignItems: 'center', justifyContent: 'center' },
  card: { ...StyleSheet.absoluteFillObject, borderRadius: 24, backgroundColor: C.card, overflow: 'hidden', ...shadow },
  // soft LIKE / PASS labels on the photo instead of big coloured blocks
  stamp: { position: 'absolute', top: 30, zIndex: 3, paddingHorizontal: 12, paddingVertical: 5, borderRadius: 10, borderWidth: 1.5 },
  like: { left: 28, backgroundColor: 'rgba(255,236,200,0.92)', borderColor: '#E8B15A', transform: [{ rotate: '-8deg' }] },
  pass: { right: 28, backgroundColor: 'rgba(255,255,255,0.92)', borderColor: C.line, transform: [{ rotate: '8deg' }] },
  stampT: { fontSize: 20, fontWeight: '800', color: '#8A5A1C', letterSpacing: 1 },
});
