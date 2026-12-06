import { ReactNode } from 'react';
import { Navigate } from 'react-router-dom';
import { useAuthStore } from '../store/authStore';

interface RequireRoleProps {
  allowedRoles: string[];
  redirectTo?: string;
  children: ReactNode;
}

export default function RequireRole({
  allowedRoles,
  redirectTo = '/',
  children,
}: RequireRoleProps) {
  const isAuthenticated = useAuthStore((s) => s.isAuthenticated);
  const user = useAuthStore((s) => s.user);

  if (!isAuthenticated || !user) {
    return <Navigate to="/login" replace />;
  }

  const normalizedRole = (user.role || '').toUpperCase();
  const normalizedAllowed = allowedRoles.map((r) => r.toUpperCase());

  if (!normalizedAllowed.includes(normalizedRole)) {
    return <Navigate to={redirectTo} replace />;
  }

  return <>{children}</>;
}
