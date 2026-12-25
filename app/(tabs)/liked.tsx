import { useFocusEffect, useRouter } from 'expo-router';
import React, { useCallback, useState } from 'react';
import { Ionicons } from '@expo/vector-icons';
import { FlatList, Pressable, RefreshControl, ScrollView, StyleSheet, Text, View } from 'react-native';
import { t } from '../../src/i18n';
import { SafeAreaView } from 'react-native-safe-area-context';
import * as api from '../../src/lib/api';
import { useSession } from '../../src/Session';
import { C, T } from '../../src/theme';
import type { Pet } from '../../src/types';
import { Btn, Empty, PetPic, TopBar } from '../../src/ui';

export default function Liked() {
  const router = useRouter();
  const { user, pet, profile } = useSession();
  const gold = api.isGold(profile);
  const [list, setList] = useState<Pet[]>([]);
  const [count, setCount] = useState(0);
  const [busy, setBusy] = useState(false);

  const load = useCallback(async () => {
    if (!user || !pet) return;
    setBusy(true);
    try {
      const [n, l] = await Promise.all([api.likedYouCount(pet.id), gold ? api.likedYou(user.uid, pet.id) : Promise.resolve([])]);
      setCount(n); setList(l);
    } catch {} finally { setBusy(false); }
  }, [user?.uid, pet?.id, gold]);
  useFocusEffect(useCallback(() => { load(); }, [load]));

  // Silver: show how many, hide who (the server also hides who).
  if (!gold) {
    const upgrade = () => router.push({ pathname: '/plans', params: { why: 'See who liked your pet' } });
    return (
      <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top']}>
        <TopBar title={t('Liked you')} />
        <ScrollView contentContainerStyle={{ padding: 16, flexGrow: 1 }} refreshControl={<RefreshControl refreshing={busy} onRefresh={load} />}>
          {count === 0 && !busy ? (
            <Empty icon="heart-outline" title={t('No new likes yet')} text={t('Complete your profile with a photo and two prompts, then keep swiping.')} />
          ) : (
            <>
              <Text style={[T.h2, { marginBottom: 4 }]} testID="liked-count">{count} pet{count === 1 ? '' : 's'} liked {pet?.name}</Text>
              <Text style={[T.mut, { fontSize: 15, marginBottom: 14 }]}>{t('Get Gold to see who they are and match instantly.')}</Text>
              <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: 12 }}>
                {Array.from({ length: Math.min(count, 6) }).map((_, i) => (
                  <Pressable key={i} onPress={upgrade} style={[st.tile, st.hidden, { width: '47%' }]}>
                    <Ionicons name="lock-closed" size={30} color={C.ink} />
                  </Pressable>
                ))}
              </View>
              <Btn title={t('See who likes you')} kind="yellow" icon="star" style={{ marginTop: 18 }} onPress={upgrade} />
            </>
          )}
        </ScrollView>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top']}>
      <TopBar title={t('Liked you')} />
      <FlatList
        data={list}
        numColumns={2}
        keyExtractor={(p) => p.id}
        refreshControl={<RefreshControl refreshing={busy} onRefresh={load} />}
        columnWrapperStyle={{ gap: 12 }}
        contentContainerStyle={{ padding: 16, gap: 12, flexGrow: 1 }}
        ListHeaderComponent={list.length ? <Text style={[T.mut, { fontSize: 15, marginBottom: 4 }]}>
          {list.length} pet{list.length > 1 ? 's' : ''} already liked {pet?.name}. Like back to match instantly.</Text> : null}
        ListEmptyComponent={busy ? null : <Empty icon="heart-outline" title={t('No new likes yet')} text={t('Complete your profile with a photo and two prompts, then keep swiping.')} />}
        renderItem={({ item }) => (
          <Pressable style={{ flex: 1 }} onPress={() => router.push({ pathname: '/pet/[id]', params: { id: item.id, decide: '1' } })}>
            <View style={st.tile}>
              <PetPic photo={item.photo} art={item.art} style={StyleSheet.absoluteFillObject} />
              <View style={st.cap}>
                <Text style={{ color: '#fff', fontWeight: '800', fontSize: 17 }}>{item.name}, {item.age}</Text>
                <Text style={{ color: '#fff', fontSize: 13 }}>{item.city || item.breed}</Text>
              </View>
            </View>
          </Pressable>
        )}
      />
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  tile: { aspectRatio: 4 / 5, borderRadius: 18, overflow: 'hidden', backgroundColor: C.soft },
  hidden: { alignItems: 'center', justifyContent: 'center', backgroundColor: C.hyS, borderWidth: 1.5, borderColor: C.hy },
  cap: { position: 'absolute', left: 0, right: 0, bottom: 0, padding: 12, paddingTop: 30, backgroundColor: 'rgba(0,0,0,0.3)' },
});
