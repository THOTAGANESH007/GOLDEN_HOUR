import { Box, Card, CardContent, Typography } from '@mui/material';
import { API_BASE_URL } from '../../services/apiClient';

export default function DashboardOverview() {
  return (
    <>
      <Box
        sx={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(260px, 1fr))',
          gap: 2.5,
          mb: 4,
        }}
      >
        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="body2" sx={{ color: 'text.secondary', mb: 1 }}>
              Universal Emergency QRs
            </Typography>
            <Typography component="p" variant="h4" sx={{ fontWeight: 800, color: 'text.primary' }}>
              Active
            </Typography>
            <Typography variant="caption" sx={{ color: '#38BDF8', display: 'block', mt: 0.75 }}>
              256-bit AES Encrypted Medical QR Data
            </Typography>
          </CardContent>
        </Card>

        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="body2" sx={{ color: 'text.secondary', mb: 1 }}>
              Statutory Helplines
            </Typography>
            <Typography
              component="p"
              variant="h4"
              sx={{ fontWeight: 800, color: 'text.primary', fontSize: '1.75rem' }}
            >
              112 / 108 / 100
            </Typography>
            <Typography variant="caption" sx={{ color: '#4ADE80', display: 'block', mt: 0.75 }}>
              National Emergency Integration Enabled
            </Typography>
          </CardContent>
        </Card>

        <Card>
          <CardContent sx={{ p: 3 }}>
            <Typography variant="body2" sx={{ color: 'text.secondary', mb: 1 }}>
              Local Docker Services
            </Typography>
            <Typography component="p" variant="h6" sx={{ fontWeight: 700, color: 'text.primary' }}>
              FastAPI + Postgres + Redis
            </Typography>
            <Typography variant="caption" sx={{ color: '#A855F7', display: 'block', mt: 0.75 }}>
              Docker Compose Orchestrated
            </Typography>
          </CardContent>
        </Card>
      </Box>

      <Card component="section" aria-labelledby="dashboard-overview-heading">
        <CardContent sx={{ p: 3.5 }}>
          <Typography id="dashboard-overview-heading" variant="h2" component="h2" sx={{ mb: 1.5 }}>
            Emergency Response & ICE Audit Logs
          </Typography>
          <Typography variant="body2" sx={{ color: 'text.secondary', lineHeight: 1.6, mb: 2.5 }}>
            This administration portal monitors emergency QR interactions, statutory helpline
            alerts, and community forum moderation under the India Digital Personal Data Protection
            Act (DPDPA 2023).
          </Typography>

          <Box
            sx={{
              border: '1px dashed rgba(255, 255, 255, 0.15)',
              borderRadius: '12px',
              p: 3,
              textAlign: 'center',
              color: 'text.secondary',
            }}
          >
            <Typography variant="body2">
              Ready for local dispatch telemetry. Start the backend API at{' '}
              <code>{API_BASE_URL}</code> or open the <strong>Forum</strong> tab in the
              sidebar to moderate community threads.
            </Typography>
          </Box>
        </CardContent>
      </Card>
    </>
  );
}
