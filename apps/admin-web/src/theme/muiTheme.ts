import { createTheme } from '@mui/material/styles';

export const goldenHourAdminTheme = createTheme({
  palette: {
    mode: 'dark',
    primary: {
      main: '#DC2626',
      dark: '#991B1B',
      light: '#EF4444',
      contrastText: '#FFFFFF',
    },
    secondary: {
      main: '#38BDF8',
      contrastText: '#0B1120',
    },
    success: {
      main: '#22C55E',
      light: '#4ADE80',
    },
    warning: {
      main: '#EAB308',
      light: '#FDE047',
    },
    background: {
      default: '#0B1120',
      paper: '#1E293B',
    },
    text: {
      primary: '#F8FAFC',
      secondary: '#94A3B8',
    },
    divider: 'rgba(255, 255, 255, 0.1)',
  },
  typography: {
    fontFamily:
      "'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif",
    h1: {
      fontSize: '1.125rem',
      fontWeight: 700,
      letterSpacing: '-0.3px',
    },
    h2: {
      fontSize: '1.25rem',
      fontWeight: 700,
    },
    button: {
      textTransform: 'none',
      fontWeight: 600,
    },
  },
  shape: {
    borderRadius: 12,
  },
  components: {
    MuiPaper: {
      styleOverrides: {
        root: {
          backgroundImage: 'none',
        },
      },
    },
    MuiCard: {
      styleOverrides: {
        root: {
          backgroundColor: '#1E293B',
          border: '1px solid rgba(255, 255, 255, 0.08)',
          borderRadius: 16,
        },
      },
    },
  },
});
