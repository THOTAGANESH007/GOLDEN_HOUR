import { useEffect, useState } from 'react';
import { Box, Card, CardContent, Chip, Stack, Typography } from '@mui/material';
import 'leaflet/dist/leaflet.css';
import L from 'leaflet';
import { MapContainer, Marker, Popup, TileLayer } from 'react-leaflet';
import {
  Bar,
  BarChart,
  CartesianGrid,
  Line,
  LineChart,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import {
  AnalyticsOverview,
  fetchAnalyticsOverview,
  fetchScanHeatmap,
  fetchSosStats,
  fetchUserStats,
  ScanHeatmapResponse,
  SosStatsResponse,
  UserStatsResponse,
} from '../../services/analyticsService';

interface DashboardProps {
  initialOverview?: AnalyticsOverview;
  initialSosStats?: SosStatsResponse;
  initialUserStats?: UserStatsResponse;
  initialHeatmap?: ScanHeatmapResponse;
}

const DEFAULT_OVERVIEW: AnalyticsOverview = {
  total_users: 0,
  active_users: 0,
  new_registrations_7d: 0,
  sos_today: 0,
  active_qrs: 0,
  total_scans_30d: 0,
  top_scanned_qrs: [],
};

export default function Dashboard({
  initialOverview,
  initialSosStats,
  initialUserStats,
  initialHeatmap,
}: DashboardProps) {
  const [overview, setOverview] = useState<AnalyticsOverview>(
    initialOverview ?? DEFAULT_OVERVIEW,
  );
  const [sosStats, setSosStats] = useState<SosStatsResponse>(
    initialSosStats ?? { days: 30, total_sos: 0, series: [] },
  );
  const [userStats, setUserStats] = useState<UserStatsResponse>(
    initialUserStats ?? {
      days: 30,
      total_users: 0,
      active_users: 0,
      new_in_period: 0,
      series: [],
    },
  );
  const [heatmap, setHeatmap] = useState<ScanHeatmapResponse>(
    initialHeatmap ?? { days: 30, total_points: 0, points: [] },
  );

  useEffect(() => {
    if (initialOverview && initialSosStats && initialUserStats && initialHeatmap) {
      return;
    }

    let cancelled = false;
    const load = async () => {
      try {
        const [ov, sos, usr, hm] = await Promise.all([
          initialOverview ? Promise.resolve(initialOverview) : fetchAnalyticsOverview(),
          initialSosStats ? Promise.resolve(initialSosStats) : fetchSosStats(30),
          initialUserStats ? Promise.resolve(initialUserStats) : fetchUserStats(30),
          initialHeatmap ? Promise.resolve(initialHeatmap) : fetchScanHeatmap(30),
        ]);
        if (!cancelled) {
          setOverview(ov);
          setSosStats(sos);
          setUserStats(usr);
          setHeatmap(hm);
        }
      } catch {
        // Retain graceful fallback metrics when API is offline
      }
    };
    void load();
    return () => {
      cancelled = true;
    };
  }, [initialOverview, initialSosStats, initialUserStats, initialHeatmap]);

  const mapCenter: [number, number] =
    heatmap.points.length > 0
      ? [heatmap.points[0].latitude, heatmap.points[0].longitude]
      : [20.5937, 78.9629];

  return (
    <Stack spacing={3}>
      {/* Live Analytics KPI Overview Cards */}
      <Box
        sx={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(210px, 1fr))',
          gap: 2.5,
        }}
      >
        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="body2" sx={{ color: 'text.secondary', mb: 0.75 }}>
              Total Users
            </Typography>
            <Typography
              component="p"
              variant="h4"
              data-testid="metric-total-users"
              sx={{ fontWeight: 800, color: 'text.primary' }}
            >
              {overview.total_users}
            </Typography>
            <Typography variant="caption" sx={{ color: '#38BDF8', display: 'block', mt: 0.5 }}>
              Active: {overview.active_users} (+{overview.new_registrations_7d} this week)
            </Typography>
          </CardContent>
        </Card>

        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="body2" sx={{ color: 'text.secondary', mb: 0.75 }}>
              SOS Today
            </Typography>
            <Typography
              component="p"
              variant="h4"
              data-testid="metric-sos-today"
              sx={{ fontWeight: 800, color: '#EF4444' }}
            >
              {overview.sos_today}
            </Typography>
            <Typography variant="caption" sx={{ color: 'text.secondary', display: 'block', mt: 0.5 }}>
              30-day alerts: {sosStats.total_sos}
            </Typography>
          </CardContent>
        </Card>

        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="body2" sx={{ color: 'text.secondary', mb: 0.75 }}>
              Active QRs
            </Typography>
            <Typography
              component="p"
              variant="h4"
              data-testid="metric-active-qrs"
              sx={{ fontWeight: 800, color: '#4ADE80' }}
            >
              {overview.active_qrs}
            </Typography>
            <Typography variant="caption" sx={{ color: 'text.secondary', display: 'block', mt: 0.5 }}>
              30-day scans: {overview.total_scans_30d}
            </Typography>
          </CardContent>
        </Card>

        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="body2" sx={{ color: 'text.secondary', mb: 0.75 }}>
              Universal Emergency QRs
            </Typography>
            <Typography component="p" variant="h5" sx={{ fontWeight: 800, color: 'text.primary' }}>
              Active · 112 / 108 / 100
            </Typography>
            <Typography variant="caption" sx={{ color: '#A855F7', display: 'block', mt: 0.5 }}>
              AES-256 Encrypted · FastAPI + Redis
            </Typography>
          </CardContent>
        </Card>
      </Box>

      {/* Recharts Analytics Grid */}
      <Box
        sx={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(340px, 1fr))',
          gap: 2.5,
        }}
      >
        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="h2" component="h2" sx={{ mb: 2, fontSize: '1.05rem' }}>
              SOS Alerts Over Time (Last {sosStats.days} Days)
            </Typography>
            <Box sx={{ overflowX: 'auto' }} data-testid="sos-line-chart">
              <LineChart width={460} height={220} data={sosStats.series}>
                <CartesianGrid strokeDasharray="3 3" stroke="rgba(255,255,255,0.1)" />
                <XAxis dataKey="date" stroke="#94A3B8" fontSize={11} />
                <YAxis stroke="#94A3B8" fontSize={11} allowDecimals={false} />
                <Tooltip />
                <Line
                  type="monotone"
                  dataKey="count"
                  name="SOS Triggers"
                  stroke="#DC2626"
                  strokeWidth={2.5}
                  dot={{ r: 3 }}
                />
              </LineChart>
            </Box>
          </CardContent>
        </Card>

        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="h2" component="h2" sx={{ mb: 2, fontSize: '1.05rem' }}>
              New User Registrations (Last {userStats.days} Days)
            </Typography>
            <Box sx={{ overflowX: 'auto' }} data-testid="user-bar-chart">
              <BarChart width={460} height={220} data={userStats.series}>
                <CartesianGrid strokeDasharray="3 3" stroke="rgba(255,255,255,0.1)" />
                <XAxis dataKey="date" stroke="#94A3B8" fontSize={11} />
                <YAxis stroke="#94A3B8" fontSize={11} allowDecimals={false} />
                <Tooltip />
                <Bar
                  dataKey="count"
                  name="New Registrations"
                  fill="#38BDF8"
                  radius={[4, 4, 0, 0]}
                />
              </BarChart>
            </Box>
          </CardContent>
        </Card>
      </Box>

      {/* Scan Location Heat Map & Top Scanned QRs */}
      <Box
        sx={{
          display: 'grid',
          gridTemplateColumns: { xs: '1fr', lg: '2fr 1fr' },
          gap: 2.5,
        }}
      >
        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="h2" component="h2" sx={{ mb: 2, fontSize: '1.05rem' }}>
              QR Scan Location Heat Map
            </Typography>
            <Box
              data-testid="scan-heatmap-container"
              sx={{ height: 280, borderRadius: 2, overflow: 'hidden' }}
            >
              <MapContainer
                center={mapCenter}
                zoom={heatmap.points.length > 0 ? 5 : 4}
                style={{ height: '100%', width: '100%' }}
              >
                <TileLayer
                  attribution="&copy; OpenStreetMap contributors"
                  url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
                />
                {heatmap.points.map((pt, idx) => {
                  const diameter = Math.min(44, 16 + pt.weight * 4);
                  const heatIcon = L.divIcon({
                    className: 'gh-heat-marker',
                    html: `<div style="width:${diameter}px;height:${diameter}px;border-radius:50%;background:rgba(239,68,68,0.55);border:2px solid #DC2626;"></div>`,
                    iconSize: [diameter, diameter],
                    iconAnchor: [diameter / 2, diameter / 2],
                  });
                  return (
                    <Marker
                      key={`${pt.latitude}-${pt.longitude}-${idx}`}
                      position={[pt.latitude, pt.longitude]}
                      icon={heatIcon}
                    >
                      <Popup>
                        {pt.location_area || 'Scan Area'}: {pt.weight} scan(s)
                      </Popup>
                    </Marker>
                  );
                })}
              </MapContainer>
            </Box>
          </CardContent>
        </Card>

        <Card component="section" aria-labelledby="dashboard-overview-heading">
          <CardContent sx={{ p: 3 }}>
            <Typography id="dashboard-overview-heading" variant="h2" component="h2" sx={{ mb: 1.5, fontSize: '1.05rem' }}>
              Emergency Response & ICE Audit Logs
            </Typography>
            <Typography variant="body2" sx={{ color: 'text.secondary', lineHeight: 1.6, mb: 2 }}>
              Telemetry tracks anonymized scan heat zones and encrypted QR volume under India DPDPA 2023.
            </Typography>

            <Typography component="h3" variant="subtitle2" sx={{ mb: 1 }}>
              Top Scanned QRs (Anonymized)
            </Typography>
            {overview.top_scanned_qrs.length === 0 ? (
              <Typography variant="caption" sx={{ color: 'text.secondary' }}>
                No QR scans recorded in the last 30 days.
              </Typography>
            ) : (
              <Stack spacing={1}>
                {overview.top_scanned_qrs.map((item) => (
                  <Box
                    key={item.qr_uid}
                    sx={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      py: 0.75,
                      px: 1.25,
                      borderRadius: 1.5,
                      bgcolor: 'rgba(15, 23, 42, 0.5)',
                    }}
                  >
                    <code>{item.qr_uid}</code>
                    <Chip label={`${item.scan_count} scans`} size="small" color="secondary" />
                  </Box>
                ))}
              </Stack>
            )}
          </CardContent>
        </Card>
      </Box>
    </Stack>
  );
}
