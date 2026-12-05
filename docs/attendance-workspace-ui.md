# Attendance workspace — Production release

## Scope
Production release of the mobile-friendly ClassBandhu Attendance workspace, matching the burgundy design language already used by the ERP. This is a frontend-only update; existing attendance business rules and database schema are retained.

## Attendance workspace
- Batch and attendance-date selectors.
- Live summary for student total, Present, Absent, Late, Leave and unmarked records.
- Search by student name, roll number, course or batch.
- Status filtering for all, not marked, Present, Absent, Late and Leave.
- Compact P / A / L / Lv controls for pending marks.
- Sticky submit area that clearly shows unsaved selections.
- Separate Mark attendance, History and Correction requests tabs.
- Owner edit flow with required reason and audit logging.
- Existing correction request and owner decision workflow retained.

## Active-student roster
- The daily Mark attendance roster includes only students with `status = 'Active'`.
- Inactive students are excluded from search results, daily student totals and attendance status summaries; they cannot receive a new mark through this page.
- The full student query remains in page state so existing saved history, correction requests and audit items can still resolve student identity.
- No student records are deleted or changed by this UI behavior.

## Database and security compatibility
The Production Supabase project already has the attendance v1.1 schema and guarded procedures:
- `public.attendance_records`
- `public.student_batches`
- `public.academic_students`
- `public.attendance_correction_requests`
- `public.attendance_audit_logs`
- `public.mark_attendance(...)`
- `public.decide_attendance_correction(...)`
- `public.owner_edit_attendance(...)`

Initial marks continue to use the existing guarded RPC. The established RLS and owner correction/audit paths remain unchanged. No SQL migration is required for this release.

## Theme
- Primary burgundy: #6B1F38
- Dark burgundy: #57172D
- Soft burgundy surface: #F8E9ED
- Borders: #E5DDE0
- Semantic status colours remain distinct.

## Validation
- `scripts/test-attendance-workspace-ui.mjs` checks tabs, search, filters, status controls, submit area, guarded RPCs and active-student exclusion.
- The test is registered in `npm test`.
- GitHub Actions CI must pass lint, full regression suite and production build before merge.
- Cloudflare Pages Production deployment is triggered from `main`.
