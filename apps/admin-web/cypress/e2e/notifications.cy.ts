import { loginAsSuperAdminViaUi } from '../support/e2e';

describe('Admin Panel E2E — Compose Notification -> Send -> Verify History', () => {
  it('composes a push notification, submits, and verifies delivery history row', () => {
    loginAsSuperAdminViaUi();

    cy.intercept('GET', '**/api/v1/admin/users?*', {
      statusCode: 200,
      body: {
        items: [
          {
            id: 'u-notif-1',
            email: 'priya@goldenhr.in',
            phone: '+919800003333',
            full_name: 'Priya Nair',
            role: 'USER',
            is_active: true,
            created_at: '2026-12-02T10:00:00Z',
          },
        ],
        total: 1,
        page: 1,
        page_size: 20,
      },
    });
    cy.intercept('GET', '**/api/v1/admin/notifications/history*', {
      statusCode: 200,
      body: { items: [], total: 0, page: 1, page_size: 20 },
    });
    cy.intercept('POST', '**/api/v1/admin/notifications/push', {
      statusCode: 201,
      body: {
        id: 'notif-e2e-1',
        title: 'Safety Drill Advisory',
        body: 'Verify your blood group & ICE contacts.',
        category: 'safety_tip',
        recipient_user_ids: ['u-notif-1'],
        broadcast_all: false,
        target_count: 1,
        sent_count: 1,
        failed_count: 0,
        delivery_status: 'sent',
        created_at: '2026-12-07T12:00:00Z',
      },
    }).as('sendPush');

    cy.contains('button', 'Notifications').click();
    cy.get('#notif-title-input').type('Safety Drill Advisory');
    cy.get('#notif-body-input').type('Verify your blood group & ICE contacts.');
    cy.contains('label', 'Priya Nair').click();
    cy.contains('button', 'Send Notification').click();

    cy.wait('@sendPush');
    cy.contains('Safety Drill Advisory').should('be.visible');
    cy.contains('1 / 0').should('be.visible');
  });
});
