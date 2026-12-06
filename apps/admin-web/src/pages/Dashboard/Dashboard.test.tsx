import '@testing-library/jest-dom/vitest';
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import Dashboard from './Dashboard';

const MOCK_OVERVIEW = {
  total_users: 245,
  active_users: 210,
  new_registrations_7d: 18,
  sos_today: 7,
  active_qrs: 190,
  total_scans_30d: 430,
  top_scanned_qrs: [{ qr_uid: 'GHTOP001', scan_count: 14 }],
};

const MOCK_SOS = {
  days: 30,
  total_sos: 12,
  series: [
    { date: '2026-12-05', count: 5 },
    { date: '2026-12-06', count: 7 },
  ],
};

const MOCK_USER_STATS = {
  days: 30,
  total_users: 245,
  active_users: 210,
  new_in_period: 18,
  series: [
    { date: '2026-12-05', count: 8 },
    { date: '2026-12-06', count: 10 },
  ],
};

const MOCK_HEATMAP = {
  days: 30,
  total_points: 1,
  points: [
    {
      latitude: 12.972,
      longitude: 77.595,
      weight: 4,
      location_area: 'Bengaluru',
    },
  ],
};

describe('Admin Panel Phase 6 — Analytics Dashboard UI', () => {
  it('overview cards display exact metric numbers from API data', () => {
    render(
      <Dashboard
        initialOverview={MOCK_OVERVIEW}
        initialSosStats={MOCK_SOS}
        initialUserStats={MOCK_USER_STATS}
        initialHeatmap={MOCK_HEATMAP}
      />,
    );

    expect(screen.getByTestId('metric-total-users')).toHaveTextContent('245');
    expect(screen.getByTestId('metric-sos-today')).toHaveTextContent('7');
    expect(screen.getByTestId('metric-active-qrs')).toHaveTextContent('190');
    expect(screen.getByText('GHTOP001')).toBeInTheDocument();
  });

  it('Dashboard.tsx renders Recharts line & bar charts and Leaflet heatmap with mock data', () => {
    render(
      <Dashboard
        initialOverview={MOCK_OVERVIEW}
        initialSosStats={MOCK_SOS}
        initialUserStats={MOCK_USER_STATS}
        initialHeatmap={MOCK_HEATMAP}
      />,
    );

    expect(screen.getByTestId('sos-line-chart')).toBeInTheDocument();
    expect(screen.getByTestId('user-bar-chart')).toBeInTheDocument();
    expect(screen.getByTestId('scan-heatmap-container')).toBeInTheDocument();
    expect(screen.getByText('SOS Alerts Over Time (Last 30 Days)')).toBeInTheDocument();
    expect(screen.getByText('New User Registrations (Last 30 Days)')).toBeInTheDocument();
  });
});
