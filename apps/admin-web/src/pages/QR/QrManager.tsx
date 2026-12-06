import { useEffect, useMemo, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  Stack,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  TextField,
  Typography,
} from '@mui/material';
import {
  AdminQrActionResult,
  AdminQrItem,
  fetchAdminQrCodes,
  regenerateAdminQr,
  revokeAdminQr,
} from '../../services/documentQrService';

interface QrManagerProps {
  initialQrCodes?: AdminQrItem[];
  onSelectQr?: (qr: AdminQrItem) => void;
  onRevoke?: (qrId: string) => Promise<AdminQrActionResult>;
  onRegenerate?: (qrId: string) => Promise<AdminQrActionResult>;
}

export default function QrManager({
  initialQrCodes,
  onSelectQr,
  onRevoke,
  onRegenerate,
}: QrManagerProps) {
  const [qrCodes, setQrCodes] = useState<AdminQrItem[]>(initialQrCodes ?? []);
  const [loading, setLoading] = useState(initialQrCodes === undefined);
  const [error, setError] = useState<string | null>(null);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'revoked'>('all');

  useEffect(() => {
    if (initialQrCodes !== undefined) {
      setQrCodes(initialQrCodes);
      setLoading(false);
      return;
    }

    let cancelled = false;
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const res = await fetchAdminQrCodes({ page: 1, page_size: 50 });
        if (!cancelled) setQrCodes(res.items);
      } catch {
        if (!cancelled) setError('Failed to load QR registry.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [initialQrCodes]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return qrCodes.filter((item) => {
      if (statusFilter === 'active' && !item.qr_is_active) return false;
      if (statusFilter === 'revoked' && item.qr_is_active) return false;
      if (!q) return true;
      return (
        item.qr_uid.toLowerCase().includes(q) ||
        (item.owner_name || '').toLowerCase().includes(q) ||
        (item.owner_email || '').toLowerCase().includes(q)
      );
    });
  }, [qrCodes, search, statusFilter]);

  const handleRevoke = async (qrId: string) => {
    try {
      const updated = onRevoke ? await onRevoke(qrId) : await revokeAdminQr(qrId);
      setQrCodes((prev) =>
        prev.map((q) => (q.id === qrId ? { ...q, qr_is_active: updated.qr_is_active } : q)),
      );
    } catch {
      setError('Unable to revoke QR code.');
    }
  };

  const handleRegenerate = async (qrId: string) => {
    try {
      const updated = onRegenerate
        ? await onRegenerate(qrId)
        : await regenerateAdminQr(qrId);
      setQrCodes((prev) =>
        prev.map((q) =>
          q.id === qrId
            ? { ...q, qr_uid: updated.qr_uid, qr_is_active: updated.qr_is_active }
            : q,
        ),
      );
    } catch {
      setError('Unable to regenerate QR UID.');
    }
  };

  return (
    <Box>
      <Typography variant="h2" component="h2" sx={{ mb: 2.5 }}>
        QR Code Management
      </Typography>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} role="alert">
          {error}
        </Alert>
      )}

      <Card>
        <CardContent sx={{ p: 2.5 }}>
          <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2} sx={{ mb: 2.5 }}>
            <TextField
              id="qr-search-input"
              label="Search QR UID or owner"
              size="small"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              sx={{ flex: 1 }}
            />
            <TextField
              id="qr-status-filter"
              select
              label="QR Status"
              size="small"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value as 'all' | 'active' | 'revoked')}
              SelectProps={{ native: true }}
              sx={{ minWidth: 160 }}
            >
              <option value="all">All</option>
              <option value="active">Active</option>
              <option value="revoked">Revoked</option>
            </TextField>
          </Stack>

          {loading ? (
            <Box sx={{ display: 'flex', justifyContent: 'center', py: 5 }}>
              <CircularProgress aria-label="Loading QR registry" />
            </Box>
          ) : (
            <TableContainer>
              <Table size="small" aria-label="QR codes table">
                <TableHead>
                  <TableRow>
                    <TableCell>QR UID</TableCell>
                    <TableCell>Owner</TableCell>
                    <TableCell>Status</TableCell>
                    <TableCell>Scan Count</TableCell>
                    <TableCell>Last Scanned</TableCell>
                    <TableCell align="right">Actions</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {filtered.length === 0 ? (
                    <TableRow>
                      <TableCell colSpan={6} align="center">
                        No QR codes found.
                      </TableCell>
                    </TableRow>
                  ) : (
                    filtered.map((item) => (
                      <TableRow key={item.id}>
                        <TableCell>
                          <code>{item.qr_uid}</code>
                        </TableCell>
                        <TableCell>{item.owner_name || item.owner_email || item.user_id}</TableCell>
                        <TableCell>
                          <Chip
                            label={item.qr_is_active ? 'Active' : 'Revoked'}
                            size="small"
                            color={item.qr_is_active ? 'success' : 'error'}
                          />
                        </TableCell>
                        <TableCell>{item.scan_count}</TableCell>
                        <TableCell>
                          {item.last_scanned_at ? item.last_scanned_at.slice(0, 10) : 'Never'}
                        </TableCell>
                        <TableCell align="right">
                          <Stack direction="row" spacing={1} justifyContent="flex-end">
                            {onSelectQr && (
                              <Button size="small" onClick={() => onSelectQr(item)}>
                                Details
                              </Button>
                            )}
                            {item.qr_is_active && (
                              <Button
                                size="small"
                                variant="outlined"
                                color="warning"
                                onClick={() => handleRevoke(item.id)}
                              >
                                Revoke
                              </Button>
                            )}
                            <Button
                              size="small"
                              variant="outlined"
                              onClick={() => handleRegenerate(item.id)}
                            >
                              Regenerate
                            </Button>
                          </Stack>
                        </TableCell>
                      </TableRow>
                    ))
                  )}
                </TableBody>
              </Table>
            </TableContainer>
          )}
        </CardContent>
      </Card>
    </Box>
  );
}
