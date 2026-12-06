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
  AdminDocumentItem,
  deleteAdminDocument,
  fetchAdminDocuments,
} from '../../services/documentQrService';

interface DocumentListProps {
  initialDocuments?: AdminDocumentItem[];
  onSelectDocument?: (documentId: string) => void;
  onDeleteDocument?: (documentId: string) => Promise<void>;
}

const DOC_TYPES = [
  'ALL',
  'prescription',
  'lab_report',
  'discharge_summary',
  'insurance_card',
  'other',
];

export default function DocumentList({
  initialDocuments,
  onSelectDocument,
  onDeleteDocument,
}: DocumentListProps) {
  const [docs, setDocs] = useState<AdminDocumentItem[]>(initialDocuments ?? []);
  const [loading, setLoading] = useState(initialDocuments === undefined);
  const [error, setError] = useState<string | null>(null);
  const [search, setSearch] = useState('');
  const [fileTypeFilter, setFileTypeFilter] = useState('ALL');
  const [dateFilter, setDateFilter] = useState('');

  useEffect(() => {
    if (initialDocuments !== undefined) {
      setDocs(initialDocuments);
      setLoading(false);
      return;
    }

    let cancelled = false;
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const res = await fetchAdminDocuments({ page: 1, page_size: 50 });
        if (!cancelled) setDocs(res.items);
      } catch {
        if (!cancelled) setError('Failed to load documents from server.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [initialDocuments]);

  const filteredDocs = useMemo(() => {
    const q = search.trim().toLowerCase();
    return docs.filter((d) => {
      if (fileTypeFilter !== 'ALL' && d.file_type !== fileTypeFilter) return false;
      if (dateFilter && !d.uploaded_at.startsWith(dateFilter)) return false;
      if (!q) return true;
      return (
        d.file_name.toLowerCase().includes(q) ||
        (d.user_email || '').toLowerCase().includes(q) ||
        (d.user_name || '').toLowerCase().includes(q)
      );
    });
  }, [docs, search, fileTypeFilter, dateFilter]);

  const handleDelete = async (documentId: string) => {
    try {
      if (onDeleteDocument) {
        await onDeleteDocument(documentId);
      } else {
        await deleteAdminDocument(documentId);
      }
      setDocs((prev) => prev.filter((d) => d.id !== documentId));
    } catch {
      setError('Failed to delete document.');
    }
  };

  return (
    <Box>
      <Typography variant="h2" component="h2" sx={{ mb: 2.5 }}>
        Document Management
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
              id="doc-search-input"
              label="Search user or filename"
              size="small"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              sx={{ flex: 1 }}
            />
            <TextField
              id="doc-type-filter"
              select
              label="Document Type"
              size="small"
              value={fileTypeFilter}
              onChange={(e) => setFileTypeFilter(e.target.value)}
              SelectProps={{ native: true }}
              sx={{ minWidth: 180 }}
            >
              {DOC_TYPES.map((t) => (
                <option key={t} value={t}>
                  {t === 'ALL' ? 'All Types' : t}
                </option>
              ))}
            </TextField>
            <TextField
              id="doc-date-filter"
              label="Upload Date"
              type="date"
              size="small"
              value={dateFilter}
              onChange={(e) => setDateFilter(e.target.value)}
              InputLabelProps={{ shrink: true }}
            />
          </Stack>

          {loading ? (
            <Box sx={{ display: 'flex', justifyContent: 'center', py: 5 }}>
              <CircularProgress aria-label="Loading documents" />
            </Box>
          ) : (
            <TableContainer>
              <Table size="small" aria-label="Documents table">
                <TableHead>
                  <TableRow>
                    <TableCell>File Name</TableCell>
                    <TableCell>Type</TableCell>
                    <TableCell>Owner</TableCell>
                    <TableCell>Uploaded</TableCell>
                    <TableCell>Size</TableCell>
                    <TableCell align="right">Actions</TableCell>
                  </TableRow>
                </TableHead>
                <TableBody>
                  {filteredDocs.length === 0 ? (
                    <TableRow>
                      <TableCell colSpan={6} align="center">
                        No matching documents found.
                      </TableCell>
                    </TableRow>
                  ) : (
                    filteredDocs.map((doc) => (
                      <TableRow key={doc.id}>
                        <TableCell>{doc.file_name}</TableCell>
                        <TableCell>
                          <Chip label={doc.file_type} size="small" variant="outlined" />
                        </TableCell>
                        <TableCell>{doc.user_name || doc.user_email || doc.user_id}</TableCell>
                        <TableCell>{doc.uploaded_at.slice(0, 10)}</TableCell>
                        <TableCell>{`${Math.max(1, Math.round(doc.file_size_bytes / 1024))} KB`}</TableCell>
                        <TableCell align="right">
                          <Stack direction="row" spacing={1} justifyContent="flex-end">
                            {onSelectDocument && (
                              <Button
                                size="small"
                                variant="text"
                                onClick={() => onSelectDocument(doc.id)}
                              >
                                Preview
                              </Button>
                            )}
                            <Button
                              size="small"
                              variant="outlined"
                              color="error"
                              onClick={() => handleDelete(doc.id)}
                            >
                              Delete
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
