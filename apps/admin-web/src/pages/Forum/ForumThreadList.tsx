import { useState, useEffect } from 'react';
import { API_BASE_URL } from '../../services/apiClient';

export interface ForumThreadItem {
  id: string;
  author_id: string;
  title: string;
  category: string;
  is_locked: boolean;
  post_count: number;
  created_at: string;
}

interface ForumThreadListProps {
  threads?: ForumThreadItem[];
  apiBaseUrl?: string;
  onSelectThread: (threadId: string) => void;
}

export default function ForumThreadList({
  threads: initialThreads,
  apiBaseUrl = API_BASE_URL,
  onSelectThread,
}: ForumThreadListProps) {
  const [threads, setThreads] = useState<ForumThreadItem[]>(initialThreads ?? []);
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(!initialThreads);
  const [wsConnected, setWsConnected] = useState(false);

  useEffect(() => {
    if (initialThreads) {
      setThreads(initialThreads);
      setLoading(false);
      return;
    }

    const fetchThreads = async () => {
      setLoading(true);
      try {
        const q = search.trim() ? `?search=${encodeURIComponent(search.trim())}` : '';
        const res = await fetch(`${apiBaseUrl}/forum/threads${q}`);
        if (res.ok) {
          const data = await res.json();
          setThreads(data.items ?? []);
        }
      } catch {
        // Keep current state when offline
      } finally {
        setLoading(false);
      }
    };

    fetchThreads();
  }, [apiBaseUrl, initialThreads, search]);

  useEffect(() => {
    if (typeof WebSocket === 'undefined') return;
    let ws: WebSocket | null = null;
    try {
      const wsUrl = apiBaseUrl.replace(/^http/, 'ws').replace(/\/api\/v1$/, '') + '/ws/forum';
      ws = new WebSocket(wsUrl);
      ws.onopen = () => setWsConnected(true);
      ws.onclose = () => setWsConnected(false);
      ws.onmessage = (evt) => {
        try {
          const msg = JSON.parse(evt.data);
          if (msg.type === 'thread_created' && msg.thread) {
            setThreads((prev) => [msg.thread, ...prev.filter((t) => t.id !== msg.thread.id)]);
          }
        } catch {
          // Ignore malformed WS frames
        }
      };
    } catch {
      setWsConnected(false);
    }
    return () => {
      ws?.close();
    };
  }, [apiBaseUrl]);

  const visibleThreads = initialThreads
    ? threads.filter((t) =>
        t.title.toLowerCase().includes(search.trim().toLowerCase()),
      )
    : threads;

  return (
    <div>
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          gap: '12px',
          marginBottom: '18px',
          flexWrap: 'wrap',
        }}
      >
        <div>
          <h2 style={{ margin: 0, fontSize: '20px', fontWeight: 700 }}>Community Forum Threads</h2>
          <div style={{ fontSize: '12px', color: '#94A3B8', marginTop: '4px' }}>
            Real-time sync (/ws/forum): {wsConnected ? 'Live' : 'Polling/Standby'}
          </div>
        </div>
        <input
          type="search"
          aria-label="Search threads"
          placeholder="Search threads..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          style={{
            padding: '8px 14px',
            borderRadius: '8px',
            border: '1px solid rgba(255,255,255,0.15)',
            background: '#0F172A',
            color: '#F8FAFC',
            minWidth: '240px',
          }}
        />
      </div>

      {loading ? (
        <div style={{ color: '#94A3B8', padding: '20px' }}>Loading discussions...</div>
      ) : visibleThreads.length === 0 ? (
        <div style={{ color: '#94A3B8', padding: '20px' }}>No matching forum threads found.</div>
      ) : (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
          {visibleThreads.map((thread) => (
            <button
              key={thread.id}
              type="button"
              onClick={() => onSelectThread(thread.id)}
              style={{
                textAlign: 'left',
                background: '#1E293B',
                border: '1px solid rgba(255,255,255,0.08)',
                borderRadius: '12px',
                padding: '16px',
                cursor: 'pointer',
                color: '#F8FAFC',
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <span style={{ fontWeight: 700, fontSize: '15px' }}>{thread.title}</span>
                <span
                  style={{
                    fontSize: '12px',
                    padding: '3px 8px',
                    borderRadius: '9999px',
                    background: 'rgba(56, 189, 248, 0.15)',
                    color: '#38BDF8',
                  }}
                >
                  {thread.post_count} posts
                </span>
              </div>
              <div style={{ fontSize: '12px', color: '#94A3B8', marginTop: '6px' }}>
                Category: {thread.category} {thread.is_locked ? '• Locked' : ''}
              </div>
            </button>
          ))}
        </div>
      )}
    </div>
  );
}

