# Attendance workspace UI refresh

## Scope
This change refreshes the existing attendance page in the Development branch. It does not replace the v1.1 attendance schema or change attendance business rules.

## User experience
- Batch and date selectors are shown at the top of the page.
- A burgundy-accented summary strip shows total students, Present, Absent, Late, Leave, and unmarked counts.
- Student list supports search by student name, roll number, course, or batch, plus a status filter.
- Compact P / A / L / Lv controls are used for unsaved marks. A status already saved in the database is displayed as read-only for teachers; owners retain the audited edit flow.
- A sticky submit area reports pending selections and saves only when the user submits.
- Separate tabs organize Mark attendance, History, and Correction requests.
- The history tab shows saved attendance for the selected date and owner audit events. An owner edit action routes back to the student row on the Mark tab.
- The existing owner audit history and correction approval workflow remain available.

## Theme
Use the existing Mist & Burgundy palette:
- Primary burgundy: #6B1F38
- Dark burgundy: #57172D
- Soft burgundy surface: #F8E9ED
- Borders: #E5DDE0
- Attendance status colours remain semantic and distinct (green, red, amber, violet).

## Data and security
- Existing `public.mark_attendance` RPC remains the only path for initial attendance writes.
- Teachers can only mark attendance for their assigned batches through the existing database authorization.
- Teachers request corrections; owners decide them through `public.decide_attendance_correction`.
- Owner edits continue through `public.owner_edit_attendance` with a mandatory reason and audit record.
- No new database migration is required; the Development Supabase project already contains the attendance v1.1 migration.
- No biometric, face-recognition, barcode, or QR attendance capture is included in this UI refresh.

## Validation
- `scripts/test-attendance-workspace-ui.mjs` is included in the npm test chain.
- Validate with CI lint, regression tests, and production build on the feature pull request targeting `development`.
- Do not merge to `main` or deploy Production as part of this task.


## Active-student attendance roster follow-up

- The Mark attendance roster now includes only students whose status is `Active`. Inactive students are not rendered as markable rows, are excluded from the daily student count and attendance summary, and cannot be selected for new marks.
- The original full `students` result remains in page state so saved attendance history, correction requests, and audit references can still resolve the student's name and roll number.
- This is an application-level display/eligibility refinement only. No database migration or destructive student-data change is performed.
- Regression coverage was added to `scripts/test-attendance-workspace-ui.mjs`.
