import '@testing-library/jest-dom/vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import App from '../../App';
import UserEditModal from '../../components/UserEditModal';
import { AdminUserDetail, AdminUserItem } from '../../services/userService';
import { useAuthStore } from '../../store/authStore';
import UserDetail from './UserDetail';
import UserList from './UserList';

const MOCK_USERS: AdminUserItem[] = [
  {
    id: 'user-1',
    email: 'anita@goldenhr.in',
    phone: '+919800001111',
    full_name: 'Anita Verma',
    role: 'USER',
    is_active: true,
    created_at: '2026-12-01T10:00:00Z',
  },
  {
    id: 'user-2',
    email: 'mgr@goldenhr.in',
    phone: '+919800002222',
    full_name: 'Vikram Singh',
    role: 'MANAGER',
    is_active: false,
    created_at: '2026-12-05T10:00:00Z',
  },
];

const MOCK_DETAIL: AdminUserDetail = {
  id: 'user-1',
  email: 'anita@goldenhr.in',
  phone: '+919800001111',
  role: 'USER',
  is_active: true,
  consent_given: true,
  created_at: '2026-12-01T10:00:00Z',
  profile: {
    id: 'prof-1',
    full_name: 'Anita Verma',
    blood_group: 'O+',
    qr_uid: 'GH445566',
    qr_is_active: true,
    allergies: ['Peanuts'],
    chronic_conditions: [],
    wizard_completed: true,
  },
  emergency_contacts: [
    {
      id: 'c-1',
      name: 'Raj Verma',
      relation: 'Spouse',
      phone: '+919877776666',
      notify_on_scan: true,
    },
  ],
  documents: [
    {
      id: 'd-1',
      file_name: 'prescription_2026.pdf',
      file_type: 'prescription',
      mime_type: 'application/pdf',
      file_size_bytes: 10240,
      uploaded_at: '2026-12-02T12:00:00Z',
    },
  ],
};

describe('Admin Panel Phase 3 — User Management Components', () => {
  beforeEach(() => {
    useAuthStore.getState().setSession({
      accessToken: 'test-access-token',
      refreshToken: 'test-refresh-token',
      user: {
        id: 'admin-1',
        email: 'super@goldenhr.in',
        role: 'SUPER_ADMIN',
        permissions: ['users:read', 'users:write'],
      },
    });
  });

  it('UserList.tsx renders DataGrid table with mock data and filters by search', () => {
    render(
      <UserList
        initialUsers={MOCK_USERS}
        initialStats={{ total_users: 42, active_users: 38, new_this_week: 6 }}
        onSelectUser={() => {}}
      />,
    );

    expect(screen.getByText('42')).toBeInTheDocument();
    expect(screen.getByText('38')).toBeInTheDocument();
    expect(screen.getByText('Anita Verma')).toBeInTheDocument();
    expect(screen.getByText('Vikram Singh')).toBeInTheDocument();

    fireEvent.change(screen.getByLabelText('Search users'), {
      target: { value: 'Anita' },
    });

    expect(screen.getByText('Anita Verma')).toBeInTheDocument();
    expect(screen.queryByText('Vikram Singh')).not.toBeInTheDocument();
  });

  it('UserEditModal.tsx submits role and active toggle changes cleanly', async () => {
    const onSubmitUpdate = vi.fn().mockResolvedValue({
      ...MOCK_USERS[0],
      role: 'MANAGER',
      is_active: false,
    });
    const onSaved = vi.fn();
    const onClose = vi.fn();

    render(
      <UserEditModal
        open
        user={MOCK_USERS[0]}
        onClose={onClose}
        onSaved={onSaved}
        onSubmitUpdate={onSubmitUpdate}
      />,
    );

    fireEvent.change(screen.getByLabelText('Role'), {
      target: { value: 'MANAGER' },
    });
    fireEvent.click(screen.getByLabelText('Account Active'));
    fireEvent.click(screen.getByRole('button', { name: 'Save Changes' }));

    await waitFor(() => {
      expect(onSubmitUpdate).toHaveBeenCalledWith('user-1', {
        role: 'MANAGER',
        is_active: false,
      });
      expect(onSaved).toHaveBeenCalled();
      expect(onClose).toHaveBeenCalled();
    });
  });

  it('UserDetail renders profile summary, contacts, and documents', () => {
    const onBack = vi.fn();
    render(<UserDetail userId="user-1" initialDetail={MOCK_DETAIL} onBack={onBack} />);

    expect(screen.getByText('Anita Verma')).toBeInTheDocument();
    expect(screen.getByText(/O\+/)).toBeInTheDocument();
    expect(screen.getByText('Raj Verma (Spouse)')).toBeInTheDocument();
    expect(screen.getByText('prescription_2026.pdf')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Back to Users' }));
    expect(onBack).toHaveBeenCalledTimes(1);
  });

  it('App sidebar includes Users entry for SUPER_ADMIN/MANAGER and hides it for VIEWER', () => {
    const { unmount } = render(<App initialRole="VIEWER" />);
    expect(screen.queryByRole('button', { name: 'Users' })).not.toBeInTheDocument();
    unmount();

    render(<App initialRole="MANAGER" />);
    expect(screen.getByRole('button', { name: 'Users' })).toBeInTheDocument();
  });
});
