import { FormEvent, useState } from 'react';
import { TenantItem, TenantStatus } from './types';
import { API_BASE_URL } from '../../services/apiClient';

interface TenantDetailProps {
  tenant: TenantItem;
  apiBaseUrl?: string;
  authToken?: string;
  onBack: () => void;
  onUpdated: (updated: TenantItem) => void;
}

export default function TenantDetail({
  tenant: initialTenant,
  apiBaseUrl = API_BASE_URL,
  authToken,
  onBack,
  onUpdated,
}: TenantDetailProps) {
  const [tenant, setTenant] = useState<TenantItem>(initialTenant);
  const [name, setName] = useState(initialTenant.name);
  const [domain, setDomain] = useState(initialTenant.domain);
  const [status, setStatus] = useState<TenantStatus>(initialTenant.status);
  const [newAdminEmail, setNewAdminEmail] = useState('');
  const [saving, setSaving] = useState(false);
  const [message, setMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const handleSave = async (e: FormEvent) => {
    e.preventDefault();
    setSaving(true);
    setMessage(null);
    setError(null);

    try {
      const res = await fetch(`${apiBaseUrl}/admin/tenants/${tenant.id}`, {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
          ...(authToken ? { Authorization: `Bearer ${authToken}` } : {}),
        },
        body: JSON.stringify({
          name: name.trim(),
          domain: domain.trim().toLowerCase(),
          status,
          ...(newAdminEmail.trim()
            ? { admin_email: newAdminEmail.trim().toLowerCase() }
            : {}),
        }),
      });
      if (!res.ok) {
        const errBody = await res.json().catch(() => ({}));
        throw new Error(errBody.detail || `Update failed (${res.status})`);
      }
      const updated: TenantItem = await res.json();
      setTenant(updated);
      setNewAdminEmail('');
      setMessage('Tenant settings saved.');
      onUpdated(updated);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to save settings');
    } finally {
      setSaving(false);
    }
  };

  return (
    <section
      aria-label="Tenant Detail Settings"
      style={{
        background: '#1E293B',
        borderRadius: '16px',
        padding: '24px',
        border: '1px solid rgba(255, 255, 255, 0.08)',
      }}
    >
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '20px' }}>
        <div>
          <button
            type="button"
            onClick={onBack}
            style={{
              background: 'transparent',
              border: 'none',
              color: '#38BDF8',
              cursor: 'pointer',
              padding: 0,
              fontSize: '13px',
              marginBottom: '6px',
            }}
          >
            ← Back to Tenants
          </button>
          <h2 style={{ margin: 0, fontSize: '20px', fontWeight: 700, color: '#F8FAFC' }}>
            {tenant.name}
          </h2>
          <div style={{ fontSize: '12px', color: '#94A3B8', marginTop: '2px' }}>
            ID: <code>{tenant.id}</code> • {tenant.user_count} active users
          </div>
        </div>
      </div>

      {message && (
        <div
          style={{
            marginBottom: '16px',
            padding: '10px 14px',
            borderRadius: '8px',
            background: 'rgba(34, 197, 94, 0.15)',
            color: '#4ADE80',
            fontSize: '13px',
          }}
        >
          {message}
        </div>
      )}

      {error && (
        <div
          role="alert"
          style={{
            marginBottom: '16px',
            padding: '10px 14px',
            borderRadius: '8px',
            background: 'rgba(239, 68, 68, 0.15)',
            color: '#FCA5A5',
            fontSize: '13px',
          }}
        >
          {error}
        </div>
      )}

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '24px' }}>
        <form onSubmit={handleSave} style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
          <h3 style={{ margin: 0, fontSize: '15px', color: '#E2E8F0' }}>Tenant Settings</h3>

          <div>
            <label htmlFor="detail-name" style={{ display: 'block', fontSize: '12px', color: '#94A3B8', marginBottom: '4px' }}>
              Name
            </label>
            <input
              id="detail-name"
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              style={{
                width: '100%',
                padding: '9px 12px',
                borderRadius: '8px',
                border: '1px solid rgba(255,255,255,0.15)',
                background: '#0F172A',
                color: '#F8FAFC',
                fontSize: '13px',
                boxSizing: 'border-box',
              }}
            />
          </div>

          <div>
            <label htmlFor="detail-domain" style={{ display: 'block', fontSize: '12px', color: '#94A3B8', marginBottom: '4px' }}>
              Domain
            </label>
            <input
              id="detail-domain"
              type="text"
              value={domain}
              onChange={(e) => setDomain(e.target.value)}
              style={{
                width: '100%',
                padding: '9px 12px',
                borderRadius: '8px',
                border: '1px solid rgba(255,255,255,0.15)',
                background: '#0F172A',
                color: '#F8FAFC',
                fontSize: '13px',
                boxSizing: 'border-box',
              }}
            />
          </div>

          <div>
            <label htmlFor="detail-status" style={{ display: 'block', fontSize: '12px', color: '#94A3B8', marginBottom: '4px' }}>
              Status
            </label>
            <select
              id="detail-status"
              value={status}
              onChange={(e) => setStatus(e.target.value as TenantStatus)}
              style={{
                width: '100%',
                padding: '9px 12px',
                borderRadius: '8px',
                border: '1px solid rgba(255,255,255,0.15)',
                background: '#0F172A',
                color: '#F8FAFC',
                fontSize: '13px',
              }}
            >
              <option value="active">Active</option>
              <option value="pending">Pending</option>
              <option value="suspended">Suspended</option>
            </select>
          </div>

          <div>
            <label htmlFor="detail-assign-admin" style={{ display: 'block', fontSize: '12px', color: '#94A3B8', marginBottom: '4px' }}>
              Assign Admin by Email (optional)
            </label>
            <input
              id="detail-assign-admin"
              type="email"
              value={newAdminEmail}
              onChange={(e) => setNewAdminEmail(e.target.value)}
              placeholder="security-admin@company.com"
              style={{
                width: '100%',
                padding: '9px 12px',
                borderRadius: '8px',
                border: '1px solid rgba(255,255,255,0.15)',
                background: '#0F172A',
                color: '#F8FAFC',
                fontSize: '13px',
                boxSizing: 'border-box',
              }}
            />
          </div>

          <button
            type="submit"
            disabled={saving}
            style={{
              alignSelf: 'flex-start',
              padding: '9px 16px',
              borderRadius: '8px',
              border: 'none',
              background: '#DC2626',
              color: '#FFFFFF',
              fontWeight: 600,
              fontSize: '13px',
              cursor: saving ? 'not-allowed' : 'pointer',
            }}
          >
            {saving ? 'Saving...' : 'Save Changes'}
          </button>
        </form>

        <div>
          <h3 style={{ margin: '0 0 12px', fontSize: '15px', color: '#E2E8F0' }}>
            Assigned Tenant Admins
          </h3>
          {!tenant.admins || tenant.admins.length === 0 ? (
            <div
              style={{
                padding: '16px',
                borderRadius: '8px',
                border: '1px dashed rgba(255,255,255,0.12)',
                color: '#94A3B8',
                fontSize: '13px',
              }}
            >
              No admins assigned yet. Add an admin email on the left to grant tenant admin access.
            </div>
          ) : (
            <ul style={{ listStyle: 'none', padding: 0, margin: 0, display: 'flex', flexDirection: 'column', gap: '8px' }}>
              {tenant.admins.map((admin) => (
                <li
                  key={admin.id}
                  style={{
                    padding: '10px 12px',
                    borderRadius: '8px',
                    background: '#0F172A',
                    border: '1px solid rgba(255,255,255,0.08)',
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                  }}
                >
                  <div>
                    <div style={{ fontSize: '13px', fontWeight: 600, color: '#F8FAFC' }}>
                      {admin.email || admin.phone || admin.id}
                    </div>
                    <div style={{ fontSize: '11px', color: '#94A3B8' }}>{admin.role}</div>
                  </div>
                </li>
              ))}
            </ul>
          )}
        </div>
      </div>
    </section>
  );
}

