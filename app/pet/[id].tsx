import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useEffect, useState } from 'react';
import { ActivityIndicator, Alert, Pressable, ScrollView, StyleSheet, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import * as api from '../../src/lib/api';
import MatchModal from '../../src/MatchModal';
import { ProfileBody } from '../../src/ProfileCard';
import ReportSheet from '../../src/ReportSheet';
import { t } from '../../src/i18n';
import { useSession } from '../../src/Session';
import { C, shadow } from '../../src/theme';
import type { Pet } from '../../src/types';
import { IconBtn } from '../../src/ui';

/** Full profile of another pet. With ?decide=1 it shows Like / Pass (used from "Liked you"). */
export default function PetProfile() {
  const { id, decide } = useLocalSearchParams<{ id: string; decide?: string }>();
  const router = useRouter();
  const { user, pet: mine, profile } = useSession();
  const [pet, setPet] = useState<Pet | null>(null);
  const [match, setMatch] = useState<string | null>(null);
  const [report, setReport] = useState(false);

  useEffect(() => { api.getPet(id).then(setPet); }, [id]);

  async function answer(like: boolean) {
    if (!user || !mine || !pet) return;
    try {
      const m = await api.swipe(user.uid, mine, pet, like);
      if (m) setMatch(m); else router.back();
    } catch (e: any) { Alert.alert(t('Not saved'), e.message); }
  }

  if (!pet) return <ActivityIndicator style={{ flex: 1 }} color={C.ink} />;
  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top']}>
      <View style={st.close}><IconBtn name="close" bg="#fff" onPress={() => router.back()} /></View>
      <ScrollView>
        <ProfileBody pet={pet} me={mine} onReport={() => setReport(true)} bottomSpace={decide ? 120 : 30} />
      </ScrollView>
      {decide && (
        <View style={st.acts}>
          <Pressable style={st.act} onPress={() => answer(false)}><Ionicons name="close" size={32} color={C.ink} /></Pressable>
          <Pressable style={[st.act, { backgroundColor: C.hy }]} onPress={() => answer(true)}><Ionicons name="checkmark" size={34} color={C.ink} /></Pressable>
        </View>
      )}
      <MatchModal mine={match ? mine : null} other={match ? pet : null}
        onClose={() => { setMatch(null); router.back(); }}
        onChat={() => { const m = match!; setMatch(null); router.replace(`/chat/${m}`); }}
        gold={api.isGold(profile)} uid={user?.uid ?? ''} matchId={match ?? ''}
        onGetGold={() => { setMatch(null); router.replace('/plans'); }}
        onSent={() => { const m = match!; setMatch(null); router.replace(`/chat/${m}`); }} />
      {user && <ReportSheet uid={user.uid} petId={report ? pet.id : null} petName={pet.name} onClose={() => setReport(false)}
        onDone={() => { if (mine) api.swipe(user.uid, mine, pet, false).catch(() => {}); router.back(); }} />}
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  close: { position: 'absolute', top: 50, right: 14, zIndex: 5 },
  acts: { position: 'absolute', left: 0, right: 0, bottom: 30, flexDirection: 'row', justifyContent: 'center', gap: 22 },
  act: { width: 64, height: 64, borderRadius: 32, backgroundColor: C.card, alignItems: 'center', justifyContent: 'center', ...shadow },
});
