-- Correct the shared deferred Team validation trigger without rewriting history.
-- The previous CASE expression referenced fields absent from the other trigger table's record.
CREATE OR REPLACE FUNCTION public.validate_team_responsibilities()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_team uuid;
BEGIN
  IF TG_TABLE_NAME = 'audit_team_masters' THEN
    IF TG_OP = 'DELETE' THEN
      v_team := OLD.id;
    ELSE
      v_team := NEW.id;
    END IF;
  ELSE
    IF TG_OP = 'DELETE' THEN
      v_team := OLD.team_id;
    ELSE
      v_team := NEW.team_id;
    END IF;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.audit_team_masters t
    WHERE t.id = v_team AND t.status = 'Aktif'
  ) AND (
    SELECT count(*) FROM public.audit_team_master_members m
    WHERE m.team_id = v_team AND m.is_team_leader
  ) <> 1 THEN
    RAISE EXCEPTION 'Tim aktif wajib memiliki tepat satu Team Leader';
  END IF;

  RETURN NULL;
END;
$$;
