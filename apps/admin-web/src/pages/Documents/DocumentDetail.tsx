import { useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  Stack,
  Typography,
} from '@mui/material';
import ArrowBackIcon from '@mui/icons-material/ArrowBack';
import DownloadIcon from '@mui/icons-material/Download';
import {
  AdminDocumentDetail,
  deleteAdminDocument,
  fetchAdminDocumentDetail,
} from '../../services/documentQrService';

interface DocumentDetailProps {
  documentId: string;
  initialDetail?: AdminDocumentDetail;
  onBack: () => void;
  onDeleted?: (documentId: string) => void;
}

export default function DocumentDetail({
  documentId,
  initialDetail,
  onBack,
  onDeleted,
}: DocumentDetailProps) {
  const [detail, setDetail] = useState<AdminDocumentDetail | null>(initialDetail ?? null);
  const [loading, setLoading] = useState(!initialDetail);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (initialDetail) {
      setDetail(initialDetail);
      setLoading(false);
      return;
    }

    let cancelled = false;
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const res = await fetchAdminDocumentDetail(documentId);
        if (!cancelled) setDetail(res);
      } catch {
        if (!cancelled) setError('Unable to load document details.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [documentId, initialDetail]);

  const handleDelete = async () => {
    if (!detail) return;
    try {
      await deleteAdminDocument(detail.id);
      onDeleted?.(detail.id);
      onBack();
    } catch {
      setError('Failed to delete document.');
    }
  };

  const isImage = Boolean(detail?.mime_type.startsWith('image/'));

  return (
    <Box>
      <Button startIcon={<ArrowBackIcon />} onClick={onBack} color="inherit" sx={{ mb: 2 }}>
        Back to Documents
      </Button>

      {loading && (
        <Box sx={{ display: 'flex', justifyContent: 'center', py: 5 }}>
          <CircularProgress aria-label="Loading document detail" />
        </Box>
      )}

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} role="alert">
          {error}
        </Alert>
      )}

      {detail && !loading && (
        <Card>
          <CardContent sx={{ p: 3 }}>
            <Stack
              direction={{ xs: 'column', sm: 'row' }}
              justifyContent="space-between"
              alignItems={{ sm: 'center' }}
              spacing={2}
              sx={{ mb: 3 }}
            >
              <Box>
                <Typography variant="h2" component="h2">
                  {detail.file_name}
                </Typography>
                <Typography variant="body2" sx={{ color: 'text.secondary', mt: 0.5 }}>
                  Owner: {detail.user_name || detail.user_email || detail.user_id} · {detail.mime_type}
                </Typography>
              </Box>
              <Stack direction="row" spacing={1}>
                <Chip label={detail.file_type} variant="outlined" />
                <Button
                  component="a"
                  href={detail.download_url}
                  target="_blank"
                  rel="noopener noreferrer"
                  variant="contained"
                  color="primary"
                  startIcon={<DownloadIcon />}
                >
                  Download
                </Button>
                <Button variant="outlined" color="error" onClick={handleDelete}>
                  Delete
                </Button>
              </Stack>
            </Stack>

            <Box
              sx={{
                border: '1px solid rgba(255, 255, 255, 0.12)',
                borderRadius: 2,
                p: 3,
                bgcolor: 'rgba(15, 23, 42, 0.6)',
                textAlign: 'center',
              }}
            >
              {isImage ? (
                <Box
                  component="img"
                  src={detail.download_url}
                  alt={detail.file_name}
                  sx={{ maxWidth: '100%', maxHeight: 420, borderRadius: 1 }}
                />
              ) : (
                <Typography variant="body2" sx={{ color: 'text.secondary' }}>
                  Document ready for preview/download at <code>{detail.download_url}</code>
                </Typography>
              )}
            </Box>
          </CardContent>
        </Card>
      )}
    </Box>
  );
}
