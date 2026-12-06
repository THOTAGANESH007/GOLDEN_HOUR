import { FormEvent, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  Checkbox,
  FormControlLabel,
  FormGroup,
  Stack,
  TextField,
  Typography,
} from '@mui/material';
import {
  AdminNotificationLog,
  AdminPushPayload,
  sendAdminPushNotification,
} from '../../services/notificationService';

export interface RecipientOption {
  id: string;
  label: string;
}

interface NotificationComposerProps {
  availableRecipients?: RecipientOption[];
  onSend?: (payload: AdminPushPayload) => Promise<AdminNotificationLog>;
  onSent?: (log: AdminNotificationLog) => void;
}

const CATEGORIES = [
  'system_update',
  'safety_tip',
  'emergency_sos',
  'radar_alert',
  'profile_nudge',
];

export default function NotificationComposer({
  availableRecipients = [],
  onSend,
  onSent,
}: NotificationComposerProps) {
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [category, setCategory] = useState('system_update');
  const [broadcastAll, setBroadcastAll] = useState(false);
  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [manualUserIds, setManualUserIds] = useState('');
  const [sending, setSending] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  const toggleRecipient = (id: string) => {
    setSelectedIds((prev) =>
      prev.includes(id) ? prev.filter((item) => item !== id) : [...prev, id],
    );
  };

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setError(null);
    setSuccessMsg(null);

    const trimmedTitle = title.trim();
    const trimmedBody = body.trim();
    const parsedManual = manualUserIds
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean);
    const mergedTargets = Array.from(new Set([...selectedIds, ...parsedManual]));

    if (!trimmedTitle) {
      setError('Notification title is required.');
      return;
    }
    if (!trimmedBody) {
      setError('Notification message body is required.');
      return;
    }
    if (!broadcastAll && mergedTargets.length === 0) {
      setError('Select at least one recipient or enable Broadcast to All Users.');
      return;
    }

    setSending(true);
    try {
      const payload: AdminPushPayload = {
        title: trimmedTitle,
        body: trimmedBody,
        category,
        target_user_ids: broadcastAll ? [] : mergedTargets,
        broadcast_all: broadcastAll,
      };
      const result = onSend ? await onSend(payload) : await sendAdminPushNotification(payload);
      setSuccessMsg(
        `Notification dispatched (${result.sent_count}/${result.target_count} delivered).`,
      );
      setTitle('');
      setBody('');
      setSelectedIds([]);
      setManualUserIds('');
      onSent?.(result);
    } catch {
      setError('Failed to dispatch notification.');
    } finally {
      setSending(false);
    }
  };

  return (
    <Card>
      <CardContent sx={{ p: 3 }}>
        <Typography variant="h2" component="h2" sx={{ mb: 1 }}>
          Compose Notification
        </Typography>
        <Typography variant="body2" sx={{ color: 'text.secondary', mb: 2.5 }}>
          Send targeted FCM push & in-app alerts (rate limited to 100 notifications/hour per admin).
        </Typography>

        {error && (
          <Alert severity="error" sx={{ mb: 2 }} role="alert">
            {error}
          </Alert>
        )}
        {successMsg && (
          <Alert severity="success" sx={{ mb: 2 }} role="status">
            {successMsg}
          </Alert>
        )}

        <Box component="form" onSubmit={handleSubmit} noValidate>
          <Stack spacing={2.2}>
            <TextField
              id="notif-title-input"
              label="Notification Title"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              fullWidth
              required
            />

            <TextField
              id="notif-body-input"
              label="Message Body"
              value={body}
              onChange={(e) => setBody(e.target.value)}
              multiline
              rows={3}
              fullWidth
              required
            />

            <TextField
              id="notif-category-select"
              select
              label="Category"
              value={category}
              onChange={(e) => setCategory(e.target.value)}
              SelectProps={{ native: true }}
              fullWidth
            >
              {CATEGORIES.map((cat) => (
                <option key={cat} value={cat}>
                  {cat}
                </option>
              ))}
            </TextField>

            <FormControlLabel
              control={
                <Checkbox
                  checked={broadcastAll}
                  onChange={(e) => setBroadcastAll(e.target.checked)}
                />
              }
              label="Broadcast to All Users"
            />

            {!broadcastAll && availableRecipients.length > 0 && (
              <Box>
                <Typography variant="caption" sx={{ color: 'text.secondary', display: 'block', mb: 0.5 }}>
                  Recipients
                </Typography>
                <FormGroup row>
                  {availableRecipients.map((r) => (
                    <FormControlLabel
                      key={r.id}
                      control={
                        <Checkbox
                          checked={selectedIds.includes(r.id)}
                          onChange={() => toggleRecipient(r.id)}
                        />
                      }
                      label={r.label}
                    />
                  ))}
                </FormGroup>
              </Box>
            )}

            {!broadcastAll && availableRecipients.length === 0 && (
              <TextField
                id="notif-manual-ids"
                label="Recipient User IDs (comma-separated)"
                value={manualUserIds}
                onChange={(e) => setManualUserIds(e.target.value)}
                fullWidth
              />
            )}

            <Button type="submit" variant="contained" color="primary" disabled={sending}>
              {sending ? 'Sending...' : 'Send Notification'}
            </Button>
          </Stack>
        </Box>
      </CardContent>
    </Card>
  );
}
