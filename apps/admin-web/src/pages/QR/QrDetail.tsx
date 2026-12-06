import { useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  List,
  ListItem,
  ListItemText,
  Stack,
  Typography,
} from '@mui/material';
import ArrowBackIcon from '@mui/icons-material/ArrowBack';
import { QRCodeSVG } from 'qrcode.react';
import {
  AdminQrActionResult,
  AdminQrStats,
  fetchAdminQrStats,
  regenerateAdminQr,
  revokeAdminQr,
} from '../../services/documentQrService';

interface QrDetailProps {
  qrId: string;
  initialStats?: AdminQrStats;
  onBack: () => void;
  onRevoke?: (qrId: string) => Promise<AdminQrActionResult>;
  onRegenerate?: (qrId: string) => Promise<AdminQrActionResult>;
}

export default function QrDetail({
  qrId,
  initialStats,
  onBack,
  onRevoke,
  onRegenerate,
}: QrDetailProps) {
  const [stats, setStats] = useState<AdminQrStats | null>(initialStats ?? null);
  const [loading, setLoading] = useState(!initialStats);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (initialStats) {
      setStats(initialStats);
      setLoading(false);
      return;
    }

    let cancelled = false;
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const res = await fetchAdminQrStats(qrId);
        if (!cancelled) setStats(res);
      } catch {
        if (!cancelled) setError('Unable to load QR scan stats.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [qrId, initialStats]);

  const handleRevoke = async () => {
    if (!stats) return;
    try {
      const res = onRevoke ? await onRevoke(stats.id) : await revokeAdminQr(stats.id);
      setStats({ ...stats, qr_is_active: res.qr_is_active });
    } catch {
      setError('Failed to revoke QR code.');
    }
  };

  const handleRegenerate = async () => {
    if (!stats) return;
    try {
      const res = onRegenerate
        ? await onRegenerate(stats.id)
        : await regenerateAdminQr(stats.id);
      setStats({ ...stats, qr_uid: res.qr_uid, qr_is_active: res.qr_is_active });
    } catch {
      setError('Failed to regenerate QR UID.');
    }
  };

  return (
    <Box>
      <Button startIcon={<ArrowBackIcon />} onClick={onBack} color="inherit" sx={{ mb: 2 }}>
        Back to QR Codes
      </Button>

      {loading && (
        <Box sx={{ display: 'flex', justifyContent: 'center', py: 5 }}>
          <CircularProgress aria-label="Loading QR stats" />
        </Box>
      )}

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} role="alert">
          {error}
        </Alert>
      )}

      {stats && !loading && (
        <Stack spacing={3}>
          <Card>
            <CardContent sx={{ p: 3 }}>
              <Stack direction={{ xs: 'column', sm: 'row' }} spacing={3} alignItems="center">
                <Box
                  sx={{
                    p: 2,
                    bgcolor: '#FFFFFF',
                    borderRadius: 2,
                    display: 'inline-flex',
                  }}
                >
                  <QRCodeSVG
                    value={`https://goldenhr.in/e/${stats.qr_uid}`}
                    size={128}
                    aria-label={`QR Code ${stats.qr_uid}`}
                  />
                </Box>

                <Box sx={{ flex: 1 }}>
                  <Stack direction="row" spacing={1.5} alignItems="center" sx={{ mb: 1 }}>
                    <Typography variant="h2" component="h2">
                      UID: {stats.qr_uid}
                    </Typography>
                    <Chip
                      label={stats.qr_is_active ? 'Active' : 'Revoked'}
                      color={stats.qr_is_active ? 'success' : 'error'}
                      size="small"
                    />
                  </Stack>
                  <Typography variant="body2" sx={{ color: 'text.secondary', mb: 2 }}>
                    Total scans: <strong>{stats.scan_count}</strong> · Last scanned:{' '}
                    {stats.last_scanned_at ? stats.last_scanned_at.slice(0, 19) : 'Never'}
                  </Typography>

                  <Stack direction="row" spacing={1.5}>
                    {stats.qr_is_active && (
                      <Button variant="outlined" color="warning" onClick={handleRevoke}>
                        Revoke QR
                      </Button>
                    )}
                    <Button variant="contained" color="primary" onClick={handleRegenerate}>
                      Regenerate UID
                    </Button>
                  </Stack>
                </Box>
              </Stack>
            </CardContent>
          </Card>

          <Card>
            <CardContent sx={{ p: 3 }}>
              <Typography variant="subtitle1" sx={{ fontWeight: 700, mb: 1 }}>
                Scan History ({stats.locations.length})
              </Typography>
              {stats.locations.length === 0 ? (
                <Typography variant="body2" sx={{ color: 'text.secondary' }}>
                  No responder scans logged yet.
                </Typography>
              ) : (
                <List dense>
                  {stats.locations.map((loc) => (
                    <ListItem key={loc.id} divider>
                      <ListItemText
                        primary={loc.location_area || 'Unknown Location'}
                        secondary={`${loc.responder_name || 'Responder'} · ${loc.responder_hospital || 'Unassigned Hospital'} · ${loc.scanned_at.slice(0, 19)}`}
                      />
                    </ListItem>
                  ))}
                </List>
              )}
            </CardContent>
          </Card>
        </Stack>
      )}
    </Box>
  );
}
