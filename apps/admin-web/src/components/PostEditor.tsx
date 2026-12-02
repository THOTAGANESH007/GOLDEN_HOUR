import { useState, FormEvent } from 'react';
import ReactMarkdown from 'react-markdown';

interface PostEditorProps {
  initialValue?: string;
  submitLabel?: string;
  placeholder?: string;
  onSubmit: (content: string) => Promise<void> | void;
  onCancel?: () => void;
}

export default function PostEditor({
  initialValue = '',
  submitLabel = 'Publish Post',
  placeholder = 'Write your response in Markdown...',
  onSubmit,
  onCancel,
}: PostEditorProps) {
  const [content, setContent] = useState(initialValue);
  const [showPreview, setShowPreview] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    const trimmed = content.trim();
    if (!trimmed || submitting) return;

    setSubmitting(true);
    try {
      await onSubmit(trimmed);
      if (!initialValue) {
        setContent('');
      }
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <form
      onSubmit={handleSubmit}
      style={{
        background: '#0F172A',
        border: '1px solid rgba(255,255,255,0.12)',
        borderRadius: '12px',
        padding: '16px',
      }}
    >
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          marginBottom: '10px',
        }}
      >
        <span style={{ fontSize: '13px', fontWeight: 600, color: '#CBD5E1' }}>
          Markdown Post Editor
        </span>
        <button
          type="button"
          onClick={() => setShowPreview((prev) => !prev)}
          style={{
            background: 'rgba(255,255,255,0.08)',
            color: '#E2E8F0',
            border: 'none',
            borderRadius: '6px',
            padding: '4px 10px',
            cursor: 'pointer',
            fontSize: '12px',
          }}
        >
          {showPreview ? 'Edit' : 'Preview'}
        </button>
      </div>

      {showPreview ? (
        <div
          data-testid="markdown-preview"
          style={{
            minHeight: '96px',
            padding: '12px',
            background: '#1E293B',
            borderRadius: '8px',
            color: '#F8FAFC',
            fontSize: '14px',
          }}
        >
          {content.trim() ? <ReactMarkdown>{content}</ReactMarkdown> : 'Nothing to preview yet.'}
        </div>
      ) : (
        <textarea
          aria-label="Post content"
          rows={4}
          value={content}
          onChange={(e) => setContent(e.target.value)}
          placeholder={placeholder}
          style={{
            width: '100%',
            boxSizing: 'border-box',
            padding: '10px 12px',
            borderRadius: '8px',
            border: '1px solid rgba(255,255,255,0.15)',
            background: '#1E293B',
            color: '#F8FAFC',
            fontSize: '14px',
            resize: 'vertical',
          }}
        />
      )}

      <div style={{ display: 'flex', gap: '10px', justifyContent: 'flex-end', marginTop: '12px' }}>
        {onCancel && (
          <button
            type="button"
            onClick={onCancel}
            style={{
              background: 'transparent',
              color: '#94A3B8',
              border: '1px solid rgba(255,255,255,0.15)',
              borderRadius: '8px',
              padding: '8px 14px',
              cursor: 'pointer',
            }}
          >
            Cancel
          </button>
        )}
        <button
          type="submit"
          disabled={submitting || !content.trim()}
          style={{
            background: '#DC2626',
            color: '#FFFFFF',
            border: 'none',
            borderRadius: '8px',
            padding: '8px 16px',
            fontWeight: 600,
            cursor: 'pointer',
          }}
        >
          {submitting ? 'Submitting...' : submitLabel}
        </button>
      </div>
    </form>
  );
}

