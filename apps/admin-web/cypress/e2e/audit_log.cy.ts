import { loginAsSuperAdminViaUi } from '../support/e2e';

describe('Admin Panel E2E — Admin Action Appears in Audit Log', () => {
  it('revokes a QR code and verifies corresponding audit log entry renders', () => {
    loginAsSuperAdminViaUi();

    const auditEntries: Array<Record<string, unknown>> = [];

    cy.intercept('GET', '**/api/v1/admin/qr?*', {
      statusCode: 200,
      body: {
        items: [
          {
            id: 'qr-e2e-1',
            user_id: 'u-1',
            qr_uid: 'GHE2EQR1',
            qr_is_active: true,
            owner_name: 'Karthik Iyer',
            owner_email: 'karthik@goldenhr.in',
            scan_count: 2,
            last_scanned_at: '2026-12-06T08:00:00Z',
          },
        ],
        total: 1,
        page: 1,
        page_size: 50,
      },
    }).as('listQr');

    cy.intercept('POST', '**/api/v1/admin/qr/qr-e2e-1/revoke', (req) => {
      auditEntries.length = 0;
      auditEntries.push({
        id: 'audit-e2e-1',
        admin_id: 'admin-e2e-1',
        admin_email: 'super@goldenhr.in',
        action: 'qr.revoke',
        resource_type: 'qr_code',
        resource_id: 'qr-e2e-1',
        details: { qr_uid: 'GHE2EQR1' },
        ip_address: '127.0.0.1',
        created_at: '2026-12-07T14:00:00Z',
      });
      req.reply({
        statusCode: 200,
        body: {
          id: 'qr-e2e-1',
          qr_uid: 'GHE2EQR1',
          qr_is_active: false,
          message: 'QR code revoked cleanly',
        },
      });
    }).as('revokeQrReply');

    cy.intercept('GET', '**/api/v1/admin/audit*', (req) => {
      req.reply({
        statusCode: 200,
        body: {
          items: auditEntries,
          total: auditEntries.length,
          page: 1,
          page_size: 50,
        },
      });
    }).as('getAudit');

    cy.contains('button', 'QR Codes').click();
    cy.wait('@listQr');
    cy.contains('button', 'Revoke').click();
    cy.wait('@revokeQrReply');

    cy.contains('button', 'Audit Log').click();
    cy.wait('@getAudit');
    cy.contains('qr.revoke').should('be.visible');
    cy.contains('GHE2EQR1').should('be.visible');
  });
});
