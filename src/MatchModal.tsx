import { Ionicons } from '@expo/vector-icons';
import React, { useEffect, useRef, useState } from 'react';
import { Alert, Animated, Easing, KeyboardAvoidingView, Modal, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { OPENERS } from './data';
import { dirStyle, t } from './i18n';
import * as api from './lib/api';
import { C } from './theme';
import type { Pet } from './types';
import { Btn, PetPic, s } from './ui';

/**
 * "It's a match!" screen. Gold and Premium can write and send the first message right here;
 * Silver sees the box locked with a "Get Gold" button (the server allows the first message for Gold only).
 */
export default function MatchModal({ mine, other, gold, uid, matchId, onSent, onChat, onClose, onGetGold }: {
  mine: Pet | null; other: Pet | null; gold: boolean; uid: string; matchId: string;
  onSent: () => void; onChat: () => void; onClose: () => void; onGetGold: () => void;
}) {
  const visible = !!(mine && other);
  const [text, setText] = useState('');
  const [busy, setBusy] = useState(false);
  const a = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    if (!visible) return;
    setText('');
    a.setValue(0);
    Animated.timing(a, { toValue: 1, duration: 650, easing: Easing.out(Easing.back(1.4)), useNativeDriver: true }).start();
  }, [visible]);

  const left = { transform: [{ translateX: a.interpolate({ inputRange: [0, 1], outputRange: [-300, 0] }) }, { rotate: '-8deg' }] };
  const right = { transform: [{ translateX: a.interpolate({ inputRange: [0, 1], outputRange: [300, 0] }) }, { rotate: '7deg' }] };
  const title = { transform: [{ scale: a.interpolate({ inputRange: [0, 1], outputRange: [0.4, 1] }) }], opacity: a };

  async function send() {
    const msg = text.trim();
    if (!msg || !matchId) return;
    setBusy(true);
    try { await api.sendMessage(matchId, uid, { text: msg }); onSent(); }
    catch (e: any) { Alert.alert(t('Message not sent'), e.message); }
    finally { setBusy(false); }
  }

  return (
    <Modal visible={visible} animationType="fade" onRequestClose={onClose}>
      <SafeAreaView style={st.bg}>
        <KeyboardAvoidingView behavior="padding" style={[{ flex: 1 }, dirStyle()]}>
        {mine && other && (
          <ScrollView contentContainerStyle={{ flexGrow: 1, justifyContent: 'center', padding: 24 }} keyboardShouldPersistTaps="handled">
            <Text style={{ fontWeight: '700', fontSize: 15, color: C.ink }}>{t('{a} and {b} liked each other', { a: mine.name, b: other.name })}</Text>
            <Animated.Text style={[st.title, title]}>{t("It's a match!")}</Animated.Text>
            <View style={st.pair}>
              <Animated.View style={[st.photoWrap, { left: 0 }, left]}><PetPic photo={mine.photo} art={mine.art} style={st.photo} /></Animated.View>
              <Animated.View style={[st.photoWrap, { right: 0, top: 14 }, right]}><PetPic photo={other.photo} art={other.art} style={st.photo} /></Animated.View>
            </View>
            <Text style={{ fontWeight: '800', fontSize: 17, color: C.ink }}>{t('Send the first message')}</Text>
            <Text style={{ color: C.ink, opacity: 0.75, marginTop: 2 }}>{t('This match closes in 24 hours if nobody writes.')}</Text>
            <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ flexGrow: 0, marginVertical: 10 }} keyboardShouldPersistTaps="handled">
              {OPENERS.map((q) => (
                <Pressable key={q} disabled={!gold} onPress={() => setText(t(q))} style={[st.opener, !gold && { opacity: 0.5 }]}>
                  <Text style={{ fontWeight: '600', color: C.ink }}>{t(q)}</Text>
                </Pressable>
              ))}
            </ScrollView>
            {gold ? (
              <View style={[s.row, st.box]}>
                <TextInput value={text} onChangeText={setText} placeholder={t('Say hi to {name}…', { name: other.name })} placeholderTextColor={C.mut}
                  style={st.input} maxLength={500} multiline testID="match-message" />
                <Pressable onPress={send} disabled={!text.trim() || busy} style={[st.send, (!text.trim() || busy) && { opacity: 0.35 }]}
                  accessibilityLabel={t('Send')} testID="match-send">
                  <Ionicons name="send" size={20} color={C.white} />
                </Pressable>
              </View>
            ) : (
              <View style={st.locked} testID="match-locked">
                <View style={s.row}>
                  <Ionicons name="lock-closed" size={18} color={C.ink} />
                  <Text style={{ marginLeft: 8, fontWeight: '700', color: C.ink, flex: 1 }}>{t('Gold members can send the first message')}</Text>
                </View>
                <Btn title={t('Get Gold')} kind="ink" onPress={onGetGold} style={{ marginTop: 10, height: 46 }} />
              </View>
            )}
            <Btn title={t('Open chat')} kind="outline" onPress={onChat} style={{ marginTop: 14, borderColor: C.ink }} />
            <Btn title={t('Keep swiping')} kind="ghost" onPress={onClose} style={{ marginTop: 2 }} />
          </ScrollView>
        )}
        </KeyboardAvoidingView>
      </SafeAreaView>
    </Modal>
  );
}

const st = StyleSheet.create({
  bg: { flex: 1, backgroundColor: C.hy },
  title: { fontSize: 40, fontWeight: '800', color: C.ink, letterSpacing: -1 },
  pair: { height: 210, marginVertical: 18, maxWidth: 340, width: '100%', alignSelf: 'center' },
  photoWrap: { position: 'absolute', top: 0, width: 150, height: 188, borderRadius: 22, borderWidth: 5, borderColor: '#fff', overflow: 'hidden', backgroundColor: '#fff' },
  photo: { width: '100%', height: '100%' },
  opener: { backgroundColor: 'rgba(255,255,255,0.75)', borderRadius: 999, paddingHorizontal: 14, paddingVertical: 10, marginRight: 8 },
  box: { backgroundColor: '#fff', borderRadius: 24, paddingLeft: 16, paddingRight: 6, paddingVertical: 6, alignItems: 'flex-end' },
  input: { flex: 1, fontSize: 16, color: C.ink, maxHeight: 110, paddingVertical: 10 },
  send: { width: 44, height: 44, borderRadius: 22, backgroundColor: C.ink, alignItems: 'center', justifyContent: 'center', marginLeft: 6 },
  locked: { backgroundColor: 'rgba(255,255,255,0.75)', borderRadius: 20, padding: 14 },
});
