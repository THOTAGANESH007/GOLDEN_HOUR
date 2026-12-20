import { useEffect, useState } from 'react';
import { TenantItem } from './types';
import { API_BASE_URL } from '../../services/apiClient';

interface TenantListProps {
  tenants?: TenantItem[];
  apiBaseUrl?: string;
  authToken?: string;
  onCreateTenant?: () => void;
  onSelectTenant: (tenant: TenantItem) => void;
}

export default function TenantList({
  tenants: initialTenants,
  apiBaseUrl = API_BASE_URL,
  authToken,
  onCreateTenant,
  onSelectTenant,
}: TenantListProps) {
  const [tenants, setTenants] = useState<TenantItem[]>(initialTenants ?? []);
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(!initialTenants);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (initialTenants) {
      setTenants(initialTenants);
      setLoading(false);
      return;
    }

    const fetchTenants = async () => {
      setLoading(true);
      setError(null);
      try {
        const res = await fetch(`${apiBaseUrl}/admin/tenants`, {
          headers: authToken ? { Authorization: `Bearer ${authToken}` } : undefined,
        });
        if (!res.ok) {
          throw new Error(`HTTP ${res.status}`);
        }
        const data = await res.json();
        setTenants(data.items ?? []);
      } catch (err) {
        setError(err instanceof Error ? err.message : 'Could not load tenants');
      } finally {
        setLoading(false);
      }
    };

    fetchTenants();
  }, [apiBaseUrl, authToken, initialTenants]);

  const filtered = tenants.filter((t) => {
    const q = search.trim().toLowerCase();
    if (!q) return true;
    return (
      t.name.toLowerCase().includes(q) ||
      t.domain.toLowerCase().includes(q) ||
      t.status.toLowerCase().includes(q)
    );
  });

  const badgeColors = (status: TenantItem['status']) => {
    if (status === 'active') {
      return { bg: 'rgba(34, 197, 94, 0.15)', fg: '#4ADE80' };
    }
    if (status === 'suspended') {
      return { bg: 'rgba(239, 68, 68, 0.15)', fg: '#FCA5A5' };
    }
    return { bg: 'rgba(234, 179, 8, 0.15)', fg: '#FDE047' };
  };

  return (
    <section
      aria-label="Tenants Management"
      style={{
        background: '#1E293B',
        borderRadius: '16px',
        padding: '24px',
        border: '1px solid rgba(255, 255, 255, 0.08)',
      }}
    >
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          flexWrap: 'wrap',
          gap: '12px',
          marginBottom: '20px',
        }}
      >
        <div>
          <h2 style={{ fontSize: '20px', fontWeight: 700, margin: 0, color: '#F8FAFC' }}>
            Enterprise Tenants
          </h2>
          <p style={{ margin: '4px 0 0', fontSize: '13px', color: '#94A3B8' }}>
            Manage multi-tenant organizations, isolated subdomains, and active user seats
          </p>
        </div>

        <div style={{ display: 'flex', gap: '10px', alignItems: 'center' }}>
          <input
            type="search"
            aria-label="Search tenants"
            placeholder="Search by name or domain..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            style={{
              padding: '8px 12px',
              borderRadius: '8px',
              border: '1px solid rgba(255, 255, 255, 0.15)',
              background: '#0F172A',
              color: '#F8FAFC',
              fontSize: '13px',
              minWidth: '220px',
            }}
          />
          {onCreateTenant && (
            <button
              type="button"
              onClick={onCreateTenant}
              style={{
                padding: '9px 14px',
                borderRadius: '8px',
                border: 'none',
                background: '#DC2626',
                color: '#FFFFFF',
                fontWeight: 600,
                fontSize: '13px',
                cursor: 'pointer',
              }}
            >
              + New Tenant
            </button>
          )}
        </div>
      </div>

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
          Failed to fetch tenants: {error}
        </div>
      )}

      {loading ? (
        <div style={{ color: '#94A3B8', fontSize: '14px', padding: '16px 0' }}>
          Loading tenants...
        </div>
      ) : filtered.length === 0 ? (
        <div
          style={{
            color: '#94A3B8',
            fontSize: '14px',
            padding: '28px',
            textAlign: 'center',
            border: '1px dashed rgba(255,255,255,0.12)',
            borderRadius: '10px',
          }}
        >
          No enterprise tenants found.
        </div>
      ) : (
        <div style={{ overflowX: 'auto' }}>
          <table
            style={{
              width: '100%',
              borderCollapse: 'collapse',
              textAlign: 'left',
              fontSize: '13px',
            }}
          >
            <thead>
              <tr style={{ borderBottom: '1px solid rgba(255,255,255,0.1)', color: '#94A3B8' }}>
                <th style={{ padding: '10px 12px' }}>Organization</th>
                <th style={{ padding: '10px 12px' }}>Domain</th>
                <th style={{ padding: '10px 12px' }}>Status</th>
                <th style={{ padding: '10px 12px' }}>Users</th>
                <th style={{ padding: '10px 12px', textAlign: 'right' }}>Action</th>
              </tr>
            </thead>
            <tbody>
              {filtered.map((tenant) => {
                const pill = badgeColors(tenant.status);
                return (
                  <tr
                    key={tenant.id}
                    style={{
                      borderBottom: '1px solid rgba(255,255,255,0.06)',
                      color: '#E2E8F0',
                    }}
                  >
                    <td style={{ padding: '12px', fontWeight: 600 }}>{tenant.name}</td>
                    <td style={{ padding: '12px', color: '#38BDF8', fontFamily: 'monospace' }}>
                      {tenant.domain}
                    </td>
                    <td style={{ padding: '12px' }}>
                      <span
                        style={{
                          padding: '3px 10px',
                          borderRadius: '9999px',
                          fontSize: '11px',
                          fontWeight: 700,
                          textTransform: 'uppercase',
                          backgroundColor: pill.bg,
                          color: pill.fg,
                        }}
                      >
                        {tenant.status}
                      </span>
                    </td>
                    <td style={{ padding: '12px', fontWeight: 600 }}>
                      {tenant.user_count} users
                    </td>
                    <td style={{ padding: '12px', textAlign: 'right' }}>
                      <button
                        type="button"
                        onClick={() => onSelectTenant(tenant)}
                        style={{
                          padding: '6px 12px',
                          borderRadius: '6px',
                          border: '1px solid rgba(255,255,255,0.15)',
                          background: 'transparent',
                          color: '#F8FAFC',
                          cursor: 'pointer',
                          fontSize: '12px',
                          fontWeight: 600,
                        }}
                      >
                        Manage
                      </button>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
    </section>
  );
}

