import '@testing-library/jest-dom/vitest';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import App from '../../App';
import { AdminNotificationLog } from '../../services/notificationService';
import { useAuthStore } from '../../store/authStore';
import NotificationComposer from './NotificationComposer';
import NotificationsPage from './NotificationsPage';

describe('Admin Panel Phase 5 — Notification Engine UI', () => {
  beforeEach(() => {
    useAuthStore.getState().setSession({
      accessToken: 'test-access-token',
      refreshToken: 'test-refresh-token',
      user: {
        id: 'admin-1',
        email: 'admin@goldenhr.in',
        role: 'SUPER_ADMIN',
        permissions: ['notifications:send'],
      },
    });
  });

  it('NotificationComposer.tsx validates title, body, and target before submit', async () => {
    const onSend = vi.fn();
    render(
      <NotificationComposer
        availableRecipients={[{ id: 'u-1', label: 'Priya Nair' }]}
        onSend={onSend}
      />,
    );

    // 1. Missing title
    fireEvent.click(screen.getByRole('button', { name: 'Send Notification' }));
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'Notification title is required.',
    );

    // 2. Title present, missing body
    fireEvent.change(screen.getByLabelText(/Notification Title/i), {
      target: { value: 'Safety Alert' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Send Notification' }));
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'Notification message body is required.',
    );

    // 3. Body present, no target selected
    fireEvent.change(screen.getByLabelText(/Message Body/i), {
      target: { value: 'Update contacts today.' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Send Notification' }));
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'Select at least one recipient or enable Broadcast to All Users.',
    );

    expect(onSend).not.toHaveBeenCalled();
  });

  it('End-to-end flow: compose notification, send, and verify delivery log entry appears', async () => {
    const sentRecord: AdminNotificationLog = {
      id: 'notif-101',
      title: 'Blood Camp Drive',
      body: 'Nearest camp open until 5 PM.',
      category: 'safety_tip',
      recipient_user_ids: ['u-1'],
      broadcast_all: false,
      target_count: 1,
      sent_count: 1,
      failed_count: 0,
      delivery_status: 'sent',
      created_at: '2026-12-07T00:30:00Z',
    };
    const onSend = vi.fn().mockResolvedValue(sentRecord);

    render(
      <NotificationsPage
        initialRecipients={[{ id: 'u-1', label: 'Priya Nair' }]}
        initialLogs={[]}
        onSend={onSend}
      />,
    );

    expect(screen.getByText('No notifications dispatched yet.')).toBeInTheDocument();

    fireEvent.change(screen.getByLabelText(/Notification Title/i), {
      target: { value: 'Blood Camp Drive' },
    });
    fireEvent.change(screen.getByLabelText(/Message Body/i), {
      target: { value: 'Nearest camp open until 5 PM.' },
    });
    fireEvent.change(screen.getByLabelText('Category'), {
      target: { value: 'safety_tip' },
    });
    fireEvent.click(screen.getByLabelText('Priya Nair'));
    fireEvent.click(screen.getByRole('button', { name: 'Send Notification' }));

    await waitFor(() => {
      expect(onSend).toHaveBeenCalledWith({
        title: 'Blood Camp Drive',
        body: 'Nearest camp open until 5 PM.',
        category: 'safety_tip',
        target_user_ids: ['u-1'],
        broadcast_all: false,
      });
    });

    expect(await screen.findByText('Blood Camp Drive')).toBeInTheDocument();
    expect(screen.getByText('sent')).toBeInTheDocument();
    expect(screen.getByText('1 / 0')).toBeInTheDocument();
  });

  it('App sidebar includes Notifications entry for SUPER_ADMIN', () => {
    render(<App />);
    expect(screen.getByRole('button', { name: 'Notifications' })).toBeInTheDocument();
  });
});
