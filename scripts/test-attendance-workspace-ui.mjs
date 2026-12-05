import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const attendance = readFileSync(new URL('../src/pages/Attendance.tsx', import.meta.url), 'utf8');

assert.match(attendance, /role="tablist"/);
assert.match(attendance, /Mark attendance/);
assert.match(attendance, /History/);
assert.match(attendance, /Correction requests/);
assert.match(attendance, /aria-label="Search students"/);
assert.match(attendance, /Filter students by status/);
assert.match(attendance, /aria-label="Attendance date"/);
assert.match(attendance, /pending changes/);
assert.match(attendance, /Submit attendance/);
assert.match(attendance, /statusShortLabel/);
assert.match(attendance, /#6B1F38/);
assert.match(attendance, /mark_attendance/);
assert.match(attendance, /decide_attendance_correction/);
assert.match(attendance, /owner_edit_attendance/);
assert.match(attendance, /attendance_audit_logs/);
assert.match(attendance, /Request correction/);
assert.match(attendance, /filteredStudentsByBatch/);

// Inactive students are excluded from the marking roster, while the full students array remains available to render saved history/correction records.
assert.match(attendance, /if \(student\.status !== 'Active' \|\| !student\.batch_id \|\| !assignedBatchIds\.has\(student\.batch_id\)\) continue;/);
assert.match(attendance, /students\.find\(row => row\.id === record\.student_id\)/);

console.log('Attendance workspace UI regression checks passed.');
