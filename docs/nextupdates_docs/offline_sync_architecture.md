# Offline Sync Architecture (Phase 4)

## 1. Sync Queue Architecture
- **Storage Engine:** Hive local NoSQL database (`hive` ^2.2.3) initialized on app launch.
  - Box `golden_hour_sync_queue`: Stores serialized `SyncAction` records keyed by UUID, preserving chronological order and surviving app restarts.
  - Box `golden_hour_offline_cache`: Stores local read/write snapshots (`profile:me`, `contacts:list`, `documents:list`) so offline mutations appear immediately in the UI.
- **Action Schema (`SyncAction`):**
  - `id`: Unique action ID.
  - `entityType`: `profile` | `contact` | `document`.
  - `entityKey`: Logical record identifier (e.g. `profile:me`, `privacy:me`, `contact:<id>`, `document:<id>`).
  - `operation`: `update` | `create` | `delete` | `upload`.
  - `payload`: JSON-serializable map of request body fields (or multipart metadata + file path / base64 bytes for documents).
  - `timestamp`: UTC ISO-8601 timestamp recorded when the mutation happened on-device.
  - `retryCount`: Number of failed delivery attempts.

## 2. Conflict Resolution Strategy (Last-Write-Wins)
1. **Queue Coalescing (Local vs. Local):** When a new action is enqueued for an existing `entityKey`, timestamps are compared in UTC:
   - If the incoming action has `timestamp >= existing.timestamp`, it replaces the queued mutation (partial `profile:me` maps merge so earlier field updates are preserved while conflicting keys take the newer value).
   - If an incoming write carries an older timestamp than an already queued mutation, the stale write is discarded.
   - If an offline-created entity (`local-*` ID) is deleted before ever reaching the server, the queued create is cancelled outright.
2. **Server Reconciliation (Local vs. Remote):** Before or during replay, if a server `updated_at` timestamp is available (`DateTime serverUpdatedAt`), `ConflictResolution.resolveLastWriteWins` keeps the local mutation only when `localTimestamp.isAfter(serverUpdatedAt)`. Otherwise, the server version wins and the stale queued action is marked complete.

## 3. Syncable Entities
| Entity | Operations | API Endpoint |
| --- | --- | --- |
| `profile` | Profile details update, privacy toggle update | `PUT /api/v1/profile/me`, `PUT /api/v1/profile/me/privacy` |
| `contact` | Add, update, delete emergency contact | `POST /api/v1/profile/contacts`, `PUT /api/v1/profile/contacts/:id`, `DELETE /api/v1/profile/contacts/:id` |
| `document` | Upload medical document, delete document | `POST /api/v1/documents/upload`, `DELETE /api/v1/documents/:id` |

## 4. Network Monitor & Retry Worker Spec
- **Network Monitor (`NetworkMonitor`):** Uses `connectivity_plus` (`Connectivity().checkConnectivity()` and `onConnectivityChanged`) to emit distinct online/offline state transitions. Offline transitions pause processing; offline → online transitions automatically trigger `SyncWorker.processQueue()`.
- **Sync Worker (`SyncWorker`):**
  - Uses Dart `compute()` isolate sorting/prioritization when preparing pending batches.
  - Retries transient failures up to **3 times** with exponential back-off delays of **2s, 4s, 8s** (`2^attempt` seconds).
  - Publishes live `SyncStatusSnapshot` (`synced`, `syncing`, `offline`, `error`) and `pendingCount` to Riverpod providers consumed by `ProfileHomeScreen`.

