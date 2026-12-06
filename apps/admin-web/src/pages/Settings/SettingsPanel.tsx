import { useEffect, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  CircularProgress,
  Dialog,
  DialogActions,
  DialogContent,
  DialogTitle,
  Divider,
  Stack,
  Switch,
  TextField,
  Typography,
} from '@mui/material';
import {
  fetchAdminSettings,
  SystemSettingItem,
  updateAdminSetting,
} from '../../services/settingsService';

interface SettingsPanelProps {
  initialSettings?: SystemSettingItem[];
  onSaveSetting?: (
    key: string,
    value: string | boolean | number,
  ) => Promise<SystemSettingItem>;
}

export default function SettingsPanel({
  initialSettings,
  onSaveSetting,
}: SettingsPanelProps) {
  const [settings, setSettings] = useState<SystemSettingItem[]>(initialSettings ?? []);
  const [draftValues, setDraftValues] = useState<Record<string, string>>({});
  const [loading, setLoading] = useState(initialSettings === undefined);
  const [saving, setSaving] = useState(false);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  useEffect(() => {
    const seedDrafts = (items: SystemSettingItem[]) => {
      const next: Record<string, string> = {};
      for (const item of items) {
        next[item.key] = item.value;
      }
      setDraftValues(next);
    };

    if (initialSettings !== undefined) {
      setSettings(initialSettings);
      seedDrafts(initialSettings);
      setLoading(false);
      return;
    }

    let cancelled = false;
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const items = await fetchAdminSettings();
        if (!cancelled) {
          setSettings(items);
          seedDrafts(items);
        }
      } catch {
        if (!cancelled) setError('Failed to load system settings.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [initialSettings]);

  const changedSettings = settings.filter(
    (s) => (draftValues[s.key] ?? s.value) !== s.value,
  );

  const handleConfirmSave = async () => {
    setConfirmOpen(false);
    if (changedSettings.length === 0) return;

    setSaving(true);
    setError(null);
    setSuccessMsg(null);
    try {
      const updatedMap = new Map<string, SystemSettingItem>();
      for (const item of changedSettings) {
        const rawDraft = draftValues[item.key] ?? item.value;
        const parsedVal =
          item.value_type === 'bool'
            ? rawDraft === 'true'
            : item.value_type === 'int'
              ? Number(rawDraft)
              : rawDraft;
        const saved = onSaveSetting
          ? await onSaveSetting(item.key, parsedVal)
          : await updateAdminSetting(item.key, parsedVal);
        updatedMap.set(saved.key, saved);
      }
      setSettings((prev) => prev.map((s) => updatedMap.get(s.key) ?? s));
      setSuccessMsg(`Saved ${changedSettings.length} setting change(s).`);
    } catch {
      setError('Failed to save system settings.');
    } finally {
      setSaving(false);
    }
  };

  return (
    <Box>
      <Typography variant="h2" component="h2" sx={{ mb: 1 }}>
        System Settings & Feature Flags
      </Typography>
      <Typography variant="body2" sx={{ color: 'text.secondary', mb: 2.5 }}>
        Restricted to SUPER_ADMIN. Changes take effect across backend services immediately.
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

      <Card>
        <CardContent sx={{ p: 3 }}>
          {loading ? (
            <Box sx={{ display: 'flex', justifyContent: 'center', py: 5 }}>
              <CircularProgress aria-label="Loading system settings" />
            </Box>
          ) : (
            <Stack spacing={2.5}>
              {settings.map((item, idx) => {
                const currentVal = draftValues[item.key] ?? item.value;
                return (
                  <Box key={item.key}>
                    <Stack
                      direction={{ xs: 'column', sm: 'row' }}
                      justifyContent="space-between"
                      alignItems={{ sm: 'center' }}
                      spacing={2}
                    >
                      <Box sx={{ flex: 1 }}>
                        <Typography variant="subtitle1" sx={{ fontWeight: 700 }}>
                          {item.key}
                        </Typography>
                        {item.description && (
                          <Typography variant="caption" sx={{ color: 'text.secondary' }}>
                            {item.description}
                          </Typography>
                        )}
                      </Box>

                      {item.value_type === 'bool' ? (
                        <Switch
                          checked={currentVal === 'true'}
                          onChange={(e) =>
                            setDraftValues((prev) => ({
                              ...prev,
                              [item.key]: e.target.checked ? 'true' : 'false',
                            }))
                          }
                          inputProps={{ 'aria-label': item.key }}
                        />
                      ) : (
                        <TextField
                          id={`setting-${item.key}`}
                          label={item.key}
                          type={item.value_type === 'int' ? 'number' : 'text'}
                          size="small"
                          value={currentVal}
                          onChange={(e) =>
                            setDraftValues((prev) => ({
                              ...prev,
                              [item.key]: e.target.value,
                            }))
                          }
                          sx={{ width: 180 }}
                        />
                      )}
                    </Stack>
                    {idx < settings.length - 1 && <Divider sx={{ mt: 2 }} />}
                  </Box>
                );
              })}

              <Box sx={{ pt: 1 }}>
                <Button
                  variant="contained"
                  color="primary"
                  disabled={saving || changedSettings.length === 0}
                  onClick={() => setConfirmOpen(true)}
                >
                  {saving ? 'Saving...' : 'Save Settings'}
                </Button>
              </Box>
            </Stack>
          )}
        </CardContent>
      </Card>

      <Dialog
        open={confirmOpen}
        onClose={() => setConfirmOpen(false)}
        aria-labelledby="confirm-settings-title"
      >
        <DialogTitle id="confirm-settings-title">Confirm Settings Update</DialogTitle>
        <DialogContent>
          <Typography variant="body2" sx={{ mb: 1.5 }}>
            Apply the following {changedSettings.length} configuration change(s)?
          </Typography>
          <Stack spacing={0.5}>
            {changedSettings.map((item) => (
              <Typography key={item.key} variant="caption">
                <code>{item.key}</code>: {item.value} → <strong>{draftValues[item.key]}</strong>
              </Typography>
            ))}
          </Stack>
        </DialogContent>
        <DialogActions>
          <Button color="inherit" onClick={() => setConfirmOpen(false)}>
            Cancel
          </Button>
          <Button variant="contained" color="primary" onClick={handleConfirmSave}>
            Confirm Save
          </Button>
        </DialogActions>
      </Dialog>
    </Box>
  );
}
