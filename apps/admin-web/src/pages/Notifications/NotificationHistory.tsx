import { useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Typography,
} from '@mui/material';
import {
  AdminNotificationLog,
  fetchAdminNotificationHistory,
} from '../../services/notificationService';

interface NotificationHistoryProps {
  items?: AdminNotificationLog[];
}

export default function NotificationHistory({ items }: NotificationHistoryProps) {
  const [logs, setLogs] = useState<AdminNotificationLog[]>(items ?? []);
  const [loading, setLoading] = useState(items === undefined);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (items !== undefined) {
      setLogs(items);
      setLoading(false);
      return;
    }

    let cancelled = false;
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const res = await fetchAdminNotificationHistory();
        if (!cancelled) setLogs(res.items);
      } catch {
        if (!cancelled) setError('Failed to fetch notification history.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [items]);

  return (
    <Card>
      <CardContent sx={{ p: 3 }}>
        <Typography variant="h2" component="h2" sx={{ mb: 2 }}>
          Delivery History
        </Typography>

        {error && (
          <Alert severity="error" sx={{ mb: 2 }} role="alert">
            {error}
          </Alert>
        )}

        {loading ? (
          <Box sx={{ display: 'flex', justifyContent: 'center', py: 4 }}>
            <CircularProgress aria-label="Loading notification history" />
          </Box>
        ) : (
          <TableContainer>
            <Table size="small" aria-label="Notification delivery log">
              <TableHead>
                <TableRow>
                  <TableCell>Title</TableCell>
                  <TableCell>Category</TableCell>
                  <TableCell>Targets</TableCell>
                  <TableCell>Delivered / Failed</TableCell>
                  <TableCell>Status</TableCell>
                  <TableCell>Sent At</TableCell>
                </TableRow>
              </TableHead>
              <TableBody>
                {logs.length === 0 ? (
                  <TableRow>
                    <TableCell colSpan={6} align="center">
                      No notifications dispatched yet.
                    </TableCell>
                  </TableRow>
                ) : (
                  logs.map((item) => (
                    <TableRow key={item.id}>
                      <TableCell>{item.title}</TableCell>
                      <TableCell>
                        <Chip label={item.category} size="small" variant="outlined" />
                      </TableCell>
                      <TableCell>
                        {item.broadcast_all ? 'All Users' : `${item.target_count} user(s)`}
                      </TableCell>
                      <TableCell>{`${item.sent_count} / ${item.failed_count}`}</TableCell>
                      <TableCell>
                        <Chip
                          label={item.delivery_status}
                          size="small"
                          color={
                            item.delivery_status === 'sent'
                              ? 'success'
                              : item.delivery_status === 'partial'
                                ? 'warning'
                                : 'error'
                          }
                        />
                      </TableCell>
                      <TableCell>{item.created_at.slice(0, 19).replace('T', ' ')}</TableCell>
                    </TableRow>
                  ))
                )}
              </TableBody>
            </Table>
          </TableContainer>
        )}
      </CardContent>
    </Card>
  );
}
