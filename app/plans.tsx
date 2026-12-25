import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useState } from 'react';
import { Alert, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { lang, t } from '../src/i18n';
import { dateText } from '../src/time';
import { SafeAreaView } from 'react-native-safe-area-context';
import * as api from '../src/lib/api';
import { useSession } from '../src/Session';
import { C, T } from '../src/theme';
import type { Payment } from '../src/types';
import { Btn, IconBtn, IconName, Logo, s } from '../src/ui';

// Gold / Premium plans. DEMO PAYMENT: nothing is charged and no card details are asked for.
// The server (demo_purchase) turns the plan on and writes a receipt.

const FEATURES: Record<'gold' | 'premium', [string, IconName][]> = {
  gold: [
    ['Start chats and plan playdates first', 'chatbubble-ellipses-outline'],
    ['See everyone who liked your pet', 'heart-outline'],
    ['Give a match 24 more hours', 'time-outline'],
    ['Share 24-hour stories (coming soon)', 'sparkles-outline'],
  ],
  premium: [
    ['Everything in Gold', 'checkmark-circle-outline'],
    ['Create your own community events (coming soon)', 'calendar-outline'],
    ['Up to 5 pets on one account', 'paw-outline'],
  ],
};
const ICON: Record<(typeof api.PAY_METHODS)[number], IconName> = {
  'Card (demo)': 'card-outline', 'Mobile wallet (demo)': 'phone-portrait-outline', 'Fawry (demo)': 'storefront-outline',
};
const egp = (n: number) => (lang() === 'ar' ? `${n} ج.م` : `EGP ${n.toLocaleString('en-US')}`);

export default function Plans() {
  const router = useRouter();
  const params = useLocalSearchParams<{ why?: string; tier?: string }>();
  const { profile, reload } = useSession();
  const [tier, setTier] = useState<'gold' | 'premium'>(params.tier === 'premium' ? 'premium' : 'gold');
  const [planId, setPlanId] = useState<api.Plan['id']>(params.tier === 'premium' ? 'p1' : 'm1');
  const [method, setMethod] = useState<(typeof api.PAY_METHODS)[number]>('Card (demo)');
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState<Payment | null>(null);
  const plan = api.PLANS.find((p) => p.id === planId)!;

  function pickTier(x: 'gold' | 'premium') { setTier(x); setPlanId(x === 'gold' ? 'm1' : 'p1'); }

  async function pay() {
    setBusy(true);
    try { const r = await api.demoPurchase(planId, method); await reload(); setDone(r); }
    catch (e: any) { Alert.alert(t('Payment not completed'), e.message ?? t('Please try again.')); }
    finally { setBusy(false); }
  }

  if (done) {
    return (
      <SafeAreaView style={{ flex: 1, backgroundColor: C.hy }}>
        <View style={{ flex: 1, justifyContent: 'center', padding: 28 }}>
          <Ionicons name="checkmark-circle" size={64} color={C.ink} />
          <Text style={[T.h1, { marginTop: 14 }]}>{tier === 'gold' ? t("You're Gold!") : t("You're Premium!")}</Text>
          <Text style={[T.body, { marginTop: 8 }]}>{t(done.title)} · {egp(done.total)}</Text>
          <Text style={[T.mut, { color: C.ink, marginTop: 4 }]}>{t('Receipt {id}', { id: done.id })} · {t(done.method)}</Text>
          <Text style={[T.mut, { color: C.ink, marginTop: 12 }]}>{t('Demo payment: no money was charged.')}</Text>
          <Btn title={t('Continue')} style={{ marginTop: 28 }} onPress={() => router.back()} />
        </View>
      </SafeAreaView>
    );
  }

  const current = profile && profile.tier !== 'silver' && profile.tierUntil
    ? t('You have {plan} until {date}', { plan: profile.tier === 'gold' ? t('Gold') : t('Premium'), date: dateText(profile.tierUntil) }) : null;

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top', 'bottom']}>
      <ScrollView contentContainerStyle={{ paddingBottom: 30 }}>
        <View style={st.hero}>
          <View style={[s.row, { justifyContent: 'space-between' }]}>
            <Logo />
            <IconBtn name="close" onPress={() => router.back()} />
          </View>
          <Text style={[T.h1, { marginTop: 14 }]}>{params.why ? t(params.why) : t('Find the right friends faster')}</Text>
          {current && <Text style={[T.mut, { color: C.ink, marginTop: 6 }]}>{current}</Text>}
        </View>

        <View style={{ padding: 18 }}>
          <View style={st.seg}>
            {(['gold', 'premium'] as const).map((x) => (
              <Pressable key={x} onPress={() => pickTier(x)} style={[st.segBtn, tier === x && st.segOn]}>
                <Text style={{ fontWeight: '800', color: C.ink }}>{x === 'gold' ? t('Gold') : t('Premium')}</Text>
              </Pressable>
            ))}
          </View>

          {FEATURES[tier].map(([f, ic]) => (
            <View key={f} style={[s.row, { paddingVertical: 8 }]}>
              <Ionicons name={ic} size={22} color={C.ink} />
              <Text style={[T.body, { marginLeft: 12, flex: 1, fontWeight: '600' }]}>{t(f)}</Text>
            </View>
          ))}

          <View style={[s.row, { gap: 10, marginTop: 14 }]}>
            {api.PLANS.filter((p) => p.tier === tier).map((p) => (
              <Pressable key={p.id} onPress={() => setPlanId(p.id)} style={[st.plan, planId === p.id && st.planOn]}>
                <Text style={T.h3}>{t(p.label)}</Text>
                <Text style={[T.h2, { marginTop: 4 }]}>{egp(p.price)}</Text>
                {p.save ? <Text style={{ color: C.ok, fontWeight: '700', marginTop: 2 }}>{t(p.save)}</Text> : <Text> </Text>}
              </Pressable>
            ))}
          </View>

          <Text style={T.sec}>{t('PAY WITH')}</Text>
          {api.PAY_METHODS.map((m) => (
            <Pressable key={m} onPress={() => setMethod(m)} style={[s.row, st.method, method === m && st.planOn]}>
              <Ionicons name={ICON[m]} size={22} color={C.ink} />
              <Text style={[T.h3, { marginLeft: 12, flex: 1 }]}>{t(m.replace(' (demo)', ''))}</Text>
              <Ionicons name={method === m ? 'radio-button-on' : 'radio-button-off'} size={22} color={C.ink} />
            </Pressable>
          ))}

          <View style={st.demo}>
            <Ionicons name="information-circle-outline" size={20} color={C.ink} />
            <Text style={[T.mut, { color: C.ink, marginLeft: 8, flex: 1 }]}>
              {t('Early Access demo payment: no money is charged and no card details are needed.')}
            </Text>
          </View>

          <Btn title={t('Pay {price} (demo)', { price: egp(plan.price) })} kind="yellow" loading={busy} onPress={pay} style={{ marginTop: 16 }} />
          <Text style={[T.mut, { textAlign: 'center', marginTop: 10, fontSize: 12 }]}>
            {t('{n} days of {plan}. Not renewed automatically.', { n: plan.days, plan: tier === 'gold' ? t('Gold') : t('Premium') })}
          </Text>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  hero: { backgroundColor: C.hy, padding: 18, paddingBottom: 24, borderBottomLeftRadius: 28, borderBottomRightRadius: 28 },
  seg: { flexDirection: 'row', backgroundColor: C.soft, borderRadius: 999, padding: 4, marginBottom: 10 },
  segBtn: { flex: 1, alignItems: 'center', paddingVertical: 10, borderRadius: 999 },
  segOn: { backgroundColor: C.white },
  plan: { flex: 1, borderWidth: 1.5, borderColor: C.line, borderRadius: 18, padding: 14 },
  planOn: { borderColor: C.ink, backgroundColor: C.hyS },
  method: { borderWidth: 1.5, borderColor: C.line, borderRadius: 16, padding: 14, marginBottom: 8 },
  demo: { flexDirection: 'row', alignItems: 'flex-start', backgroundColor: C.hyS, borderRadius: 14, padding: 12, marginTop: 8 },
});
