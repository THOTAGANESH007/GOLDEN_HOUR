import { ReactNode } from 'react';
import {
  AppBar,
  Box,
  Button,
  Chip,
  Drawer,
  IconButton,
  List,
  ListItem,
  ListItemButton,
  ListItemIcon,
  ListItemText,
  Toolbar,
  Typography,
} from '@mui/material';
import DashboardIcon from '@mui/icons-material/Dashboard';
import ForumIcon from '@mui/icons-material/Forum';
import BusinessIcon from '@mui/icons-material/Business';
import AssessmentIcon from '@mui/icons-material/Assessment';
import DescriptionIcon from '@mui/icons-material/Description';
import GroupIcon from '@mui/icons-material/Group';
import HistoryIcon from '@mui/icons-material/History';
import LogoutIcon from '@mui/icons-material/Logout';
import MenuIcon from '@mui/icons-material/Menu';
import NotificationsIcon from '@mui/icons-material/Notifications';
import QrCode2Icon from '@mui/icons-material/QrCode2';
import SettingsIcon from '@mui/icons-material/Settings';
import { useLocation, useNavigate } from 'react-router-dom';
import { logoutAdmin } from '../services/authService';
import { useAdminStore } from '../store/adminStore';
import { useAuthStore } from '../store/authStore';

interface NavEntry {
  path: string;
  label: string;
  icon: ReactNode;
  allowedRoles?: string[];
}

const NAV_ITEMS: NavEntry[] = [
  { path: '/', label: 'Dashboard', icon: <DashboardIcon fontSize="small" /> },
  {
    path: '/users',
    label: 'Users',
    icon: <GroupIcon fontSize="small" />,
    allowedRoles: ['SUPER_ADMIN', 'MANAGER'],
  },
  { path: '/documents', label: 'Documents', icon: <DescriptionIcon fontSize="small" /> },
  { path: '/qr', label: 'QR Codes', icon: <QrCode2Icon fontSize="small" /> },
  {
    path: '/notifications',
    label: 'Notifications',
    icon: <NotificationsIcon fontSize="small" />,
    allowedRoles: ['SUPER_ADMIN', 'MANAGER'],
  },
  { path: '/forum', label: 'Forum', icon: <ForumIcon fontSize="small" /> },
  {
    path: '/tenants',
    label: 'Tenants',
    icon: <BusinessIcon fontSize="small" />,
    allowedRoles: ['SUPER_ADMIN'],
  },
  { path: '/reports', label: 'Reports', icon: <AssessmentIcon fontSize="small" /> },
  { path: '/audit', label: 'Audit Log', icon: <HistoryIcon fontSize="small" /> },
  {
    path: '/settings',
    label: 'Settings',
    icon: <SettingsIcon fontSize="small" />,
    allowedRoles: ['SUPER_ADMIN'],
  },
];

interface AdminLayoutProps {
  children: ReactNode;
  onNavigateReset?: () => void;
}

export default function AdminLayout({ children, onNavigateReset }: AdminLayoutProps) {
  const location = useLocation();
  const navigate = useNavigate();

  const health = useAdminStore((s) => s.health);
  const healthLoading = useAdminStore((s) => s.healthLoading);
  const tenants = useAdminStore((s) => s.tenants);
  const activeTenantContextId = useAdminStore((s) => s.activeTenantContextId);
  const setActiveTenantContextId = useAdminStore((s) => s.setActiveTenantContextId);
  const userRole = useAdminStore((s) => s.userRole);
  const authUser = useAuthStore((s) => s.user);
  const mobileSidebarOpen = useAdminStore((s) => s.mobileSidebarOpen);
  const setMobileSidebarOpen = useAdminStore((s) => s.setMobileSidebarOpen);

  const effectiveRole = (authUser?.role || userRole || 'VIEWER').toUpperCase();
  const isHealthy = health?.status === 'ok' || health?.status === 'healthy';

  const visibleNavItems = NAV_ITEMS.filter(
    (item) => !item.allowedRoles || item.allowedRoles.includes(effectiveRole),
  );

  const handleSignOut = async () => {
    await logoutAdmin();
    navigate('/login', { replace: true });
  };

  const handleNavClick = (path: string) => {
    onNavigateReset?.();
    navigate(path);
    setMobileSidebarOpen(false);
  };

  const navListContent = (
    <List sx={{ px: 1.5, py: 2, display: 'flex', flexDirection: 'column', gap: 0.5 }}>
      {visibleNavItems.map((item) => {
        const isActive =
          item.path === '/' ? location.pathname === '/' : location.pathname.startsWith(item.path);
        return (
          <ListItem key={item.path} disablePadding>
            <ListItemButton
              component="button"
              type="button"
              onClick={() => handleNavClick(item.path)}
              aria-current={isActive ? 'page' : undefined}
              sx={{
                borderRadius: 2,
                py: 1.1,
                px: 1.75,
                bgcolor: isActive ? 'primary.main' : 'transparent',
                color: 'text.primary',
                '&:hover': {
                  bgcolor: isActive ? 'primary.dark' : 'rgba(255, 255, 255, 0.06)',
                },
              }}
            >
              <ListItemIcon sx={{ minWidth: 34, color: 'inherit' }}>{item.icon}</ListItemIcon>
              <ListItemText
                primary={item.label}
                primaryTypographyProps={{ fontSize: '0.875rem', fontWeight: 600 }}
              />
            </ListItemButton>
          </ListItem>
        );
      })}
    </List>
  );

  return (
    <Box
      sx={{
        minHeight: '100vh',
        display: 'flex',
        flexDirection: 'column',
        bgcolor: 'background.default',
      }}
    >
      <AppBar
        position="static"
        elevation={0}
        sx={{
          bgcolor: 'rgba(15, 23, 42, 0.85)',
          backdropFilter: 'blur(12px)',
          borderBottom: '1px solid rgba(255, 255, 255, 0.1)',
        }}
      >
        <Toolbar
          sx={{
            px: { xs: 2, md: 4 },
            py: 1.5,
            justifyContent: 'space-between',
            flexWrap: 'wrap',
            gap: 2,
          }}
        >
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.75 }}>
            <IconButton
              aria-label="Open navigation menu"
              color="inherit"
              onClick={() => setMobileSidebarOpen(true)}
              sx={{ display: { xs: 'inline-flex', md: 'none' } }}
            >
              <MenuIcon />
            </IconButton>

            <Box
              sx={{
                width: 40,
                height: 40,
                borderRadius: '10px',
                background: 'linear-gradient(135deg, #DC2626 0%, #991B1B 100%)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontSize: '20px',
                fontWeight: 800,
                color: '#FFFFFF',
              }}
            >
              GH
            </Box>
            <Box>
              <Typography variant="h1" component="h1" sx={{ m: 0 }}>
                Golden Hour — Admin Portal
              </Typography>
              <Typography variant="caption" sx={{ color: 'text.secondary', display: 'block' }}>
                Emergency Medical QR, ICE Telemetry & Community Moderation
              </Typography>
            </Box>
          </Box>

          <Box sx={{ display: 'flex', alignItems: 'center', gap: 2, flexWrap: 'wrap' }}>
            <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
              <label
                htmlFor="tenant-context-switcher"
                style={{ fontSize: '12px', color: '#94A3B8', fontWeight: 600 }}
              >
                Tenant Scope:
              </label>
              <select
                id="tenant-context-switcher"
                aria-label="Tenant context switcher"
                value={activeTenantContextId}
                onChange={(e) => setActiveTenantContextId(e.target.value)}
                style={{
                  padding: '6px 10px',
                  borderRadius: '8px',
                  border: '1px solid rgba(255, 255, 255, 0.15)',
                  background: '#0F172A',
                  color: '#F8FAFC',
                  fontSize: '12px',
                }}
              >
                <option value="all">All Tenants (Global)</option>
                {(tenants ?? []).map((t) => (
                  <option key={t.id} value={t.id}>
                    {t.name} ({t.domain})
                  </option>
                ))}
              </select>
            </Box>

            <Chip
              size="small"
              icon={
                <Box
                  component="span"
                  sx={{
                    width: 8,
                    height: 8,
                    borderRadius: '50%',
                    bgcolor: isHealthy ? '#22C55E' : '#EAB308',
                    ml: 1,
                  }}
                />
              }
              label={`Backend: ${healthLoading ? 'Checking...' : health?.status || 'Active'}`}
              sx={{
                bgcolor: isHealthy ? 'rgba(34, 197, 94, 0.15)' : 'rgba(234, 179, 8, 0.15)',
                color: isHealthy ? '#4ADE80' : '#FDE047',
                border: '1px solid rgba(255, 255, 255, 0.1)',
                fontWeight: 600,
              }}
            />

            <Chip
              size="small"
              label="India DPDPA 2023 Compliant"
              sx={{
                bgcolor: 'rgba(255, 255, 255, 0.08)',
                color: '#CBD5E1',
                fontSize: '11px',
                borderRadius: '6px',
              }}
            />

            {authUser && (
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                <Chip
                  size="small"
                  label={effectiveRole}
                  sx={{
                    bgcolor: 'rgba(56, 189, 248, 0.15)',
                    color: '#38BDF8',
                    fontWeight: 700,
                    fontSize: '11px',
                  }}
                />
                <Button
                  size="small"
                  variant="outlined"
                  color="inherit"
                  onClick={handleSignOut}
                  startIcon={<LogoutIcon fontSize="small" />}
                  sx={{
                    borderColor: 'rgba(255, 255, 255, 0.2)',
                    fontSize: '12px',
                    py: 0.4,
                  }}
                >
                  Sign Out
                </Button>
              </Box>
            )}
          </Box>
        </Toolbar>
      </AppBar>

      <Box sx={{ flex: 1, display: 'flex' }}>
        <Box
          component="aside"
          aria-label="Admin Sidebar"
          sx={{
            width: 224,
            flexShrink: 0,
            borderRight: '1px solid rgba(255, 255, 255, 0.08)',
            bgcolor: 'rgba(15, 23, 42, 0.5)',
            display: { xs: 'none', md: 'block' },
          }}
        >
          {navListContent}
        </Box>

        <Drawer
          anchor="left"
          open={mobileSidebarOpen}
          onClose={() => setMobileSidebarOpen(false)}
          sx={{ display: { xs: 'block', md: 'none' } }}
          PaperProps={{ sx: { width: 240, bgcolor: '#0F172A' } }}
        >
          {navListContent}
        </Drawer>

        <Box
          component="main"
          sx={{
            flex: 1,
            p: { xs: 2, md: 4 },
            maxWidth: '1280px',
            mx: 'auto',
            width: '100%',
          }}
        >
          {children}
        </Box>
      </Box>

      <Box
        component="footer"
        sx={{
          borderTop: '1px solid rgba(255, 255, 255, 0.08)',
          py: 2.5,
          px: 4,
          textAlign: 'center',
          fontSize: '12px',
          color: '#94A3B8',
        }}
      >
        © 2026 Golden Hour Safety Platform. Universal Emergency QR & ICE System.
      </Box>
    </Box>
  );
}
