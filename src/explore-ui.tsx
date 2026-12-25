import { Ionicons } from '@expo/vector-icons';
import React, { useCallback, useEffect, useState } from 'react';
import { Alert, Image, Pressable, StyleProp, Text, View, ViewStyle } from 'react-native';
import { isRtl, t } from './i18n';
import * as api from './lib/api';
import { pickPhoto } from './lib/image';
import { useSession } from './Session';
import { C, T } from './theme';
import { shortTime } from './time';
import { Btn, Chip, Field, Sheet, s } from './ui';

/** In Arabic, the send button sits on the right of the text box (Mohsen, 19 Dec). */
export const composerRow = () => ({ flexDirection: (isRtl() ? 'row-reverse' : 'row') as 'row' | 'row-reverse' });

/**
 * FIX (black post photo): an <Image> with width "100%" and aspectRatio sometimes drew as a black box on
 * Android. The photo now fills a sized box (like pet photos, which always worked), with a light background.
 */
export function PostPhoto({ uri, style }: { uri: string; style?: StyleProp<ViewStyle> }) {
  const [failed, setFailed] = useState(false);
  return (
    <View style={[{ width: '100%', aspectRatio: 1, borderRadius: 20, overflow: 'hidden', backgroundColor: C.soft }, style]}>
      {failed ? (
        <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center' }}><Ionicons name="image-outline" size={40} color={C.mut} /></View>
      ) : (
        <Image source={{ uri }} resizeMode="cover" onError={() => setFailed(true)}
          style={{ position: 'absolute', top: 0, left: 0, right: 0, bottom: 0 }} />
      )}
    </View>
  );
}

export const Stars = ({ n, size = 14 }: { n: number; size?: number }) => (
  <View style={s.row}>{[1, 2, 3, 4, 5].map((i) => <Ionicons key={i} name={i <= n ? 'star' : 'star-outline'} size={size} color={C.hyD} />)}</View>
);

/** Reviews with an optional pet photo. "Booked here" shows when the reviewer had a booking with this provider. */
export function Reviews({ targetId, canBook }: { targetId: string; canBook?: boolean }) {
  const { user } = useSession();
  const [list, setList] = useState<api.Review[]>([]);
  const [open, setOpen] = useState(false);
  const [rating, setRating] = useState(5);
  const [text, setText] = useState('');
  const [photo, setPhoto] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const load = useCallback(() => { api.reviews(targetId).then(setList).catch(() => {}); }, [targetId]);
  useEffect(load, [load]);
  const mine = list.find((r) => r.ownerId === user?.uid);
  const avg = list.length ? list.reduce((a, r) => a + r.rating, 0) / list.length : 0;

  async function send() {
    setBusy(true);
    try { await api.addReview(targetId, rating, text, photo); setOpen(false); setText(''); setPhoto(null); load(); }
    catch (e: any) { Alert.alert(t('Review not sent'), t(e.message)); }
    finally { setBusy(false); }
  }
  return (
    <View style={{ marginTop: 22 }}>
      <View style={[s.row, { justifyContent: 'space-between' }]}>
        <Text style={T.h2}>{t('Reviews')}</Text>
        {list.length > 0 && <View style={s.row}><Stars n={Math.round(avg)} /><Text style={[T.mut, { marginLeft: 6 }]}>{avg.toFixed(1)} · {list.length}</Text></View>}
      </View>
      {list.length === 0 && <Text style={[T.mut, { marginTop: 6 }]}>{t('No reviews yet.')}</Text>}
      {list.map((r) => (
        <View key={r.id} style={{ paddingVertical: 12, borderBottomWidth: 1, borderBottomColor: C.line }}>
          <View style={[s.row, { justifyContent: 'space-between' }]}>
            <Text style={T.h3}>{r.ownerName || t('PawMatch user')}</Text>
            <Stars n={r.rating} />
          </View>
          <View style={[s.row, { gap: 6, marginTop: 2 }]}>
            {r.booked && <Text style={{ color: C.ok, fontWeight: '800', fontSize: 12 }}>✓ {t('Booked here')}</Text>}
            <Text style={[T.mut, { fontSize: 12 }]}>{shortTime(r.at)}</Text>
          </View>
          {!!r.text && <Text style={[T.body, { marginTop: 4 }]}>{r.text}</Text>}
          {r.photo && <PostPhoto uri={r.photo} style={{ width: 140, borderRadius: 14, marginTop: 8 }} />}
          {r.ownerId === user?.uid && <Pressable onPress={() => Alert.alert(t('Delete your review?'), '', [{ text: t('Cancel') },
            { text: t('Delete'), style: 'destructive', onPress: () => api.deleteReview(r.id).then(load).catch(() => {}) }])}>
            <Text style={[T.mut, { marginTop: 6, fontWeight: '700' }]}>{t('Delete')}</Text></Pressable>}
        </View>
      ))}
      {!mine && <Btn title={t('Write a review')} icon="create-outline" kind="outline" style={{ marginTop: 12 }} onPress={() => setOpen(true)} />}
      {canBook && !mine && <Text style={[T.mut, { fontSize: 12, marginTop: 6 }]}>{t('Reviews after a booking get the "Booked here" mark.')}</Text>}

      <Sheet visible={open} onClose={() => setOpen(false)}>
        <Text style={T.h2}>{t('Your review')}</Text>
        <View style={[s.row, { gap: 6, marginVertical: 14 }]}>
          {[1, 2, 3, 4, 5].map((i) => <Pressable key={i} onPress={() => setRating(i)} hitSlop={6}><Ionicons name={i <= rating ? 'star' : 'star-outline'} size={32} color={C.hyD} /></Pressable>)}
        </View>
        <Field value={text} onChangeText={setText} placeholder={t('How was it for your pet?')} multiline maxLength={500} style={{ minHeight: 90, textAlignVertical: 'top' }} />
        <View style={[s.row, { marginTop: 10, gap: 10 }]}>
          <Chip label={photo ? t('Change photo') : t('Add a photo of your pet')} icon="image-outline" onPress={async () => { const p = await pickPhoto([1, 1]); if (p) setPhoto(p); }} />
          {photo && <Image source={{ uri: photo }} style={{ width: 54, height: 54, borderRadius: 10 }} />}
        </View>
        <Btn title={busy ? t('Sending…') : t('Post review')} kind="yellow" style={{ marginTop: 16 }} disabled={busy} onPress={send} />
      </Sheet>
    </View>
  );
}
