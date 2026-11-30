-- Permanent deletion for an already archived institute.
-- Preserve immutable financial and legal evidence in the private restricted archive.
BEGIN;

CREATE OR REPLACE FUNCTION public.platform_admin_delete_archived_institute(
  p_institute_id uuid,
  p_confirm_name text,
  p_reason text,
  p_review_confirmed boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_name text;
  v_slug text;
  v_archived_at timestamptz;
  v_access_status text;
  v_rows integer := 0;
  v_archived_evidence_count integer := 0;
  v_student_count integer := 0;
  v_member_count integer := 0;
  v_invoice_count integer := 0;
BEGIN
  PERFORM private.require_platform_admin();

  SELECT i.name, i.slug, c.archived_at, c.access_status
    INTO v_name, v_slug, v_archived_at, v_access_status
  FROM public.institutes AS i
  JOIN private.platform_institute_controls AS c ON c.institute_id = i.id
  WHERE i.id = p_institute_id
  FOR UPDATE OF i, c;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Archived institute not found.';
  END IF;
  IF v_archived_at IS NULL THEN
    RAISE EXCEPTION 'Only an archived institute can be permanently deleted.';
  END IF;
  IF v_access_status <> 'suspended' THEN
    RAISE EXCEPTION 'The institute must remain suspended before permanent deletion.';
  END IF;
  IF p_confirm_name IS DISTINCT FROM v_name THEN
    RAISE EXCEPTION 'Institute name confirmation did not match.';
  END IF;
  IF p_review_confirmed IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Export, retention and legal-hold review confirmation is required.';
  END IF;
  IF p_reason IS NULL OR length(trim(p_reason)) < 10 THEN
    RAISE EXCEPTION 'A deletion reason of at least 10 characters is required.';
  END IF;

  SELECT count(*) INTO v_student_count
  FROM public.students WHERE institute_id = p_institute_id;
  SELECT count(*) INTO v_member_count
  FROM public.institute_members WHERE institute_id = p_institute_id;
  SELECT count(*) INTO v_invoice_count
  FROM private.platform_billing_invoices WHERE institute_id = p_institute_id;

  -- Preserve immutable financial and legal evidence in a restricted, non-client-accessible archive.
  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'financial_audit_logs', f.id, f.institute_id, v_name, to_jsonb(f), 'platform_admin_permanent_deletion'
  FROM public.financial_audit_logs AS f WHERE f.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'institute_legal_declarations', d.id, d.institute_id, v_name, to_jsonb(d), 'platform_admin_permanent_deletion'
  FROM public.institute_legal_declarations AS d WHERE d.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'user_legal_acceptances', a.id, a.institute_id, v_name, to_jsonb(a), 'platform_admin_permanent_deletion'
  FROM public.user_legal_acceptances AS a WHERE a.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'payment_allocations', a.id, a.institute_id, v_name, to_jsonb(a), 'platform_admin_permanent_deletion'
  FROM public.payment_allocations AS a WHERE a.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'payment_reversals', r.id, r.institute_id, v_name, to_jsonb(r), 'platform_admin_permanent_deletion'
  FROM public.payment_reversals AS r WHERE r.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'payments', p.id, p.institute_id, v_name, to_jsonb(p), 'platform_admin_permanent_deletion'
  FROM public.payments AS p WHERE p.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'receipts', r.id, r.institute_id, v_name, to_jsonb(r), 'platform_admin_permanent_deletion'
  FROM public.receipts AS r WHERE r.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'platform_billing_invoices', b.id, b.institute_id, v_name, to_jsonb(b), 'platform_admin_permanent_deletion'
  FROM private.platform_billing_invoices AS b WHERE b.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  INSERT INTO private.deleted_institute_audit_archive
    (source_table, original_record_id, original_institute_id, original_institute_name, record_data, archived_reason)
  SELECT 'platform_billing_payments', p.id, b.institute_id, v_name, to_jsonb(p), 'platform_admin_permanent_deletion'
  FROM private.platform_billing_payments AS p
  JOIN private.platform_billing_invoices AS b ON b.id = p.invoice_id
  WHERE b.institute_id = p_institute_id;
  GET DIAGNOSTICS v_rows = ROW_COUNT; v_archived_evidence_count := v_archived_evidence_count + v_rows;

  -- Keep a minimal platform audit event. Its institute FK is ON DELETE SET NULL.
  INSERT INTO private.platform_admin_audit(actor_id, action, institute_id, details)
  VALUES (
    auth.uid(),
    'INSTITUTE_PERMANENTLY_DELETED',
    p_institute_id,
    jsonb_build_object(
      'institute_name', v_name,
      'institute_slug', v_slug,
      'reason', trim(p_reason),
      'retention_export_and_legal_hold_review_confirmed', true,
      'students_removed', v_student_count,
      'memberships_removed', v_member_count,
      'platform_invoices_archived', v_invoice_count,
      'protected_evidence_archived', v_archived_evidence_count,
      'records_archived_at', now()
    )
  );

  -- These tables deliberately reject ordinary edits/deletes. Their rows are archived above.
  ALTER TABLE public.financial_audit_logs DISABLE TRIGGER trg_audit_logs_immutable;
  ALTER TABLE public.institute_legal_declarations DISABLE TRIGGER institute_legal_declarations_immutable;
  ALTER TABLE public.user_legal_acceptances DISABLE TRIGGER user_legal_acceptances_append_only;
  ALTER TABLE public.payment_allocations DISABLE TRIGGER trg_allocations_immutable;
  ALTER TABLE public.payment_reversals DISABLE TRIGGER trg_reversals_immutable;
  ALTER TABLE public.payments DISABLE TRIGGER trg_payments_immutable;
  ALTER TABLE public.receipts DISABLE TRIGGER trg_receipts_immutable;
  ALTER TABLE public.institute_members DISABLE TRIGGER trg_protect_last_owner;

  DELETE FROM public.financial_audit_logs WHERE institute_id = p_institute_id;
  DELETE FROM public.institute_legal_declarations WHERE institute_id = p_institute_id;
  DELETE FROM public.user_legal_acceptances WHERE institute_id = p_institute_id;

  -- Remove reversal allocation children before their related allocation rows.
  DELETE FROM public.payment_allocations
  WHERE institute_id = p_institute_id AND reversal_of_id IS NOT NULL;
  DELETE FROM public.payment_allocations WHERE institute_id = p_institute_id;
  DELETE FROM public.payment_reversals WHERE institute_id = p_institute_id;
  DELETE FROM public.receipts WHERE institute_id = p_institute_id;
  DELETE FROM public.installments WHERE institute_id = p_institute_id;
  DELETE FROM public.payments WHERE institute_id = p_institute_id;

  DELETE FROM public.attendance_audit_logs WHERE institute_id = p_institute_id;
  DELETE FROM public.attendance_correction_requests WHERE institute_id = p_institute_id;
  DELETE FROM public.attendance_records WHERE institute_id = p_institute_id;
  DELETE FROM public.reminders WHERE institute_id = p_institute_id;
  DELETE FROM public.teacher_batch_assignments WHERE institute_id = p_institute_id;
  DELETE FROM public.batch_schedule_days WHERE institute_id = p_institute_id;
  DELETE FROM public.batch_courses WHERE institute_id = p_institute_id;
  DELETE FROM public.student_batches WHERE institute_id = p_institute_id;
  DELETE FROM public.students WHERE institute_id = p_institute_id;
  DELETE FROM public.batches WHERE institute_id = p_institute_id;
  DELETE FROM public.courses WHERE institute_id = p_institute_id;

  DELETE FROM public.institute_invitations WHERE institute_id = p_institute_id;

  -- Invitation grants are separately restricted; remove only grants attached to this institute's invite links.
  DELETE FROM private.platform_owner_grants
  WHERE invitation_id IN (
    SELECT id FROM private.platform_invitations WHERE institute_id = p_institute_id
  );
  DELETE FROM private.platform_invitations WHERE institute_id = p_institute_id;

  DELETE FROM private.platform_billing_payments
  WHERE invoice_id IN (
    SELECT id FROM private.platform_billing_invoices WHERE institute_id = p_institute_id
  );
  DELETE FROM private.platform_billing_invoices WHERE institute_id = p_institute_id;

  DELETE FROM public.institute_members WHERE institute_id = p_institute_id;
  ALTER TABLE public.institute_members ENABLE TRIGGER trg_protect_last_owner;

  DELETE FROM public.institute_receipt_counters WHERE institute_id = p_institute_id;
  DELETE FROM public.institute_settings WHERE institute_id = p_institute_id;

  -- Cascades only platform controls and member-activity aggregates; platform audit rows are retained.
  DELETE FROM public.institutes WHERE id = p_institute_id;

  ALTER TABLE public.financial_audit_logs ENABLE TRIGGER trg_audit_logs_immutable;
  ALTER TABLE public.institute_legal_declarations ENABLE TRIGGER institute_legal_declarations_immutable;
  ALTER TABLE public.user_legal_acceptances ENABLE TRIGGER user_legal_acceptances_append_only;
  ALTER TABLE public.payment_allocations ENABLE TRIGGER trg_allocations_immutable;
  ALTER TABLE public.payment_reversals ENABLE TRIGGER trg_reversals_immutable;
  ALTER TABLE public.payments ENABLE TRIGGER trg_payments_immutable;
  ALTER TABLE public.receipts ENABLE TRIGGER trg_receipts_immutable;

  IF EXISTS (SELECT 1 FROM public.institutes WHERE id = p_institute_id) THEN
    RAISE EXCEPTION 'Permanent deletion did not complete.';
  END IF;

  RETURN jsonb_build_object(
    'deleted', true,
    'institute_name', v_name,
    'archived_evidence_count', v_archived_evidence_count
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.platform_admin_delete_archived_institute(uuid,text,text,boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.platform_admin_delete_archived_institute(uuid,text,text,boolean) TO authenticated;

COMMIT;
