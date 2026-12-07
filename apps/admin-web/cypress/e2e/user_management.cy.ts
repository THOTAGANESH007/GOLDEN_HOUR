import { loginAsSuperAdminViaUi } from '../support/e2e';

describe('Admin Panel E2E — User List -> Edit User -> Verify Update', () => {
  it('navigates to Users, edits role cleanly, and shows updated row', () => {
    loginAsSuperAdminViaUi();

    const userRow = {
      id: 'user-e2e-1',
      email: 'anita@goldenhr.in',
      phone: '+919800001111',
      full_name: 'Anita Verma',
      role: 'USER',
      is_active: true,
      created_at: '2026-12-01T10:00:00Z',
    };

    cy.intercept('GET', '**/api/v1/admin/users/stats', {
      statusCode: 200,
      body: { total_users: 1, active_users: 1, new_this_week: 1 },
    });
    cy.intercept('GET', '**/api/v1/admin/users?*', {
      statusCode: 200,
      body: { items: [userRow], total: 1, page: 1, page_size: 50 },
    }).as('getUsers');
    cy.intercept('PATCH', '**/api/v1/admin/users/user-e2e-1', {
      statusCode: 200,
      body: { ...userRow, role: 'MANAGER' },
    }).as('patchUser');

    cy.contains('button', 'Users').click();
    cy.wait('@getUsers');
    cy.contains('Anita Verma').should('be.visible');

    cy.contains('button', 'Edit').first().click();
    cy.get('#user-edit-role').select('MANAGER');
    cy.contains('button', 'Save Changes').click();
    cy.wait('@patchUser');

    cy.contains('MANAGER').should('be.visible');
  });
});
