DO $migration$
DECLARE
  v_definition text;
  v_old_preview text;
  v_new_preview text;
  v_old_insert text;
  v_new_insert text;
BEGIN
  v_definition := pg_get_functiondef(
    'public.ets_edit_event_e22(text,text,jsonb,jsonb,uuid)'::regprocedure
  );

  v_old_preview :=
    'inserted:=jsonb_build_object(''equipment_id'',proposed.equipment_id,''status'',proposed.status,''start_time'',a,''end_time'',b,''operator_name'',nullif(trim(proposed.operator_name),''''),''smu'',proposed.smu,''km'',proposed.km,''comment'',proposed.comment);';
  v_new_preview :=
    'inserted:=jsonb_build_object(''equipment_id'',proposed.equipment_id,''status'',proposed.status,''start_time'',a,''end_time'',b,''operator_name'',coalesce(nullif(trim(proposed.operator_name),''''),nullif(trim(src.operator_name),'''')),''smu'',coalesce(proposed.smu,src.smu),''km'',coalesce(proposed.km,src.km),''comment'',coalesce(nullif(btrim(proposed.comment),''''),src.comment));';

  v_old_insert :=
    'VALUES(proposed.equipment_id,proposed.status,a,b,nullif(trim(proposed.operator_name),''''),proposed.smu,proposed.km,proposed.comment);';
  v_new_insert :=
    'VALUES(proposed.equipment_id,proposed.status,a,b,coalesce(nullif(trim(proposed.operator_name),''''),nullif(trim(src.operator_name),'''')),coalesce(proposed.smu,src.smu),coalesce(proposed.km,src.km),coalesce(nullif(btrim(proposed.comment),''''),src.comment));';

  IF position(v_old_preview IN v_definition) = 0 THEN
    RAISE EXCEPTION 'Event preview insert expression was not found; no change applied';
  END IF;
  IF position(v_old_insert IN v_definition) = 0 THEN
    RAISE EXCEPTION 'Event insert expression was not found; no change applied';
  END IF;

  v_definition := replace(v_definition,v_old_preview,v_new_preview);
  v_definition := replace(v_definition,v_old_insert,v_new_insert);

  IF position(v_old_preview IN v_definition) > 0
     OR position(v_old_insert IN v_definition) > 0
     OR position('coalesce(proposed.smu,src.smu)' IN v_definition) = 0 THEN
    RAISE EXCEPTION 'Event inheritance patch validation failed';
  END IF;

  EXECUTE v_definition;
END
$migration$;
