# Phase 12 — Family Dashboard (Shared Access) Design Specification

## 1. Sharing & Permission Model
- **Owner -> Member Link (`FamilyLink`)**:
  - A patient invites a family member via phone number or email (`viewer` or `guardian`), creating a `pending` `FamilyLink` with an `invite_id` and shareable QR/deep link (`https://goldenhr.pages.dev/family/accept/{invite_id}`).
  - When the invited member opens the invite (or views pending invites under **Profiles Shared With Me**), they can **Accept** (`status = 'active'`, `accepted_at = now`) or **Decline** (`status = 'declined'`).
  - Access is strictly **read-only**; neither `viewer` nor `guardian` can modify the patient's medical profile.
  - Access can be revoked at any time (`DELETE /api/v1/family/link/{id}`) by either the owner or the member.

## 2. Permission Levels
| Capability | `viewer` | `guardian` |
|---|---|---|
| Read-only emergency profile (blood group, allergies, medications, conditions) | Yes | Yes |
| Privacy toggles respected (`show_name`, `show_dob`, `show_photo`) | Yes | Yes |
| Live location when patient actively shares | Yes | Yes |
| Recent QR scan audit history | No | Yes |
| Receives QR scan & SOS notifications | No | Yes |

## 3. UI Screens
- **`FamilyMembersScreen` (`/family`)**: Tabbed or sectioned hub showing **Shared Profiles** (profiles shared *with* me + pending invites with Accept/Decline actions) and **My Family Access** (people I've invited, their role/status, and Revoke action).
- **`InviteScreen` (`/family/invite`)**: Form to invite via phone or email, select `viewer` or `guardian` role, and display a scannable QR invite card / shareable invite link.
- **`FamilyDashboardScreen` (`/family/dashboard/:userId`)**: Read-only view of the linked family member's medical summary (respecting privacy toggles), shared live location card (if actively sharing), and recent QR scans (for `guardian` role).
