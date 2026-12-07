// Shared Cypress support helpers for Golden Hour Admin Portal E2E specs.

export function stubAdminDashboardTelemetry(): void {
  cy.intercept('GET', '**/health', {
    statusCode: 200,
    body: { status: 'healthy', environment: 'e2e', version: '1.0.0' },
  });
  cy.intercept('GET', '**/api/v1/admin/analytics/overview', {
    statusCode: 200,
    body: {
      total_users: 48,
      active_users: 44,
      new_registrations_7d: 5,
      sos_today: 2,
      active_qrs: 41,
      total_scans_30d: 96,
      top_scanned_qrs: [{ qr_uid: 'GH998877', scan_count: 11 }],
    },
  });
  cy.intercept('GET', '**/api/v1/admin/analytics/sos-stats*', {
    statusCode: 200,
    body: { days: 30, total_sos: 2, series: [{ date: '2026-12-07', count: 2 }] },
  });
  cy.intercept('GET', '**/api/v1/admin/analytics/user-stats*', {
    statusCode: 200,
    body: {
      days: 30,
      total_users: 48,
      active_users: 44,
      new_in_period: 5,
      series: [{ date: '2026-12-07', count: 5 }],
    },
  });
  cy.intercept('GET', '**/api/v1/admin/analytics/scan-heatmap*', {
    statusCode: 200,
    body: { days: 30, total_points: 0, points: [] },
  });
}

export function loginAsSuperAdminViaUi(): void {
  stubAdminDashboardTelemetry();
  cy.intercept('POST', '**/api/v1/admin/auth/login', {
    statusCode: 200,
    body: {
      access_token: 'e2e-access-token',
      refresh_token: 'e2e-refresh-token',
      token_type: 'bearer',
      user: {
        id: 'admin-e2e-1',
        email: 'super@goldenhr.in',
        role: 'SUPER_ADMIN',
        permissions: ['users:read', 'users:write', 'notifications:send', 'audit:read', 'qr:manage'],
      },
    },
  }).as('adminLogin');

  cy.visit('/login');
  cy.get('#admin-login-email').clear().type('super@goldenhr.in');
  cy.get('#admin-login-password').clear().type('StrongPass!2026');
  cy.contains('button', 'Sign In').click();
  cy.wait('@adminLogin');
  cy.contains('Total Users').should('be.visible');
}
