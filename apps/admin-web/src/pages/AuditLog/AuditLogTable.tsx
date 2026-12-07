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
import DownloadIcon from '@mui/icons-material/Download';
import {
  AdminAuditItem,
  AdminAuditListResponse,
  AuditFilterParams,
  downloadAuditLogsCsv,
  fetchAdminAuditLogs,
} from '../../services/auditService';

interface AuditLogTableProps {
  initialLogs?: AdminAuditItem[];
  onFetchLogs?: (params: AuditFilterParams) => Promise<AdminAuditListResponse>;
  onExportCsv?: (params: AuditFilterParams) => Promise<void>;
}

const ACTION_OPTIONS = [
  'ALL',
  'auth.login',
  'auth.logout',
  'user.update',
  'user.soft_delete',
  'document.delete',
  'qr.revoke',
  'qr.regenerate',
  'notification.push',
  'setting.update',
  'tenant.create',
  'tenant.update',
  'forum.post_delete',
];

export default function AuditLogTable({
  initialLogs,
  onFetchLogs,
  onExportCsv,
}: AuditLogTableProps) {
  const [logs, setLogs] = useState<AdminAuditItem[]>(initialLogs ?? []);
  const [loading, setLoading] = useState(initialLogs === undefined && !onFetchLogs);
  const [exporting, setExporting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [startDate, setStartDate] = useState('');
  const [endDate, setEndDate] = useState('');
  const [actionFilter, setActionFilter] = useState('ALL');
  const [userFilter, setUserFilter] = useState('');

  useEffect(() => {
    if (initialLogs !== undefined && !onFetchLogs) {
      setLogs(initialLogs);
      setLoading(false);
      return;
    }

    let cancelled = false;
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const params: AuditFilterParams = {
          page: 1,
          page_size: 50,
          start_date: startDate || undefined,
          end_date: endDate || undefined,
          action: actionFilter !== 'ALL' ? actionFilter : undefined,
          user: userFilter.trim() || undefined,
        };
        const res = onFetchLogs ? await onFetchLogs(params) : await fetchAdminAuditLogs(params);
        if (!cancelled) setLogs(res.items);
      } catch {
        if (!cancelled) setError('Unable to load audit trail.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [initialLogs, onFetchLogs, startDate, endDate, actionFilter, userFilter]);

  const filteredLogs = useMemo(() => {
    if (onFetchLogs || initialLogs === undefined) {
      return logs;
    }
    const q = userFilter.trim().toLowerCase();
    return logs.filter((entry) => {
      if (actionFilter !== 'ALL' && entry.action !== actionFilter) return false;
      const day = entry.created_at.slice(0, 10);
      if (startDate && day < startDate) return false;
      if (endDate && day > endDate) return false;
      if (q && !(entry.admin_email || '').toLowerCase().includes(q)) return false;
      return true;
    });
  }, [logs, initialLogs, onFetchLogs, actionFilter, startDate, endDate, userFilter]);

  const handleExport = async () => {
    setExporting(true);
    setError(null);
    const params: AuditFilterParams = {
      start_date: startDate || undefined,
      end_date: endDate || undefined,
      action: actionFilter !== 'ALL' ? actionFilter : undefined,
      user: userFilter.trim() || undefined,
    };
    try {
      if (onExportCsv) {
        await onExportCsv(params);
      } else {
        await downloadAuditLogsCsv(params);
      }
    } catch {
      setError('Failed to export audit logs CSV.');
    } finally {
      setExporting(false);
    }
  };

  return (
    <Box>
      <Stack
        direction={{ xs: 'column', sm: 'row' }}
        justifyContent="space-between"
        alignItems={{ sm: 'center' }}
        spacing={2}
        sx={{ mb: 2.5 }}
      >
        <Box>
          <Typography variant="h2" component="h2">
            Immutable Admin Audit Log
          </Typography>
          <Typography variant="body2" sx={{ color: 'text.secondary' }}>
            Append-only log of privileged administrative operations.
          </Typography>
        </Box>

        <Button
          variant="contained"
          color="primary"
          startIcon={<DownloadIcon />}
          disabled={exporting}
          onClick={handleExport}
        >
          {exporting ? 'Exporting...' : 'Export CSV'}
        </Button>
      </Stack>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} role="alert">
          {error}
        </Alert>
      )}

      <Card>
        <CardContent sx={{ p: 2.5 }}>
          <Stack direction={{ xs: 'column', md: 'row' }} spacing={2} sx={{ mb: 2.5 }}>
            <TextField
              id="audit-start-date"
              label="Start Date"
              type="date"
              size="small"
              value={startDate}
              onChange={(e) => setStartDate(e.target.value)}
              InputLabelProps={{ shrink: true }}
            />
            <TextField
              id="audit-end-date"
              label="End Date"
              type="date"
              size="small"
              value={endDate}
              onChange={(e) => setEndDate(e.target.value)}
              InputLabelProps={{ shrink: true }}
            />
            <TextField
              id="audit-action-filter"
              select
              label="Action Filter"
              size="small"
              value={actionFilter}
              onChange={(e) => setActionFilter(e.target.value)}
              SelectProps={{ native: true }}
              sx={{ minWidth: 180 }}
            >
              {ACTION_OPTIONS.map((act) => (
                <option key={act} value={act}>
                  {act === 'ALL' ? 'All Actions' : act}
                </option>
              ))}
            </TextField>
            <TextField
              id="audit-user-filter"
              label="Admin User"
              size="small"
              value={userFilter}
              onChange={(e) => setUserFilter(e.target.value)}
              placeholder="Filter by admin email"
              sx={{ flex: 1 }}
            />
          </Stack>

          {loading ? (
            <Box sx={{ display: 'flex', justifyContent: 'center', py: 5 }}>
              <CircularProgress aria-label="Loading audit log" />
            </Box>
          ) : (
            <TableContainer>
              <Table size="small" aria-label="Audit log table">
                <TableHead>
                  <TableRow>
                    <TableCell>Timestamp</TableCell>
                    <TableCell>Admin</TableCell>
                    <TableCell>Action</TableCell>
                    <TableCell>Resource</TableCell>
                    <TableCell>IP Address</TableCell>
                    <TableCell>Details</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {filteredLogs.length === 0 ? (
                    <TableRow>
                      <TableCell colSpan={6} align="center">
                        No matching audit entries found.
                      </TableCell>
                    </TableRow>
                  ) : (
                    filteredLogs.map((entry) => (
                      <TableRow key={entry.id}>
                        <TableCell>{entry.created_at.slice(0, 19).replace('T', ' ')}</TableCell>
                        <TableCell>{entry.admin_email || entry.admin_id || 'System'}</TableCell>
                        <TableCell>
                          <Chip label={entry.action} size="small" color="secondary" variant="outlined" />
                        </TableCell>
                        <TableCell>
                          {entry.resource_type}
                          {entry.resource_id ? ` (${entry.resource_id.slice(0, 12)})` : ''}
                        </TableCell>
                        <TableCell>{entry.ip_address || '—'}</TableCell>
                        <TableCell>
                          <code>{JSON.stringify(entry.details)}</code>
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
