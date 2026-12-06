import { FormEvent, useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Dialog,
  DialogActions,
  DialogContent,
  DialogTitle,
  FormControlLabel,
  Switch,
  TextField,
  Typography,
} from '@mui/material';
import {
  AdminUserItem,
  AdminUserUpdatePayload,
  updateAdminUser,
} from '../services/userService';

interface UserEditModalProps {
  open: boolean;
  user: AdminUserItem | null;
  onClose: () => void;
  onSaved: (updated: AdminUserItem) => void;
  onSubmitUpdate?: (
    userId: string,
    payload: AdminUserUpdatePayload,
  ) => Promise<AdminUserItem>;
}

const ROLE_OPTIONS = [
  'USER',
  'VIEWER',
  'MANAGER',
  'MODERATOR',
  'TENANT_ADMIN',
  'SUPER_ADMIN',
];

export default function UserEditModal({
  open,
  user,
  onClose,
  onSaved,
  onSubmitUpdate,
}: UserEditModalProps) {
  const [role, setRole] = useState('USER');
  const [isActive, setIsActive] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (user) {
      setRole((user.role || 'USER').toUpperCase());
      setIsActive(Boolean(user.is_active));
      setError(null);
    }
  }, [user]);

  if (!user) return null;

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setSaving(true);
    setError(null);
    try {
      const payload: AdminUserUpdatePayload = { role, is_active: isActive };
      const updated = onSubmitUpdate
        ? await onSubmitUpdate(user.id, payload)
        : await updateAdminUser(user.id, payload);
      onSaved(updated);
      onClose();
    } catch {
      setError('Failed to update user permissions or status.');
    } finally {
      setSaving(false);
    }
  };

  return (
    <Dialog open={open} onClose={onClose} fullWidth maxWidth="xs" aria-labelledby="edit-user-title">
      <Box component="form" onSubmit={handleSubmit}>
        <DialogTitle id="edit-user-title">Edit User</DialogTitle>
        <DialogContent sx={{ display: 'flex', flexDirection: 'column', gap: 2.5, pt: 1 }}>
          <Typography variant="body2" sx={{ color: 'text.secondary' }}>
            Account: <strong>{user.full_name || user.email || user.phone || user.id}</strong>
          </Typography>

          {error && (
            <Alert severity="error" role="alert">
              {error}
            </Alert>
          )}

          <TextField
            id="user-edit-role"
            select
            label="Role"
            value={role}
            onChange={(e) => setRole(e.target.value)}
            SelectProps={{ native: true }}
            fullWidth
          >
            {ROLE_OPTIONS.map((opt) => (
              <option key={opt} value={opt}>
                {opt}
              </option>
            ))}
          </TextField>

          <FormControlLabel
            control={
              <Switch
                checked={isActive}
                onChange={(e) => setIsActive(e.target.checked)}
                inputProps={{ 'aria-label': 'Account Active' }}
              />
            }
            label="Account Active"
          />
        </DialogContent>
        <DialogActions sx={{ px: 3, pb: 2 }}>
          <Button type="button" onClick={onClose} color="inherit" disabled={saving}>
            Cancel
          </Button>
          <Button type="submit" variant="contained" color="primary" disabled={saving}>
            {saving ? 'Saving...' : 'Save Changes'}
          </Button>
        </DialogActions>
      </Box>
    </Dialog>
  );
}
