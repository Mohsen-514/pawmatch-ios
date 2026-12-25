import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useEffect, useRef, useState } from 'react';
import {
  ActivityIndicator, Alert, FlatList, Image, KeyboardAvoidingView, Platform, Pressable, StyleSheet, Text, TextInput, View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { OPENERS } from '../../src/data';
import * as api from '../../src/lib/api';
import { pickPhoto } from '../../src/lib/image';
import ReportSheet from '../../src/ReportSheet';
import { t } from '../../src/i18n';
import { composerRow } from '../../src/explore-ui';
import { useSession } from '../../src/Session';
import { C, T } from '../../src/theme';
import { clock } from '../../src/time';
import type { Message } from '../../src/types';
import { usePets } from '../../src/usePets';
import { Chip, IconBtn, PetPic, Sheet, Btn, s } from '../../src/ui';

export default function ChatRoom() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const { user, matches, profile } = useSession();
  const uid = user?.uid ?? '';
  const match = matches.find((m) => m.id === id);
  const otherId = match ? (match.ownerIds[0] === uid ? match.petIds[1] : match.petIds[0]) : '';
  const otherOwner = match ? (match.ownerIds[0] === uid ? match.ownerIds[1] : match.ownerIds[0]) : '';
  const pet = usePets(otherId ? [otherId] : [])[otherId];
  const [msgs, setMsgs] = useState<Message[] | null>(null);
  const [text, setText] = useState('');
  const [sending, setSending] = useState(false);
  const [menu, setMenu] = useState(false);
  const [report, setReport] = useState(false);
  const list = useRef<FlatList<Message>>(null);

  useEffect(() => (id ? api.watchMessages(id, setMsgs) : undefined), [id]);
  useEffect(() => { if (id && uid && match && api.isUnread(match, uid)) api.markRead(id, uid).catch(() => {}); }, [match?.lastAt]);

  async function send(payload: { text?: string; image?: string }) {
    setSending(true);
    try { await api.sendMessage(id, uid, payload); }
    catch (e: any) { Alert.alert(t('Not sent'), e.message); if (payload.text) setText(payload.text); }
    finally { setSending(false); }
  }
  const seenAt = match?.readAt?.[otherOwner] ?? 0;
  const lastMine = msgs ? [...msgs].reverse().find((m) => m.senderId === uid) : undefined;

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }} edges={['top', 'bottom']}>
      <View style={[s.row, st.head]}>
        <IconBtn name="chevron-back" onPress={() => router.back()} />
        <Pressable style={[s.row, { flex: 1 }]} onPress={() => pet && router.push({ pathname: '/pet/[id]', params: { id: pet.id } })}>
          <PetPic photo={pet?.photo} art={pet?.art} style={{ width: 42, height: 42, borderRadius: 21 }} />
          <View style={{ marginLeft: 10 }}>
            <Text style={T.h3}>{pet?.name ?? ''}</Text>
            <Text style={[T.mut, { fontSize: 13 }]}>{pet ? `${pet.ownerName}${pet.city ? ' · ' + pet.city : ''}` : ''}</Text>
          </View>
        </Pressable>
        <IconBtn name="ellipsis-horizontal" onPress={() => setMenu(true)} />
      </View>

      {/* FIX: Android draws edge-to-edge (Expo 54), so the keyboard covered the message box and Send. Pad on both. */}
      <KeyboardAvoidingView style={{ flex: 1 }} behavior="padding">
        {!msgs ? <ActivityIndicator style={{ flex: 1 }} color={C.ink} /> : msgs.length === 0 ? (
          <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', padding: 24 }}>
            <PetPic photo={pet?.photo} art={pet?.art} style={{ width: 110, height: 110, borderRadius: 55, marginBottom: 14 }} />
            <Text style={T.h2}>{t('Make the first move')}</Text>
            <Text style={[T.mut, { marginTop: 6, marginBottom: 14 }]}>{t('Pick an opener or write your own.')}</Text>
            <View style={[s.wrap, { justifyContent: 'center' }]}>{OPENERS.map((q) => <Chip key={q} label={t(q)} onPress={() => send({ text: t(q) })} />)}</View>
          </View>
        ) : (
          <FlatList
            ref={list}
            data={msgs}
            keyExtractor={(m) => m.id}
            contentContainerStyle={{ padding: 16 }}
            onContentSizeChange={() => list.current?.scrollToEnd({ animated: false })}
            renderItem={({ item }) => {
              const mine = item.senderId === uid;
              return (
                <View style={{ alignItems: mine ? 'flex-end' : 'flex-start', marginBottom: 6 }}>
                  <View style={[st.bubble, mine ? st.mine : st.theirs, !!item.image && { padding: 4 }]}>
                    {!!item.image && <Image source={{ uri: item.image }} style={st.img} />}
                    {!!item.text && <Text style={{ fontSize: 16, color: C.ink }}>{item.text}</Text>}
                  </View>
                  <Text style={[T.mut, { fontSize: 12, marginTop: 2, marginHorizontal: 6 }]}>
                    {clock(item.at)}{mine && item.id === lastMine?.id && seenAt >= item.at ? ` · ${t('Seen')}` : ''}
                  </Text>
                </View>
              );
            }}
          />
        )}
        {msgs && msgs.length === 0 && !api.isGold(profile) ? (
          // Bumble-style: the first message needs Gold. The other owner can still write first.
          <View style={st.locked} testID="gold-to-start">
            <Text style={T.h3}>{t('Only Gold members can start the chat')}</Text>
            <Text style={[T.mut, { marginTop: 4 }]}>{t('{owner} can write first, or get Gold to say hi now.', { owner: pet?.ownerName || t('The owner') })}</Text>
            <Btn title={t('Get Gold')} kind="yellow" icon="star" style={{ marginTop: 12 }}
              onPress={() => router.push({ pathname: '/plans', params: { why: 'Start the chat and plan a playdate' } })} />
          </View>
        ) : (
        <View style={[s.row, st.composer, composerRow()]}>
          <IconBtn name="image-outline" bg={C.soft} onPress={async () => { const img = await pickPhoto(null); if (img) send({ image: img }); }} />
          <TextInput value={text} onChangeText={setText} placeholder={t('Send a message')} placeholderTextColor={C.mut} style={st.input} multiline maxLength={1000} />
          <Pressable testID="send-button" accessibilityLabel={t('Send')} disabled={!text.trim() || sending} onPress={() => { const msg = text.trim(); setText(''); send({ text: msg }); }}
            style={[st.send, (!text.trim() || sending) && { opacity: 0.35 }]}>
            {sending ? <ActivityIndicator color="#fff" /> : <Text style={{ color: '#fff', fontWeight: '800' }}>{t('Send')}</Text>}
          </Pressable>
        </View>
        )}
      </KeyboardAvoidingView>

      <Sheet visible={menu} onClose={() => setMenu(false)}>
        <Btn title={t('View {name}', { name: pet?.name ?? '' })} kind="outline" onPress={() => { setMenu(false); pet && router.push({ pathname: '/pet/[id]', params: { id: pet.id } }); }} />
        <Btn title={t('Unmatch')} kind="outline" style={{ marginTop: 10 }} onPress={() => Alert.alert(t('Unmatch?'), t('This chat will disappear for both of you.'), [
          { text: t('Cancel') },
          { text: t('Unmatch'), style: 'destructive', onPress: async () => { setMenu(false); await api.unmatch(id).catch(() => {}); router.back(); } },
        ])} />
        <Btn title={t('Report')} kind="ghost" style={{ marginTop: 6 }} onPress={() => { setMenu(false); setReport(true); }} />
      </Sheet>
      {user && <ReportSheet uid={uid} petId={report && pet ? pet.id : null} petName={pet?.name} onClose={() => setReport(false)} onDone={() => { api.unmatch(id).catch(() => {}); router.back(); }} />}
    </SafeAreaView>
  );
}

const st = StyleSheet.create({
  locked: { margin: 12, padding: 16, borderRadius: 18, backgroundColor: C.hyS, borderWidth: 1.5, borderColor: C.hy },
  head: { paddingHorizontal: 6, paddingVertical: 6, borderBottomWidth: 1, borderBottomColor: C.line },
  bubble: { maxWidth: '78%', paddingHorizontal: 15, paddingVertical: 10, borderRadius: 22 },
  mine: { backgroundColor: C.hy, borderBottomRightRadius: 6 },
  theirs: { backgroundColor: C.soft, borderBottomLeftRadius: 6 },
  img: { width: 210, height: 260, borderRadius: 18 },
  composer: { padding: 10, borderTopWidth: 1, borderTopColor: C.line, gap: 8 },
  input: { flex: 1, maxHeight: 120, borderWidth: 1.5, borderColor: C.line, borderRadius: 24, paddingHorizontal: 16, paddingTop: 11, paddingBottom: 11, fontSize: 16, color: C.ink },
  send: { height: 44, paddingHorizontal: 18, borderRadius: 22, backgroundColor: C.ink, alignItems: 'center', justifyContent: 'center' },
});
