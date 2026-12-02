export interface TenantAdminSummary {
  id: string;
  phone?: string | null;
  email?: string | null;
  role: string;
}

export type TenantStatus = 'active' | 'suspended' | 'pending';

export interface TenantItem {
  id: string;
  name: string;
  domain: string;
  status: TenantStatus;
  user_count: number;
  admins?: TenantAdminSummary[];
  created_at: string;
  updated_at?: string;
}

