import { useState, useEffect } from 'react';
import ReactMarkdown from 'react-markdown';
import PostEditor from '../../components/PostEditor';
import { API_BASE_URL, authHeaders } from '../../services/apiClient';

export interface ForumPostItem {
  id: string;
  thread_id: string;
  author_id: string;
  content: string;
  is_edited: boolean;
  created_at: string;
}

export interface ForumThreadDetailData {
  id: string;
  title: string;
  category: string;
  is_locked: boolean;
  posts: ForumPostItem[];
}

interface ForumThreadDetailProps {
  threadId: string;
  initialThread?: ForumThreadDetailData;
  apiBaseUrl?: string;
  onBack: () => void;
  onDeletePost?: (postId: string) => Promise<void> | void;
  onEditPost?: (postId: string, content: string) => Promise<void> | void;
  onAddPost?: (threadId: string, content: string) => Promise<ForumPostItem | void> | void;
  onBanUser?: (userId: string) => Promise<void> | void;
}

export default function ForumThreadDetail({
  threadId,
  initialThread,
  apiBaseUrl = API_BASE_URL,
  onBack,
  onDeletePost,
  onEditPost,
  onAddPost,
  onBanUser,
}: ForumThreadDetailProps) {
  const [thread, setThread] = useState<ForumThreadDetailData | null>(initialThread ?? null);
  const [editingPostId, setEditingPostId] = useState<string | null>(null);

  useEffect(() => {
    if (initialThread) {
      setThread(initialThread);
      return;
    }

    const load = async () => {
      try {
        const res = await fetch(`${apiBaseUrl}/forum/threads/${threadId}`);
        if (res.ok) {
          const data = await res.json();
          setThread(data);
        }
      } catch {
        // Ignore network errors
      }
    };
    load();
  }, [apiBaseUrl, initialThread, threadId]);

  useEffect(() => {
    if (typeof WebSocket === 'undefined') return;
    let ws: WebSocket | null = null;
    try {
      const wsUrl = apiBaseUrl.replace(/^http/, 'ws').replace(/\/api\/v1$/, '') + '/ws/forum';
      ws = new WebSocket(wsUrl);
      ws.onmessage = (evt) => {
        try {
          const msg = JSON.parse(evt.data);
          if (msg.thread_id !== threadId) return;
          if (msg.type === 'post_created' && msg.post) {
            setThread((prev) =>
              prev
                ? { ...prev, posts: [...prev.posts.filter((p) => p.id !== msg.post.id), msg.post] }
                : prev,
            );
          } else if (msg.type === 'post_updated' && msg.post) {
            setThread((prev) =>
              prev
                ? {
                    ...prev,
                    posts: prev.posts.map((p) => (p.id === msg.post.id ? msg.post : p)),
                  }
                : prev,
            );
          } else if (msg.type === 'post_deleted' && msg.post_id) {
            setThread((prev) =>
              prev ? { ...prev, posts: prev.posts.filter((p) => p.id !== msg.post_id) } : prev,
            );
          }
        } catch {
          // Ignore malformed WS events
        }
      };
    } catch {
      // Ignore WS errors in restricted environments
    }
    return () => {
      ws?.close();
    };
  }, [apiBaseUrl, threadId]);

  const handleReplySubmit = async (content: string) => {
    if (onAddPost) {
      const added = await onAddPost(threadId, content);
      if (added) {
        setThread((prev) => (prev ? { ...prev, posts: [...prev.posts, added] } : prev));
      }
      return;
    }

    const res = await fetch(`${apiBaseUrl}/forum/threads/${threadId}/posts`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...authHeaders() },
      body: JSON.stringify({ content }),
    });
    if (res.ok) {
      const created: ForumPostItem = await res.json();
      setThread((prev) => (prev ? { ...prev, posts: [...prev.posts, created] } : prev));
    }
  };

  const handleDelete = async (postId: string) => {
    if (onDeletePost) {
      await onDeletePost(postId);
    } else {
      const res = await fetch(`${apiBaseUrl}/admin/forum/posts/${postId}`, {
        method: 'DELETE',
        headers: authHeaders(),
      });
      if (!res.ok) return;
    }
    setThread((prev) =>
      prev ? { ...prev, posts: prev.posts.filter((p) => p.id !== postId) } : prev,
    );
  };

  const handleEdit = async (postId: string, content: string) => {
    if (onEditPost) {
      await onEditPost(postId, content);
    } else {
      const res = await fetch(`${apiBaseUrl}/admin/forum/posts/${postId}`, {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json', ...authHeaders() },
        body: JSON.stringify({ content }),
      });
      if (!res.ok) return;
    }
    setThread((prev) =>
      prev
        ? {
            ...prev,
            posts: prev.posts.map((p) =>
              p.id === postId ? { ...p, content, is_edited: true } : p,
            ),
          }
        : prev,
    );
    setEditingPostId(null);
  };

  const handleBan = async (userId: string) => {
    if (onBanUser) {
      await onBanUser(userId);
    } else {
      await fetch(`${apiBaseUrl}/admin/forum/users/${userId}/ban`, {
        method: 'POST',
        headers: authHeaders(),
      });
    }
  };

  return (
    <div>
      <button
        type="button"
        onClick={onBack}
        style={{
          background: 'transparent',
          color: '#94A3B8',
          border: '1px solid rgba(255,255,255,0.15)',
          borderRadius: '8px',
          padding: '6px 12px',
          marginBottom: '16px',
          cursor: 'pointer',
        }}
      >
        ← Back to Threads
      </button>

      {!thread ? (
        <div style={{ color: '#94A3B8' }}>Loading thread detail...</div>
      ) : (
        <>
          <h2 style={{ margin: '0 0 16px 0', fontSize: '22px' }}>{thread.title}</h2>
          <div style={{ display: 'flex', flexDirection: 'column', gap: '12px', marginBottom: '20px' }}>
            {thread.posts.map((post) => (
              <div
                key={post.id}
                style={{
                  background: '#1E293B',
                  border: '1px solid rgba(255,255,255,0.08)',
                  borderRadius: '12px',
                  padding: '16px',
                }}
              >
                <div
                  style={{
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    marginBottom: '8px',
                  }}
                >
                  <span style={{ fontSize: '12px', color: '#94A3B8' }}>
                    Author: {post.author_id} {post.is_edited ? '• Edited' : ''}
                  </span>
                  <div style={{ display: 'flex', gap: '8px' }}>
                    <button
                      type="button"
                      onClick={() => setEditingPostId(post.id)}
                      style={{
                        background: 'rgba(56,189,248,0.15)',
                        color: '#38BDF8',
                        border: 'none',
                        borderRadius: '6px',
                        padding: '4px 8px',
                        cursor: 'pointer',
                        fontSize: '12px',
                      }}
                    >
                      Edit
                    </button>
                    <button
                      type="button"
                      onClick={() => handleDelete(post.id)}
                      style={{
                        background: 'rgba(239,68,68,0.15)',
                        color: '#F87171',
                        border: 'none',
                        borderRadius: '6px',
                        padding: '4px 8px',
                        cursor: 'pointer',
                        fontSize: '12px',
                      }}
                    >
                      Delete Post
                    </button>
                    <button
                      type="button"
                      onClick={() => handleBan(post.author_id)}
                      style={{
                        background: 'rgba(234,179,8,0.15)',
                        color: '#FACC15',
                        border: 'none',
                        borderRadius: '6px',
                        padding: '4px 8px',
                        cursor: 'pointer',
                        fontSize: '12px',
                      }}
                    >
                      Ban User
                    </button>
                  </div>
                </div>

                {editingPostId === post.id ? (
                  <PostEditor
                    initialValue={post.content}
                    submitLabel="Save Moderation Edit"
                    onSubmit={(updated) => handleEdit(post.id, updated)}
                    onCancel={() => setEditingPostId(null)}
                  />
                ) : (
                  <div style={{ fontSize: '14px', color: '#F8FAFC' }}>
                    <ReactMarkdown>{post.content}</ReactMarkdown>
                  </div>
                )}
              </div>
            ))}
          </div>

          <PostEditor submitLabel="Post Reply" onSubmit={handleReplySubmit} />
        </>
      )}
    </div>
  );
}

