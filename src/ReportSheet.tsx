import React, { useState } from 'react';
import { Alert, Text } from 'react-native';
import { t } from './i18n';
import { REPORT_REASONS } from './data';
import * as api from './lib/api';
import { T } from './theme';
import { Btn, Chip, Sheet, s } from './ui';
import { View } from 'react-native';

export default function ReportSheet({ uid, petId, petName, onClose, onDone }: {
  uid: string; petId: string | null; petName?: string; onClose: () => void; onDone?: () => void;
}) {
  const [reason, setReason] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  return (
    <Sheet visible={!!petId} onClose={onClose}>
      <Text style={T.h2}>Report {petName}</Text>
      <Text style={[T.mut, { marginVertical: 8 }]}>{t('Reports are private. We hide this profile from you right away.')}</Text>
      <View style={[s.wrap, { marginTop: 8 }]}>
        {REPORT_REASONS.map((r) => <Chip key={r} label={t(r)} on={reason === r} onPress={() => setReason(r)} />)}
      </View>
      <Btn title={t('Send report')} disabled={!reason} loading={busy} style={{ marginTop: 16 }} onPress={async () => {
        if (!petId || !reason) return;
        setBusy(true);
        try { await api.report(uid, petId, reason); onDone?.(); onClose(); Alert.alert(t('Thanks'), t('We received your report.')); }
        catch (e: any) { Alert.alert(t('Could not send'), e.message); }
        finally { setBusy(false); }
      }} />
    </Sheet>
  );
}
