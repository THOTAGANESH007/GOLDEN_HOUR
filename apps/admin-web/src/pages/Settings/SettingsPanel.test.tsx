import '@testing-library/jest-dom/vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import App from '../../App';
import { SystemSettingItem } from '../../services/settingsService';
import { useAuthStore } from '../../store/authStore';
import SettingsPanel from './SettingsPanel';

const MOCK_SETTINGS: SystemSettingItem[] = [
  {
    id: 's-1',
    key: 'MAINTENANCE_MODE',
    value: 'false',
    value_type: 'bool',
    description: 'Maintenance mode banner',
    updated_at: '2026-12-07T00:00:00Z',
  },
  {
    id: 's-2',
    key: 'MAX_CONTACTS',
    value: '5',
    value_type: 'int',
    description: 'Max contacts per user',
    updated_at: '2026-12-07T00:00:00Z',
  },
  {
    id: 's-3',
    key: 'ENABLE_AI_ASSIST',
    value: 'true',
    value_type: 'bool',
    description: 'Enable AI assistant',
    updated_at: '2026-12-07T00:00:00Z',
  },
];

describe('Admin Panel Phase 7 — System Settings & Feature Flags UI', () => {
  beforeEach(() => {
    useAuthStore.getState().setSession({
      accessToken: 'test-access-token',
      refreshToken: 'test-refresh-token',
      user: {
        id: 'admin-1',
        email: 'super@goldenhr.in',
        role: 'SUPER_ADMIN',
        permissions: ['settings:write'],
      },
    });
  });

  it('SettingsPanel.tsx renders toggles/inputs, shows confirm dialog, and saves edits', async () => {
    const onSaveSetting = vi
      .fn()
      .mockImplementation(async (key: string, val: string | boolean | number) => ({
        ...MOCK_SETTINGS.find((s) => s.key === key)!,
        value: String(val),
      }));

    render(<SettingsPanel initialSettings={MOCK_SETTINGS} onSaveSetting={onSaveSetting} />);

    const maintenanceSwitch = screen.getByRole('checkbox', { name: 'MAINTENANCE_MODE' });
    expect(maintenanceSwitch).not.toBeChecked();

    fireEvent.click(maintenanceSwitch);
    expect(maintenanceSwitch).toBeChecked();

    fireEvent.change(screen.getByLabelText('MAX_CONTACTS'), {
      target: { value: '8' },
    });

    fireEvent.click(screen.getByRole('button', { name: 'Save Settings' }));
    expect(await screen.findByText('Confirm Settings Update')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Confirm Save' }));

    await waitFor(() => {
      expect(onSaveSetting).toHaveBeenCalledWith('MAINTENANCE_MODE', true);
      expect(onSaveSetting).toHaveBeenCalledWith('MAX_CONTACTS', 8);
    });
    expect(await screen.findByRole('status')).toHaveTextContent('Saved 2 setting change(s).');
  });

  it('App sidebar shows Settings entry only to SUPER_ADMIN', () => {
    const { unmount } = render(<App initialRole="MANAGER" />);
    expect(screen.queryByRole('button', { name: 'Settings' })).not.toBeInTheDocument();
    unmount();

    render(<App initialRole="SUPER_ADMIN" />);
    expect(screen.getByRole('button', { name: 'Settings' })).toBeInTheDocument();
  });
});
