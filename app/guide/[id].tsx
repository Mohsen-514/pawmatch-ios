import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React from 'react';
import { Linking, ScrollView, Text, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { CLINICS } from '../../src/explore-data';
import { GUIDES } from '../../src/guides';
import { kmBetween, kmText } from '../../src/lib/api';
import { useSession } from '../../src/Session';
import { isAr, t, tv } from '../../src/i18n';
import { C, T } from '../../src/theme';
import { Empty, IconBtn, s } from '../../src/ui';

export default function GuidePage() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const { pet } = useSession();
  const g = GUIDES.find((x) => x.id === id);
  if (!g) return <SafeAreaView style={{ flex: 1 }}><Empty icon="book-outline" title={t('Guide not found')} /></SafeAreaView>;
  const c = isAr() ? g.ar : g.en;
  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top', 'bottom']}>
      <View style={[s.row, { paddingHorizontal: 12, paddingVertical: 6 }]}><IconBtn name="chevron-back" onPress={() => router.back()} /></View>
      <ScrollView contentContainerStyle={{ padding: 18, paddingTop: 4, paddingBottom: 40 }}>
        <View style={{ width: 64, height: 64, borderRadius: 20, backgroundColor: C.hy, alignItems: 'center', justifyContent: 'center' }}>
          <Ionicons name={g.icon as any} size={32} color={C.ink} />
        </View>
        <Text style={[T.h1, { marginTop: 14 }]}>{c.title}</Text>
        <Text style={[T.mut, { marginTop: 4 }]}>{tv(g.forWho)} · {t('{n} min read', { n: g.minutes })}</Text>
        <Text style={[T.body, { marginTop: 14, fontSize: 17 }]}>{c.intro}</Text>
        {c.sections.map(([h, items]) => (
          <View key={h} style={{ marginTop: 20 }}>
            <Text style={T.h2}>{h}</Text>
            {items.map((it) => (
              <View key={it} style={[s.row, { alignItems: 'flex-start', marginTop: 8 }]}>
                <Text style={[T.body, { width: 18 }]}>•</Text>
                <Text style={[T.body, { flex: 1 }]}>{it}</Text>
              </View>
            ))}
          </View>
        ))}
        {(g.id === 'emergency' || g.id === 'poisons' || g.id === 'heat') && (
          <View style={{ marginTop: 22, padding: 14, borderRadius: 18, backgroundColor: C.noS }}>
            <Text style={T.h3}>{t('24-hour vets near you')}</Text>
            {CLINICS.filter((x) => x.is24).map((x) => ({ x, km: kmBetween(pet, x) })).sort((a, b) => (a.km ?? 1e9) - (b.km ?? 1e9)).slice(0, 3).map(({ x, km }) => (
              <View key={x.id} style={[s.row, { marginTop: 10 }]}>
                <Text style={[T.body, { flex: 1 }]} onPress={() => router.push(`/place/${x.id}`)}>{x.name}{km != null ? ` · ${kmText(km)}` : ''}</Text>
                <IconBtn name="call-outline" bg={C.card} onPress={() => Linking.openURL(`tel:${x.phone}`).catch(() => {})} />
              </View>
            ))}
          </View>
        )}
        <Text style={[T.mut, { fontSize: 12, marginTop: 20 }]}>{t('General advice, not a diagnosis. A partner vet will review these guides before Early Access.')}</Text>
      </ScrollView>
    </SafeAreaView>
  );
}
