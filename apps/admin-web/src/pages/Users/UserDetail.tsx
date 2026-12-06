import { useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  Chip,
  CircularProgress,
  Divider,
  List,
  ListItem,
  ListItemText,
  Stack,
  Typography,
} from '@mui/material';
import ArrowBackIcon from '@mui/icons-material/ArrowBack';
import { AdminUserDetail, fetchUserDetail } from '../../services/userService';

interface UserDetailProps {
  userId: string;
  initialDetail?: AdminUserDetail;
  onBack: () => void;
}

export default function UserDetail({ userId, initialDetail, onBack }: UserDetailProps) {
  const [detail, setDetail] = useState<AdminUserDetail | null>(initialDetail ?? null);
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
        const res = await fetchUserDetail(userId);
        if (!cancelled) setDetail(res);
      } catch {
        if (!cancelled) setError('Unable to load user profile details.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [userId, initialDetail]);

  return (
    <Box>
      <Button
        startIcon={<ArrowBackIcon />}
        onClick={onBack}
        color="inherit"
        sx={{ mb: 2 }}
      >
        Back to Users
      </Button>

      {loading && (
        <Box sx={{ display: 'flex', justifyContent: 'center', py: 6 }}>
          <CircularProgress aria-label="Loading user details" />
        </Box>
      )}

      {error && (
        <Alert severity="error" role="alert">
          {error}
        </Alert>
      )}

      {detail && !loading && (
        <Stack spacing={3}>
          <Card>
            <CardContent sx={{ p: 3 }}>
              <Stack
                direction={{ xs: 'column', sm: 'row' }}
                justifyContent="space-between"
                alignItems={{ sm: 'center' }}
                spacing={2}
              >
                <Box>
                  <Typography variant="h2" component="h2">
                    {detail.profile?.full_name || detail.email || detail.phone || detail.id}
                  </Typography>
                  <Typography variant="body2" sx={{ color: 'text.secondary', mt: 0.5 }}>
                    {detail.email || 'No email'} · {detail.phone || 'No phone'}
                  </Typography>
                </Box>
                <Stack direction="row" spacing={1}>
                  <Chip label={detail.role} color="secondary" variant="outlined" />
                  <Chip
                    label={detail.is_active ? 'Active' : 'Inactive'}
                    color={detail.is_active ? 'success' : 'warning'}
                  />
                </Stack>
              </Stack>

              <Divider sx={{ my: 2 }} />
              <Typography variant="subtitle2" sx={{ mb: 1 }}>
                Emergency Profile Summary
              </Typography>
              {detail.profile ? (
                <Stack direction="row" spacing={3} flexWrap="wrap">
                  <Typography variant="body2">
                    <strong>Blood Group:</strong> {detail.profile.blood_group || 'Not set'}
                  </Typography>
                  <Typography variant="body2">
                    <strong>QR UID:</strong> {detail.profile.qr_uid || 'None'}
                  </Typography>
                  <Typography variant="body2">
                    <strong>Allergies:</strong>{' '}
                    {detail.profile.allergies.length > 0
                      ? detail.profile.allergies.join(', ')
                      : 'None recorded'}
                  </Typography>
                </Stack>
              ) : (
                <Typography variant="body2" sx={{ color: 'text.secondary' }}>
                  No medical profile created yet.
                </Typography>
              )}
            </CardContent>
          </Card>

          <Card>
            <CardContent sx={{ p: 3 }}>
              <Typography variant="subtitle1" sx={{ fontWeight: 700, mb: 1 }}>
                Emergency Contacts ({detail.emergency_contacts.length})
              </Typography>
              {detail.emergency_contacts.length === 0 ? (
                <Typography variant="body2" sx={{ color: 'text.secondary' }}>
                  No emergency contacts configured.
                </Typography>
              ) : (
                <List dense>
                  {detail.emergency_contacts.map((c) => (
                    <ListItem key={c.id} divider>
                      <ListItemText
                        primary={`${c.name} (${c.relation})`}
                        secondary={`${c.phone} · Notify on scan: ${c.notify_on_scan ? 'Yes' : 'No'}`}
                      />
                    </ListItem>
                  ))}
                </List>
              )}
            </CardContent>
          </Card>

          <Card>
            <CardContent sx={{ p: 3 }}>
              <Typography variant="subtitle1" sx={{ fontWeight: 700, mb: 1 }}>
                Medical Documents ({detail.documents.length})
              </Typography>
              {detail.documents.length === 0 ? (
                <Typography variant="body2" sx={{ color: 'text.secondary' }}>
                  No documents uploaded.
                </Typography>
              ) : (
                <List dense>
                  {detail.documents.map((d) => (
                    <ListItem key={d.id} divider>
                      <ListItemText
                        primary={d.file_name}
                        secondary={`${d.file_type} · ${d.mime_type} · ${d.file_size_bytes} bytes`}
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
