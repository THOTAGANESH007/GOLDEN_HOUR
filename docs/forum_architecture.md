# Phase 3 — Community Forum Architecture & Design

## 1. Data Models
- **`forum_thread`**:
  - `id` (UUID, PK), `author_id` (UUID FK → `users.id`), `title` (VARCHAR 200), `category` (VARCHAR 64), `is_locked` (BOOLEAN), `created_at`, `updated_at`.
- **`forum_post`**:
  - `id` (UUID, PK), `thread_id` (UUID FK → `forum_thread.id`), `author_id` (UUID FK → `users.id`), `content` (TEXT), `is_edited` (BOOLEAN), `created_at`, `updated_at`.
- **User Moderation Fields (`users`)**:
  - `role` (`"user"` | `"moderator"` | `"admin"`, default `"user"`).
  - `is_forum_banned` (BOOLEAN, default `false`).

---

## 2. Moderation Roles & Content Policy
- **Regular User (`user`):** Can read all threads/posts, create threads, reply to unlocked threads, and edit/delete their *own* posts (cannot edit/delete other users' posts → `403 Forbidden`).
- **Moderator / Admin (`moderator`, `admin`):** Can edit or delete *any* post, ban/unban abusive users (`POST /api/v1/admin/forum/users/{id}/ban`), and moderate threads from `admin-web`.
- **Content Moderation Policy:** No medical misinformation, harassment, spam, or unconsented PII sharing; banned users are blocked from posting (`403 Forbidden`).

---

## 3. UI Wireframes (Admin Web & Mobile)

```text
+-------------------------------------------------------------------+
| [Sidebar]        | Community Forum — Search: [____________] [+New] |
| • Dashboard      |------------------------------------------------|
| • Forum  <active | 📌 First-Aid Bystander Tips in Monsoon  (4)    |
|                  | 📌 Carrying ICE QR Stickers on Helmets  (2)    |
|                  |------------------------------------------------|
|                  | Thread Detail & Live Posts (/ws/forum active)  |
|                  | • Ravi: Always carry clean gauze... [Edit][Del]|
|                  | +--------------------------------------------+ |
|                  | | PostEditor (Markdown Preview + Submit)     | |
|                  | +--------------------------------------------+ |
+-------------------------------------------------------------------+
```

---

## 4. Real-Time Update Mechanism (`/ws/forum`)
- Clients connect to `/ws/forum` (and optionally subscribe to `thread_id`).
- Whenever a thread or post is created, edited, or deleted, the server broadcasts JSON events:
  ```json
  {
    "type": "post_created",
    "thread_id": "uuid",
    "post": { "id": "uuid", "content": "...", "author_id": "uuid" }
  }
  ```
- Supports `{"type": "ping"}` → `{"type": "pong"}` heartbeat.

