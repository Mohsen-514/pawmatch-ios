import React, { useEffect, useState } from 'react';
import { Alert, StyleSheet, Text, View } from 'react-native';
import { t } from './i18n';
import * as api from './lib/api';
import { C, T } from './theme';
import type { Post, PostKind } from './types';
import { Btn, Field, Sheet, s } from './ui';
import { realText } from './validate';

export const KIND_LABEL: Record<PostKind, string> = { moment: 'Moment', question: 'Ask a vet', contest: 'Photo contest', sitter: 'Sitter or walker', adoption: 'Free adoption', lost: 'Lost pet' };
export function KindBadge({ p }: { p: Post }) {
  if (!p.kind || p.kind === 'moment') return null;
  const red = p.kind === 'lost' && !p.resolved;
  const label = p.resolved ? (p.kind === 'lost' ? t('Found') : t('Done')) : t(KIND_LABEL[p.kind]);
  return (
    <View style={[st.kind, red && { backgroundColor: C.no }, p.resolved && { backgroundColor: C.ok }]}>
      <Text style={{ fontWeight: '800', fontSize: 12, color: red || p.resolved ? '#fff' : C.ink }}>{label}</Text>
    </View>
  );
}

/** Edit a post's words (and details); used by the feed and the post page. */
export function EditPostSheet({ post, onClose }: { post: Post | null; onClose: () => void }) {
  const [text, setText] = useState(''); const [details, setDetails] = useState(''); const [busy, setBusy] = useState(false);
  useEffect(() => { setText(post?.text ?? ''); setDetails(post?.details ?? ''); }, [post?.id]);
  if (!post) return null;
  const withDetails = post.kind === 'sitter' || post.kind === 'lost';
  async function save() {
    const why = text.trim() ? realText(text, 1, 1000) : post!.photo ? null : 'Write something first.';
    if (why) return Alert.alert(t('Not saved'), t(why));
    setBusy(true);
    try { await api.editPost(post!.id, text.trim(), withDetails ? details.trim() : undefined); onClose(); }
    catch (e: any) { Alert.alert(t('Not saved'), t(e.message)); } finally { setBusy(false); }
  }
  return (
    <Sheet visible onClose={onClose}>
      <Text style={T.h2}>{t('Edit post')}</Text>
      <Field value={text} onChangeText={setText} multiline maxLength={1000} style={{ minHeight: 90, marginTop: 12, textAlignVertical: 'top' }} testID="edit-post-text" />
      {withDetails && <Field value={details} onChangeText={setDetails} maxLength={300} placeholder={t(post.kind === 'lost' ? 'Last seen where and when?' : 'Dates and area')} style={{ marginTop: 8 }} />}
      <Btn title={busy ? t('Saving…') : t('Save')} kind="yellow" style={{ marginTop: 14 }} disabled={busy} onPress={save} testID="edit-post-save" />
    </Sheet>
  );
}

export function LikersSheet({ postId, onClose }: { postId: string | null; onClose: () => void }) {
  const [names, setNames] = useState<string[] | null>(null);
  useEffect(() => { setNames(null); if (postId) api.postLikers(postId).then(setNames).catch(() => setNames([])); }, [postId]);
  return (
    <Sheet visible={!!postId} onClose={onClose}>
      <Text style={T.h2}>{t('Liked by')}</Text>
      {names === null ? <Text style={[T.mut, { marginTop: 10 }]}>{t('Loading…')}</Text>
        : names.length === 0 ? <Text style={[T.mut, { marginTop: 10 }]}>{t('No likes yet.')}</Text>
        : names.map((n, i) => (
          <View key={i} style={[s.row, { paddingVertical: 10, borderBottomWidth: 1, borderBottomColor: C.line }]}>
            <View style={st.initial}><Text style={{ fontWeight: '800' }}>{(n || '?')[0].toUpperCase()}</Text></View>
            <Text style={[T.body, { marginStart: 10 }]}>{n}</Text>
          </View>
        ))}
    </Sheet>
  );
}

/** Owner menu for a post: edit, mark found / done, delete (with a confirm). */
export function postMenu(p: Post, onEdit: () => void, onDeleted?: () => void) {
  const items: any[] = [{ text: t('Edit'), onPress: onEdit }];
  if (p.kind === 'lost' || p.kind === 'sitter' || p.kind === 'adoption')
    items.push({ text: p.resolved ? t('Mark as open again') : p.kind === 'lost' ? t('Mark as found') : t('Mark as done'),
      onPress: () => api.setPostResolved(p.id, !p.resolved).catch((e) => Alert.alert(t('Not saved'), e.message)) });
  items.push({ text: t('Delete'), style: 'destructive', onPress: () => Alert.alert(t('Delete post?'), t('Its comments will be deleted too.'), [
    { text: t('Cancel') }, { text: t('Delete'), style: 'destructive', onPress: () => api.deletePost(p.id).then(onDeleted).catch((e) => Alert.alert(t('Not deleted'), e.message)) }]) });
  items.push({ text: t('Cancel'), style: 'cancel' });
  Alert.alert(t('Your post'), '', items);
}


const st = StyleSheet.create({
  kind: { backgroundColor: C.hyS, borderRadius: 999, paddingHorizontal: 9, paddingVertical: 3, marginHorizontal: 4 },
  initial: { width: 34, height: 34, borderRadius: 17, backgroundColor: C.hyS, alignItems: 'center', justifyContent: 'center' },
});
