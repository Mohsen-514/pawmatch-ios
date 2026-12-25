import { useRouter } from 'expo-router';
import React from 'react';
import { Alert, Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { t } from '../../src/i18n';
import { SafeAreaView } from 'react-native-safe-area-context';
import Svg, { Circle } from 'react-native-svg';
import * as api from '../../src/lib/api';
import { useSession } from '../../src/Session';
import { C, T } from '../../src/theme';
import { shortTime } from '../../src/time';
import type { Match } from '../../src/types';
import { usePets } from '../../src/usePets';
import { Btn, Empty, PetPic, TopBar, s } from '../../src/ui';

const DAY = 864e5;

const msLeft = (m: Match) => (m.expiresAt == null ? DAY : Math.max(0, m.expiresAt - Date.now()));

function Ring({ m }: { m: Match }) {
  const left = Math.min(1, msLeft(m) / DAY), c = 2 * Math.PI * 36;
  return (
    <Svg viewBox="0 0 80 80" style={StyleSheet.absoluteFillObject}>
      <Circle cx={40} cy={40} r={36} fill="none" stroke={C.line} strokeWidth={4} />
      <Circle cx={40} cy={40} r={36} fill="none" stroke={C.hy} strokeWidth={4} strokeLinecap="round"
        strokeDasharray={`${c}`} strokeDashoffset={c * (1 - left)} transform="rotate(-90 40 40)" />
    </Svg>
  );
}

export default function Chats() {
  const router = useRouter();
  const { user, matches, profile } = useSession();
  const gold = api.isGold(profile);
  const [extending, setExtending] = React.useState<string | null>(null);
  async function extend(id: string) {
    if (!gold) { router.push({ pathname: '/plans', params: { why: 'Give your matches 24 more hours' } }); return; }
    setExtending(id);
    try { await api.extendMatch(id); } catch (e: any) { Alert.alert(t('Not extended'), e.message); } finally { setExtending(null); }
  }
  const uid = user?.uid ?? '';
  const other = (m: Match) => (m.ownerIds[0] === uid ? m.petIds[1] : m.petIds[0]);
  const pets = usePets(matches.map(other));
  const queue = matches.filter((m) => !m.lastSender);
  const convos = matches.filter((m) => m.lastSender);
  const open = (id: string) => router.push(`/chat/${id}`);

  if (!matches.length) {
    return (
      <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top']}>
        <TopBar title={t('Chats')} />
        <Empty icon="chatbubbles-outline" title={t('No matches yet')} text={t('Pets who already like you are waiting in Liked you.')}>
          <Btn title={t('See who liked you')} kind="yellow" onPress={() => router.push('/liked')} style={{ paddingHorizontal: 28 }} />
        </Empty>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top']}>
      <TopBar title={t('Chats')} />
      <ScrollView contentContainerStyle={{ paddingHorizontal: 18, paddingBottom: 30 }}>
        {queue.length > 0 && <>
          <Text style={[T.sec, { marginTop: 4 }]}>Match queue · {queue.length}</Text>
          <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ marginHorizontal: -18 }} contentContainerStyle={{ paddingHorizontal: 14 }}>
            {queue.map((m) => {
              const p = pets[other(m)];
              const hours = Math.max(1, Math.ceil(msLeft(m) / 36e5));
              const soon = hours <= 6 && !m.extended;
              return (
                <Pressable key={m.id} onPress={() => open(m.id)} style={{ alignItems: 'center', marginHorizontal: 6, width: 84 }}>
                  <View style={{ width: 80, height: 80, alignItems: 'center', justifyContent: 'center' }}>
                    <PetPic photo={p?.photo} art={p?.art} style={{ width: 66, height: 66, borderRadius: 33 }} />
                    <Ring m={m} />
                  </View>
                  <Text style={[T.h3, { fontSize: 13 }]} numberOfLines={1}>{p?.name ?? ' '}</Text>
                  <Text style={[T.mut, { fontSize: 12 }]}>{hours < 24 ? t('{n}h left', { n: hours }) : t('Say hi')}</Text>
                  {soon && (
                    <Pressable onPress={() => extend(m.id)} disabled={extending === m.id} style={st.extend}>
                      <Text style={{ fontSize: 11, fontWeight: '800', color: C.ink }}>{extending === m.id ? '…' : '+24h'}</Text>
                    </Pressable>
                  )}
                </Pressable>
              );
            })}
          </ScrollView>
        </>}

        <Text style={T.sec}>{t('Conversations')}</Text>
        {convos.length === 0 && <Text style={T.mut}>{t('Start a chat from your match queue.')}</Text>}
        {convos.map((m) => {
          const p = pets[other(m)];
          const unread = api.isUnread(m, uid);
          const yourMove = m.lastSender !== uid;
          return (
            <Pressable key={m.id} onPress={() => open(m.id)} style={({ pressed }) => [s.row, { paddingVertical: 10, opacity: pressed ? 0.6 : 1 }]}>
              <PetPic photo={p?.photo} art={p?.art} style={{ width: 58, height: 58, borderRadius: 29 }} />
              <View style={{ flex: 1, marginLeft: 12 }}>
                <View style={[s.row, { justifyContent: 'space-between' }]}>
                  <Text style={T.h3}>{p?.name ?? ' '}</Text>
                  <Text style={[T.mut, { fontSize: 13 }]}>{shortTime(m.lastAt)}</Text>
                </View>
                <View style={[s.row, { justifyContent: 'space-between', marginTop: 2 }]}>
                  <Text numberOfLines={1} style={[{ flex: 1, fontSize: 15 }, unread ? { fontWeight: '700', color: C.ink } : { color: C.mut }]}>{m.lastText}</Text>
                  {yourMove && <View style={st.move}><Text style={{ fontSize: 12, fontWeight: '800', color: C.ink }}>{t('Your move')}</Text></View>}
                </View>
              </View>
            </Pressable>
          );
        })}
      </ScrollView>
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  extend: { marginTop: 4, backgroundColor: C.hy, borderRadius: 999, paddingHorizontal: 8, paddingVertical: 2 },
  move: { backgroundColor: C.hy, paddingHorizontal: 9, paddingVertical: 2, borderRadius: 999, marginLeft: 8 },
});
