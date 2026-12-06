import { useEffect, useMemo, useState } from 'react';
import {
  Alert,
  Box,
  Button,
  Card,
  CardContent,
  Chip,
  Stack,
  TextField,
  Typography,
} from '@mui/material';
import { DataGrid, GridColDef } from '@mui/x-data-grid';
import UserEditModal from '../../components/UserEditModal';
import {
  AdminUserItem,
  AdminUserStats,
  AdminUserUpdatePayload,
  fetchUsers,
  fetchUserStats,
  softDeleteAdminUser,
} from '../../services/userService';

interface UserListProps {
  initialUsers?: AdminUserItem[];
  initialStats?: AdminUserStats;
  onSelectUser?: (userId: string) => void;
  onSubmitUpdate?: (
    userId: string,
    payload: AdminUserUpdatePayload,
  ) => Promise<AdminUserItem>;
  onDeleteUser?: (userId: string) => Promise<void>;
}

export default function UserList({
  initialUsers,
  initialStats,
  onSelectUser,
  onSubmitUpdate,
  onDeleteUser,
}: UserListProps) {
  const [users, setUsers] = useState<AdminUserItem[]>(initialUsers ?? []);
  const [stats, setStats] = useState<AdminUserStats>(
    initialStats ?? { total_users: initialUsers?.length ?? 0, active_users: 0, new_this_week: 0 },
  );
  const [loading, setLoading] = useState(initialUsers === undefined);
  const [error, setError] = useState<string | null>(null);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('ALL');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'inactive'>('all');
  const [editingUser, setEditingUser] = useState<AdminUserItem | null>(null);

  useEffect(() => {
    if (initialUsers !== undefined) {
      setUsers(initialUsers);
      setStats(
        initialStats ?? {
          total_users: initialUsers.length,
          active_users: initialUsers.filter((u) => u.is_active).length,
          new_this_week: initialUsers.length,
        },
      );
      setLoading(false);
      return;
    }

    let cancelled = false;
    const load = async () => {
      setLoading(true);
      setError(null);
      try {
        const [listRes, statsRes] = await Promise.all([
          fetchUsers({ page: 1, page_size: 50 }),
          fetchUserStats(),
        ]);
        if (!cancelled) {
          setUsers(listRes.items);
          setStats(statsRes);
        }
      } catch {
        if (!cancelled) {
          setError('Unable to load user directory from backend.');
        }
      } finally {
        if (!cancelled) setLoading(false);
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [initialUsers, initialStats]);

  const filteredUsers = useMemo(() => {
    const q = search.trim().toLowerCase();
    return users.filter((u) => {
      if (roleFilter !== 'ALL' && u.role.toUpperCase() !== roleFilter) {
        return false;
      }
      if (statusFilter === 'active' && !u.is_active) return false;
      if (statusFilter === 'inactive' && u.is_active) return false;
      if (!q) return true;
      return (
        (u.email || '').toLowerCase().includes(q) ||
        (u.phone || '').toLowerCase().includes(q) ||
        (u.full_name || '').toLowerCase().includes(q)
      );
    });
  }, [users, search, roleFilter, statusFilter]);

  const handleSoftDelete = async (user: AdminUserItem) => {
    try {
      if (onDeleteUser) {
        await onDeleteUser(user.id);
      } else {
        await softDeleteAdminUser(user.id);
      }
      setUsers((prev) => prev.filter((u) => u.id !== user.id));
    } catch {
      setError('Failed to soft-delete user.');
    }
  };

  const columns: GridColDef<AdminUserItem>[] = [
    {
      field: 'full_name',
      headerName: 'Name',
      flex: 1,
      minWidth: 150,
      valueGetter: (_value, row) => row.full_name || '—',
    },
    {
      field: 'email',
      headerName: 'Email / Phone',
      flex: 1.2,
      minWidth: 190,
      valueGetter: (_value, row) => row.email || row.phone || '—',
    },
    {
      field: 'role',
      headerName: 'Role',
      width: 140,
      renderCell: (params) => (
        <Chip label={params.row.role} size="small" color="secondary" variant="outlined" />
      ),
    },
    {
      field: 'is_active',
      headerName: 'Status',
      width: 120,
      renderCell: (params) => (
        <Chip
          label={params.row.is_active ? 'Active' : 'Inactive'}
          size="small"
          color={params.row.is_active ? 'success' : 'warning'}
        />
      ),
    },
    {
      field: 'actions',
      headerName: 'Actions',
      width: 230,
      sortable: false,
      filterable: false,
      renderCell: (params) => (
        <Stack direction="row" spacing={1} alignItems="center" sx={{ height: '100%' }}>
          {onSelectUser && (
            <Button size="small" variant="text" onClick={() => onSelectUser(params.row.id)}>
              View
            </Button>
          )}
          <Button
            size="small"
            variant="outlined"
            onClick={() => setEditingUser(params.row)}
          >
            Edit
          </Button>
          <Button
            size="small"
            variant="outlined"
            color="error"
            onClick={() => handleSoftDelete(params.row)}
          >
            Delete
          </Button>
        </Stack>
      ),
    },
  ];

  return (
    <Box>
      <Typography variant="h2" component="h2" sx={{ mb: 2.5 }}>
        User Management
      </Typography>

      <Box
        sx={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))',
          gap: 2,
          mb: 3,
        }}
      >
        <Card>
          <CardContent>
            <Typography variant="caption" sx={{ color: 'text.secondary' }}>
              Total Users
            </Typography>
            <Typography component="p" variant="h5" sx={{ fontWeight: 700, mt: 0.5 }}>
              {stats.total_users}
            </Typography>
          </CardContent>
        </Card>
        <Card>
          <CardContent>
            <Typography variant="caption" sx={{ color: 'text.secondary' }}>
              Active Users
            </Typography>
            <Typography component="p" variant="h5" sx={{ fontWeight: 700, mt: 0.5, color: '#4ADE80' }}>
              {stats.active_users}
            </Typography>
          </CardContent>
        </Card>
        <Card>
          <CardContent>
            <Typography variant="caption" sx={{ color: 'text.secondary' }}>
              New This Week
            </Typography>
            <Typography component="p" variant="h5" sx={{ fontWeight: 700, mt: 0.5, color: '#38BDF8' }}>
              {stats.new_this_week}
            </Typography>
          </CardContent>
        </Card>
      </Box>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} role="alert">
          {error}
        </Alert>
      )}

      <Card>
        <CardContent sx={{ p: 2.5 }}>
          <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2} sx={{ mb: 2.5 }}>
            <TextField
              id="user-search-input"
              label="Search users"
              size="small"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Name, email, or phone"
              sx={{ flex: 1 }}
            />
            <TextField
              id="user-role-filter"
              select
              label="Filter Role"
              size="small"
              value={roleFilter}
              onChange={(e) => setRoleFilter(e.target.value)}
              SelectProps={{ native: true }}
              sx={{ minWidth: 150 }}
            >
              <option value="ALL">All Roles</option>
              <option value="USER">USER</option>
              <option value="VIEWER">VIEWER</option>
              <option value="MANAGER">MANAGER</option>
              <option value="SUPER_ADMIN">SUPER_ADMIN</option>
            </TextField>
            <TextField
              id="user-status-filter"
              select
              label="Status Filter"
              size="small"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value as 'all' | 'active' | 'inactive')}
              SelectProps={{ native: true }}
              sx={{ minWidth: 140 }}
            >
              <option value="all">All</option>
              <option value="active">Active</option>
              <option value="inactive">Inactive</option>
            </TextField>
          </Stack>

          <DataGrid
            rows={filteredUsers}
            columns={columns}
            loading={loading}
            autoHeight
            disableVirtualization
            disableRowSelectionOnClick
            pageSizeOptions={[10, 20, 50]}
            initialState={{
              pagination: { paginationModel: { pageSize: 10, page: 0 } },
            }}
            sx={{
              border: '1px solid rgba(255, 255, 255, 0.1)',
              color: 'text.primary',
              '& .MuiDataGrid-cell': {
                borderColor: 'rgba(255, 255, 255, 0.08)',
              },
              '& .MuiDataGrid-columnHeaders': {
                bgcolor: 'rgba(15, 23, 42, 0.7)',
              },
            }}
          />
        </CardContent>
      </Card>

      <UserEditModal
        open={Boolean(editingUser)}
        user={editingUser}
        onClose={() => setEditingUser(null)}
        onSubmitUpdate={onSubmitUpdate}
        onSaved={(updated) => {
          setUsers((prev) => prev.map((u) => (u.id === updated.id ? updated : u)));
        }}
      />
    </Box>
  );
}
