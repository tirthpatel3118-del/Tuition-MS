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

console.log('Attendance workspace UI regression checks passed.');
