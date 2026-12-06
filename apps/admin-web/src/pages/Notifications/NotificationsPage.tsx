import { useEffect, useState } from 'react';
import { Stack } from '@mui/material';
import {
  AdminNotificationLog,
  AdminPushPayload,
  fetchAdminNotificationHistory,
} from '../../services/notificationService';
import { fetchUsers } from '../../services/userService';
import NotificationComposer, { RecipientOption } from './NotificationComposer';
import NotificationHistory from './NotificationHistory';

interface NotificationsPageProps {
  initialRecipients?: RecipientOption[];
  initialLogs?: AdminNotificationLog[];
  onSend?: (payload: AdminPushPayload) => Promise<AdminNotificationLog>;
}

export default function NotificationsPage({
  initialRecipients,
  initialLogs,
  onSend,
}: NotificationsPageProps) {
  const [recipients, setRecipients] = useState<RecipientOption[]>(initialRecipients ?? []);
  const [logs, setLogs] = useState<AdminNotificationLog[]>(initialLogs ?? []);

  useEffect(() => {
    if (initialLogs !== undefined) {
      setLogs(initialLogs);
    } else {
      fetchAdminNotificationHistory()
        .then((res) => setLogs(res.items))
        .catch(() => {});
    }
  }, [initialLogs]);

  useEffect(() => {
    if (initialRecipients !== undefined) {
      setRecipients(initialRecipients);
    } else {
      fetchUsers({ page: 1, page_size: 20 })
        .then((res) =>
          setRecipients(
            res.items.map((u) => ({
              id: u.id,
              label: u.full_name || u.email || u.phone || u.id,
            })),
          ),
        )
        .catch(() => {});
    }
  }, [initialRecipients]);

  return (
    <Stack spacing={3}>
      <NotificationComposer
        availableRecipients={recipients}
        onSend={onSend}
        onSent={(created) => setLogs((prev) => [created, ...prev])}
      />
      <NotificationHistory items={logs} />
    </Stack>
  );
}
