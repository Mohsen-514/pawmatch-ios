import { Ionicons } from '@expo/vector-icons';
import { useLocalSearchParams, useRouter } from 'expo-router';
import React, { useCallback, useEffect, useState } from 'react';
import { Alert, FlatList, KeyboardAvoidingView, Pressable, Text, TextInput, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { EditPostSheet, KindBadge, LikersSheet, postMenu } from '../../src/community-ui';
import { composerRow, PostPhoto } from '../../src/explore-ui';
import { t } from '../../src/i18n';
import * as api from '../../src/lib/api';
import { useSession } from '../../src/Session';
import { C, T } from '../../src/theme';
import { shortTime } from '../../src/time';
import type { Comment, Post } from '../../src/types';
import { Btn, Chip, Field, IconBtn, Sheet, TopBar, s } from '../../src/ui';
import { realText } from '../../src/validate';

/** One community post with its comments. Comments can be liked, answered (one level of replies) and edited
 *  by their writer. The writer can delete a comment, and the post's owner can remove any comment on their post.
 *  FIX: a deleted comment disappears at once (live updates do not report deletes with a filter). */
export default function PostScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const router = useRouter();
  const { user } = useSession();
  const [post, setPost] = useState<Post | null>(null);
  const [list, setList] = useState<Comment[]>([]);
  const [text, setText] = useState('');
  const [busy, setBusy] = useState(false);
  const [replyTo, setReplyTo] = useState<Comment | null>(null);
  const [editC, setEditC] = useState<Comment | null>(null);
  const [editText, setEditText] = useState('');
  const [editPost, setEditPost] = useState<Post | null>(null);
  const [likers, setLikers] = useState<string | null>(null);

  const loadPost = useCallback(() => { api.getPost(id).then(setPost).catch(() => {}); }, [id]);
  useEffect(() => { loadPost(); return api.watchComments(id, setList); }, [id]);

  async function send() {
    const why = realText(text, 1, 500);
    if (why) return Alert.alert(t('Comment not sent'), t(why));
    setBusy(true);
    try { await api.addComment(id, text, replyTo?.id); setText(''); setReplyTo(null); }
    catch (e: any) { Alert.alert(t('Comment not sent'), t(e.message)); }
    finally { setBusy(false); }
  }
  function remove(c: Comment) {
    Alert.alert(t('Delete comment?'), c.parentId ? '' : t('Replies to it will be deleted too.'), [{ text: t('Cancel') }, {
      text: t('Delete'), style: 'destructive', onPress: async () => {
        const before = list;
        setList((l) => l.filter((x) => x.id !== c.id && x.parentId !== c.id)); // instant
        try { await api.deleteComment(c.id); } catch (e: any) { setList(before); Alert.alert(t('Not deleted'), e.message); }
      } }]);
  }
  async function like(c: Comment) {
    if (!user) return;
    const liked = (c.likes ?? []).includes(user.uid);
    setList((l) => l.map((x) => x.id === c.id ? { ...x, likes: liked ? (x.likes ?? []).filter((u) => u !== user.uid) : [...(x.likes ?? []), user.uid] } : x));
    api.toggleCommentLike(c.id, liked).catch(() => {});
  }
  async function saveEdit() {
    if (!editC) return;
    const why = realText(editText, 1, 500);
    if (why) return Alert.alert(t('Not saved'), t(why));
    const c = editC; setEditC(null);
    setList((l) => l.map((x) => x.id === c.id ? { ...x, text: editText.trim(), edited: true } : x));
    api.editComment(c.id, editText).catch((e) => Alert.alert(t('Not saved'), e.message));
  }

  // Top-level comments, each followed by its replies.
  const ordered: (Comment & { depth: number })[] = [];
  list.filter((c) => !c.parentId).forEach((c) => {
    ordered.push({ ...c, depth: 0 });
    list.filter((r) => r.parentId === c.id).forEach((r) => ordered.push({ ...r, depth: 1 }));
  });
  const canDelete = (c: Comment) => c.ownerId === user?.uid || post?.ownerId === user?.uid;
  const liked = !!user && !!post?.likes.includes(user.uid);

  return (
    <SafeAreaView style={{ flex: 1, backgroundColor: C.bg }}>
      <TopBar title={t('Comments')} left={<IconBtn name="chevron-back" onPress={() => router.back()} />}
        right={post?.ownerId === user?.uid ? <IconBtn name="ellipsis-horizontal" onPress={() => postMenu(post!, () => setEditPost(post), () => router.back())} /> : undefined} />
      <KeyboardAvoidingView behavior="padding" style={{ flex: 1 }}>
        <FlatList
          data={ordered}
          keyExtractor={(c) => c.id}
          contentContainerStyle={{ padding: 18, paddingBottom: 20 }}
          ListHeaderComponent={post ? (
            <View style={{ marginBottom: 14, paddingBottom: 14, borderBottomWidth: 1, borderBottomColor: C.line }}>
              <View style={s.row}>
                <View style={{ flex: 1 }}>
                  <Text style={T.h3}>{post.ownerName}</Text>
                  <Text style={[T.mut, { fontSize: 13 }]}>{t('with {pet}', { pet: post.petName })} · {shortTime(post.at)}{post.edited ? ` · ${t('Edited')}` : ''}</Text>
                </View>
                <KindBadge p={post} />
              </View>
              {post.photo && <PostPhoto uri={post.photo} style={{ marginTop: 10, borderRadius: 18 }} />}
              {!!post.text && <Text style={[T.body, { marginTop: 10 }]}>{post.text}</Text>}
              {!!post.details && <Text style={[T.mut, { marginTop: 4 }]}>{post.kind === 'lost' ? t('Last seen: {d}', { d: post.details }) : post.details}</Text>}
              <View style={[s.row, { marginTop: 8 }]}>
                <Chip label={String(post.likes.length)} icon={liked ? 'heart' : 'heart-outline'} on={liked}
                  onPress={() => user && api.toggleLike(post.id, user.uid, liked).then(loadPost)} />
                {post.likes.length > 0 && <Chip label={t('See who liked')} soft onPress={() => setLikers(post.id)} testID="see-likers" />}
              </View>
            </View>
          ) : null}
          ListEmptyComponent={<Text style={[T.mut, { textAlign: 'center', marginTop: 20 }]}>{t('No comments yet. Be the first!')}</Text>}
          renderItem={({ item: c }) => {
            const cl = !!user && (c.likes ?? []).includes(user.uid);
            return (
              <View style={[s.row, { alignItems: 'flex-start', marginBottom: 12, marginStart: c.depth ? 40 : 0 }]} testID="comment">
                <View style={{ width: 34, height: 34, borderRadius: 17, backgroundColor: c.isVet ? C.ok : C.hyS, alignItems: 'center', justifyContent: 'center' }}>
                  {c.isVet ? <Ionicons name="medkit" size={16} color="#fff" /> : <Text style={{ fontWeight: '800' }}>{(c.ownerName || '?')[0].toUpperCase()}</Text>}
                </View>
                <View style={{ flex: 1, marginStart: 10 }}>
                  <View style={{ backgroundColor: c.isVet ? '#E7F6EF' : C.soft, borderRadius: 16, padding: 10, borderWidth: c.isVet ? 1 : 0, borderColor: C.ok }}>
                    <Text style={[T.h3, { fontSize: 14 }]}>{c.ownerName}{c.isVet ? `  ✓ ${t('Verified vet')}` : ''}</Text>
                    <Text style={[T.body, { marginTop: 2 }]}>{c.text}</Text>
                  </View>
                  <View style={[s.row, { gap: 14, marginTop: 4, paddingHorizontal: 6 }]}>
                    <Text style={[T.mut, { fontSize: 12 }]}>{shortTime(c.at)}{c.edited ? ` · ${t('Edited')}` : ''}</Text>
                    <Pressable onPress={() => like(c)} hitSlop={8} style={s.row} testID="comment-like">
                      <Ionicons name={cl ? 'heart' : 'heart-outline'} size={15} color={cl ? C.no : C.mut} />
                      {(c.likes ?? []).length > 0 && <Text style={[T.mut, { fontSize: 12, marginStart: 3 }]}>{(c.likes ?? []).length}</Text>}
                    </Pressable>
                    <Pressable onPress={() => setReplyTo(c)} hitSlop={8} testID="comment-reply"><Text style={[T.mut, { fontSize: 12, fontWeight: '800' }]}>{t('Reply')}</Text></Pressable>
                    {c.ownerId === user?.uid && <Pressable onPress={() => { setEditC(c); setEditText(c.text); }} hitSlop={8} testID="comment-edit"><Text style={[T.mut, { fontSize: 12, fontWeight: '800' }]}>{t('Edit')}</Text></Pressable>}
                    {canDelete(c) && <Pressable onPress={() => remove(c)} hitSlop={8} testID="comment-delete"><Text style={[T.mut, { fontSize: 12, fontWeight: '800' }]}>{t('Delete')}</Text></Pressable>}
                  </View>
                </View>
              </View>
            );
          }}
        />
        {replyTo && (
          <View style={[s.row, { paddingHorizontal: 14, paddingTop: 8 }]}>
            <Text style={[T.mut, { flex: 1 }]}>{t('Replying to {name}', { name: replyTo.ownerName })}</Text>
            <IconBtn name="close" size={18} onPress={() => setReplyTo(null)} />
          </View>
        )}
        <View style={[s.row, { padding: 10, borderTopWidth: 1, borderTopColor: C.line, alignItems: 'flex-end' }, composerRow()]}>
          <TextInput value={text} onChangeText={setText} placeholder={replyTo ? t('Write a reply…') : t('Write a comment…')} placeholderTextColor={C.mut} maxLength={500} multiline
            style={{ flex: 1, backgroundColor: C.soft, borderRadius: 22, paddingHorizontal: 16, paddingVertical: 10, fontSize: 16, color: C.ink, maxHeight: 110 }} testID="comment-input" />
          <Pressable onPress={send} disabled={!text.trim() || busy} accessibilityLabel={t('Send')} testID="comment-send"
            style={{ width: 44, height: 44, borderRadius: 22, backgroundColor: C.ink, alignItems: 'center', justifyContent: 'center', marginHorizontal: 8, opacity: !text.trim() || busy ? 0.35 : 1 }}>
            <Ionicons name="send" size={18} color={C.white} />
          </Pressable>
        </View>
      </KeyboardAvoidingView>

      <Sheet visible={!!editC} onClose={() => setEditC(null)}>
        <Text style={T.h2}>{t('Edit comment')}</Text>
        <Field value={editText} onChangeText={setEditText} multiline maxLength={500} style={{ minHeight: 80, marginTop: 12, textAlignVertical: 'top' }} testID="edit-comment-text" />
        <Btn title={t('Save')} kind="yellow" style={{ marginTop: 14 }} onPress={saveEdit} testID="edit-comment-save" />
      </Sheet>
      <EditPostSheet post={editPost} onClose={() => { setEditPost(null); loadPost(); }} />
      <LikersSheet postId={likers} onClose={() => setLikers(null)} />
    </SafeAreaView>
  );
}
