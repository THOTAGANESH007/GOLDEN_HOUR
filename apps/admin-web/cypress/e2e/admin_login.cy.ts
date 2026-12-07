import { stubAdminDashboardTelemetry } from '../support/e2e';

describe('Admin Panel E2E — Admin Login Flow', () => {
  it('displays error on invalid credentials and redirects to Dashboard after valid login', () => {
    stubAdminDashboardTelemetry();

    cy.intercept('POST', '**/api/v1/admin/auth/login', (req) => {
      if (req.body.password === 'wrong-password') {
        req.reply({ statusCode: 401, body: { detail: 'Invalid email or password' } });
      } else {
        req.reply({
          statusCode: 200,
          body: {
            access_token: 'e2e-access-token',
            refresh_token: 'e2e-refresh-token',
            token_type: 'bearer',
            user: {
              id: 'admin-1',
              email: 'super@goldenhr.in',
              role: 'SUPER_ADMIN',
              permissions: ['users:read', 'audit:read'],
            },
          },
        });
      }
    }).as('loginReq');

    cy.visit('/');
    cy.url().should('include', '/login');

    cy.get('#admin-login-email').type('super@goldenhr.in');
    cy.get('#admin-login-password').type('wrong-password');
    cy.contains('button', 'Sign In').click();
    cy.wait('@loginReq');
    cy.contains('Invalid email or password').should('be.visible');

    cy.get('#admin-login-password').clear().type('ValidAdmin!2026');
    cy.contains('button', 'Sign In').click();
    cy.wait('@loginReq');

    cy.contains('Golden Hour — Admin Portal').should('be.visible');
    cy.get('[data-testid="metric-total-users"]').should('contain.text', '48');
  });
});
