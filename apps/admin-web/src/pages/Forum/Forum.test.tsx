import '@testing-library/jest-dom/vitest';
import { describe, it, expect, vi, afterEach } from 'vitest';
import { cleanup, render, screen, fireEvent, waitFor } from '@testing-library/react';
import ForumThreadList from './ForumThreadList';
import ForumThreadDetail from './ForumThreadDetail';
import PostEditor from '../../components/PostEditor';

afterEach(() => {
  cleanup();
});

describe('Admin Forum Components (Phase 3)', () => {
  it('ForumThreadList renders threads and filters via search input', () => {
    const onSelect = vi.fn();
    render(
      <ForumThreadList
        onSelectThread={onSelect}
        threads={[
          {
            id: 't-1',
            author_id: 'u-1',
            title: 'CPR Compressions Guide',
            category: 'first_aid',
            is_locked: false,
            post_count: 3,
            created_at: '2026-12-02T10:00:00Z',
          },
          {
            id: 't-2',
            author_id: 'u-2',
            title: 'Helmet QR Sticker Care',
            category: 'safety',
            is_locked: false,
            post_count: 1,
            created_at: '2026-12-02T11:00:00Z',
          },
        ]}
      />,
    );

    expect(screen.getByText('CPR Compressions Guide')).toBeInTheDocument();
    expect(screen.getByText('Helmet QR Sticker Care')).toBeInTheDocument();

    fireEvent.change(screen.getByLabelText('Search threads'), {
      target: { value: 'Helmet' },
    });

    expect(screen.queryByText('CPR Compressions Guide')).not.toBeInTheDocument();
    expect(screen.getByText('Helmet QR Sticker Care')).toBeInTheDocument();
  });

  it('PostEditor submits markdown content cleanly', async () => {
    const onSubmit = vi.fn().mockResolvedValue(undefined);
    render(<PostEditor onSubmit={onSubmit} />);

    fireEvent.change(screen.getByLabelText('Post content'), {
      target: { value: '**Always** keep ICE contacts updated.' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Publish Post' }));

    await waitFor(() => {
      expect(onSubmit).toHaveBeenCalledWith('**Always** keep ICE contacts updated.');
    });
  });

  it('End-to-end flow: thread detail adds reply and moderator deletes post', async () => {
    const onDeletePost = vi.fn().mockResolvedValue(undefined);
    const onAddPost = vi.fn().mockResolvedValue({
      id: 'p-2',
      thread_id: 't-1',
      author_id: 'u-mod',
      content: 'Verified response added',
      is_edited: false,
      created_at: '2026-12-02T12:00:00Z',
    });

    render(
      <ForumThreadDetail
        threadId="t-1"
        onBack={() => {}}
        onAddPost={onAddPost}
        onDeletePost={onDeletePost}
        initialThread={{
          id: 't-1',
          title: 'First Aid Kit Checklist',
          category: 'safety',
          is_locked: false,
          posts: [
            {
              id: 'p-1',
              thread_id: 't-1',
              author_id: 'u-1',
              content: 'Spam link here',
              is_edited: false,
              created_at: '2026-12-02T11:30:00Z',
            },
          ],
        }}
      />,
    );

    expect(screen.getByText('Spam link here')).toBeInTheDocument();

    fireEvent.change(screen.getByLabelText('Post content'), {
      target: { value: 'Verified response added' },
    });
    fireEvent.click(screen.getByRole('button', { name: 'Post Reply' }));

    await waitFor(() => {
      expect(screen.getByText('Verified response added')).toBeInTheDocument();
    });

    const deleteButtons = screen.getAllByRole('button', { name: 'Delete Post' });
    fireEvent.click(deleteButtons[0]);

    await waitFor(() => {
      expect(onDeletePost).toHaveBeenCalledWith('p-1');
      expect(screen.queryByText('Spam link here')).not.toBeInTheDocument();
    });
  });
});

