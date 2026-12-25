import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useEffect, useState } from 'react';
import { ActivityIndicator, Linking, ScrollView, StyleSheet, Text, View } from 'react-native';
import { t } from '../../src/i18n';
import { SafeAreaView } from 'react-native-safe-area-context';
import * as api from '../../src/lib/api';
import { C, T } from '../../src/theme';
import { Btn, Empty, IconBtn, s } from '../../src/ui';
import { Reviews } from '../../src/explore-ui';

// A real business listing (from the database). Owners contact the business directly.
export default function BusinessPage() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const [b, setB] = useState<api.Business | null | undefined>(undefined);
  useEffect(() => { if (id) api.getBusiness(id).then(setB).catch(() => setB(null)); }, [id]);

  const intl = (p: string) => '+20' + p.replace(/^0/, '');
  const open = (url: string) => Linking.openURL(url).catch(() => {});

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top', 'bottom']}>
      <View style={[s.row, { paddingHorizontal: 12, paddingVertical: 6 }]}>
        <IconBtn name="chevron-back" onPress={() => router.back()} />
      </View>
      {b === undefined ? <ActivityIndicator style={{ marginTop: 40 }} color={C.ink} /> : !b ? (
        <Empty icon="storefront-outline" title={t('Listing not available')} text={t('This business is no longer listed.')} />
      ) : (
        <ScrollView contentContainerStyle={{ padding: 18, paddingBottom: 40 }}>
          <View style={st.hero}>
            <Ionicons name={b.type === 'Vet clinic' ? 'medkit-outline' : b.type === 'Grooming' ? 'cut-outline' : 'storefront-outline'} size={48} color={C.ink} />
          </View>
          <View style={[s.row, { marginTop: 16, flexWrap: 'wrap', gap: 6 }]}>
            <Text style={[T.h1, { marginRight: 4 }]}>{b.name}</Text>
            {b.verified && <View style={[st.badge, { backgroundColor: C.ok }]}><Text style={st.badgeT}>{t('Verified')}</Text></View>}
            {!b.verified && <View style={[st.badge, { backgroundColor: C.soft }]}><Text style={[st.badgeT, { color: C.ink }]}>{t('New')}</Text></View>}
          </View>
          <Text style={[T.mut, { fontSize: 15, marginTop: 4 }]}>{t(b.type)} · {b.area}</Text>
          {b.priceFrom != null && <Text style={[T.h3, { marginTop: 10 }]}>{t('from {price} EGP', { price: b.priceFrom })}</Text>}
          {!!b.about && <Text style={[T.body, { marginTop: 12 }]}>{b.about}</Text>}

          <View style={st.box}>
            <View style={[s.row, { alignItems: 'flex-start' }]}><Ionicons name="location-outline" size={20} color={C.ink} /><Text style={[T.body, { marginLeft: 8, flex: 1 }]}>{b.address}, {b.area}</Text></View>
            {!!b.hours && <View style={[s.row, { marginTop: 8 }]}><Ionicons name="time-outline" size={20} color={C.ink} /><Text style={[T.body, { marginLeft: 8 }]}>{b.hours}</Text></View>}
          </View>

          <Btn title={t('Directions')} icon="navigate-outline" kind="yellow" style={{ marginTop: 16 }} onPress={() => open(api.mapsUrl(b))} />
          <View style={[s.row, { gap: 8, marginTop: 8 }]}>
            <Btn title={t('Call')} icon="call-outline" kind="outline" style={{ flex: 1 }} onPress={() => open(`tel:${b.phone}`)} />
            <Btn title={t('WhatsApp')} icon="logo-whatsapp" kind="outline" style={{ flex: 1 }}
              onPress={() => open(`https://wa.me/${intl(b.phone).replace('+', '')}?text=${encodeURIComponent(t('Hello, I found you on PawMatch'))}`)} />
          </View>
          {!!b.link && <Btn title={t('Facebook / website')} icon="open-outline" kind="ghost" style={{ marginTop: 4 }} onPress={() => open(b.link!)} />}
          <Reviews targetId={b.id} />
          <Text style={[T.mut, { fontSize: 12, marginTop: 14 }]}>
            {t('PawMatch does not take payments for this business. Agree on prices directly, and report anything unsafe.')}
          </Text>
        </ScrollView>
      )}
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  hero: { height: 150, borderRadius: 22, backgroundColor: C.hyS, alignItems: 'center', justifyContent: 'center' },
  badge: { borderRadius: 999, paddingHorizontal: 10, paddingVertical: 3 },
  badgeT: { color: '#fff', fontWeight: '800', fontSize: 12 },
  box: { marginTop: 16, padding: 14, borderRadius: 16, backgroundColor: C.soft },
});
