import { FormEvent, useState } from 'react';
import {
  downloadAdminReport,
  ExportFormat,
  ReportDownloadOptions,
  ReportType,
} from '../../services/reportService';
import { API_BASE_URL } from '../../services/apiClient';

interface ReportGeneratorProps {
  apiBaseUrl?: string;
  authToken?: string;
  tenantId?: string;
  onDownload?: (options: ReportDownloadOptions) => Promise<string>;
}

const REPORT_TYPE_OPTIONS: Array<{ value: ReportType; label: string; description: string }> = [
  {
    value: 'sos',
    label: 'SOS Events',
    description: 'Emergency QR scan incidents, dispatch channels, and false alarm logs.',
  },
  {
    value: 'response-times',
    label: 'Response Times',
    description: 'Notification channel dispatch latency tier analysis and fallback rates.',
  },
  {
    value: 'users',
    label: 'User Growth',
    description: 'Daily anonymized new signups, DPDPA consent rates, and cumulative growth.',
  },
  {
    value: 'devices',
    label: 'Device Statistics',
    description: 'Wear OS / Apple Watch integrations paired with responder scanner devices.',
  },
];

export default function ReportGenerator({
  apiBaseUrl = API_BASE_URL,
  authToken,
  tenantId,
  onDownload,
}: ReportGeneratorProps) {
  const [reportType, setReportType] = useState<ReportType>('sos');
  const [format, setFormat] = useState<ExportFormat>('csv');
  const [startDate, setStartDate] = useState('');
  const [endDate, setEndDate] = useState('');
  const [downloading, setDownloading] = useState(false);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  const selectedMeta =
    REPORT_TYPE_OPTIONS.find((opt) => opt.value === reportType) ??
    REPORT_TYPE_OPTIONS[0];

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    if (startDate && endDate && startDate > endDate) {
      setError('Start date must be on or before End date.');
      return;
    }

    setDownloading(true);
    setError(null);
    setStatusMessage(null);

    const options: ReportDownloadOptions = {
      reportType,
      format,
      start: startDate || undefined,
      end: endDate || undefined,
      apiBaseUrl,
      authToken,
      tenantId,
    };

    try {
      const downloader = onDownload ?? downloadAdminReport;
      const filename = await downloader(options);
      setStatusMessage(`Downloaded ${filename} successfully.`);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Unable to export report.');
    } finally {
      setDownloading(false);
    }
  };

  return (
    <section
      aria-label="Advanced Reporting & Export"
      style={{
        background: '#1E293B',
        borderRadius: '16px',
        padding: '24px',
        border: '1px solid rgba(255, 255, 255, 0.08)',
        maxWidth: '720px',
      }}
    >
      <h2 style={{ margin: '0 0 6px', fontSize: '20px', fontWeight: 700, color: '#F8FAFC' }}>
        Advanced Reporting & Export
      </h2>
      <p style={{ margin: '0 0 20px', fontSize: '13px', color: '#94A3B8' }}>
        Generate PII-safe CSV or Excel (XLSX) compliance and telemetry reports across emergency scans, response tiers, users, and devices.
      </p>

      {statusMessage && (
        <div
          role="status"
          style={{
            marginBottom: '16px',
            padding: '10px 14px',
            borderRadius: '8px',
            background: 'rgba(34, 197, 94, 0.15)',
            color: '#4ADE80',
            fontSize: '13px',
          }}
        >
          {statusMessage}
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

      <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '18px' }}>
        <div>
          <label
            htmlFor="report-type-select"
            style={{ display: 'block', fontSize: '13px', fontWeight: 600, color: '#CBD5E1', marginBottom: '6px' }}
          >
            Report Type
          </label>
          <select
            id="report-type-select"
            aria-label="Report Type"
            value={reportType}
            onChange={(e) => setReportType(e.target.value as ReportType)}
            style={{
              width: '100%',
              padding: '10px 12px',
              borderRadius: '8px',
              border: '1px solid rgba(255, 255, 255, 0.15)',
              background: '#0F172A',
              color: '#F8FAFC',
              fontSize: '14px',
            }}
          >
            {REPORT_TYPE_OPTIONS.map((opt) => (
              <option key={opt.value} value={opt.value}>
                {opt.label}
              </option>
            ))}
          </select>
          <div style={{ fontSize: '12px', color: '#94A3B8', marginTop: '6px' }}>
            {selectedMeta.description}
          </div>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px' }}>
          <div>
            <label
              htmlFor="report-start-date"
              style={{ display: 'block', fontSize: '13px', fontWeight: 600, color: '#CBD5E1', marginBottom: '6px' }}
            >
              Start Date
            </label>
            <input
              id="report-start-date"
              aria-label="Start Date"
              type="date"
              value={startDate}
              onChange={(e) => setStartDate(e.target.value)}
              style={{
                width: '100%',
                padding: '10px 12px',
                borderRadius: '8px',
                border: '1px solid rgba(255, 255, 255, 0.15)',
                background: '#0F172A',
                color: '#F8FAFC',
                fontSize: '13px',
                boxSizing: 'border-box',
              }}
            />
          </div>

          <div>
            <label
              htmlFor="report-end-date"
              style={{ display: 'block', fontSize: '13px', fontWeight: 600, color: '#CBD5E1', marginBottom: '6px' }}
            >
              End Date
            </label>
            <input
              id="report-end-date"
              aria-label="End Date"
              type="date"
              value={endDate}
              onChange={(e) => setEndDate(e.target.value)}
              style={{
                width: '100%',
                padding: '10px 12px',
                borderRadius: '8px',
                border: '1px solid rgba(255, 255, 255, 0.15)',
                background: '#0F172A',
                color: '#F8FAFC',
                fontSize: '13px',
                boxSizing: 'border-box',
              }}
            />
          </div>
        </div>

        <div>
          <label
            htmlFor="report-format-select"
            style={{ display: 'block', fontSize: '13px', fontWeight: 600, color: '#CBD5E1', marginBottom: '6px' }}
          >
            Export Format
          </label>
          <select
            id="report-format-select"
            aria-label="Export Format"
            value={format}
            onChange={(e) => setFormat(e.target.value as ExportFormat)}
            style={{
              width: '100%',
              padding: '10px 12px',
              borderRadius: '8px',
              border: '1px solid rgba(255, 255, 255, 0.15)',
              background: '#0F172A',
              color: '#F8FAFC',
              fontSize: '14px',
            }}
          >
            <option value="csv">CSV (.csv)</option>
            <option value="xlsx">Excel (.xlsx)</option>
          </select>
        </div>

        <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
          <button
            type="submit"
            disabled={downloading}
            style={{
              padding: '10px 18px',
              borderRadius: '8px',
              border: 'none',
              background: '#DC2626',
              color: '#FFFFFF',
              fontWeight: 600,
              fontSize: '13px',
              cursor: downloading ? 'not-allowed' : 'pointer',
            }}
          >
            {downloading ? 'Generating Report...' : 'Download Report'}
          </button>
        </div>
      </form>
    </section>
  );
}

