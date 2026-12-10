-- Buat akun Authentication terlebih dahulu. Ganti email/nama/peran sebelum menjalankan SELURUH file.
BEGIN;
DO $member$
DECLARE
 target_email text := 'GANTI_EMAIL_ANGGOTA';
 target_name text := 'Nama Anggota';
 target_role text := 'employee'; -- admin, procurement, finance, manager, employee, vendor
 target_department text := 'IT';
 target_vendor text := NULL; -- wajib ID vendor dari aplikasi bila peran vendor
 w uuid := 'f77a8fcb-b73e-477c-bdf6-191bf6596430';
 u uuid;
BEGIN
 SELECT id INTO u FROM auth.users WHERE lower(email)=lower(target_email);
 IF u IS NULL THEN RAISE EXCEPTION 'Buat akun Authentication dengan email tersebut terlebih dahulu'; END IF;
 IF target_role='vendor' AND NOT EXISTS(SELECT 1 FROM public.procura_workspaces p,jsonb_array_elements(p.state->'vendors') v WHERE p.id=w AND v->>'id'=target_vendor) THEN RAISE EXCEPTION 'Isi target_vendor dengan ID vendor yang benar'; END IF;
 INSERT INTO public.procura_members(workspace_id,user_id,name,role,department,vendor_id)
 VALUES(w,u,target_name,target_role,target_department,target_vendor)
 ON CONFLICT(workspace_id,user_id) DO UPDATE SET name=excluded.name,role=excluded.role,department=excluded.department,vendor_id=excluded.vendor_id,active=true;
END $member$;
COMMIT;
