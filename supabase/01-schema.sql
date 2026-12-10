-- PROCURA: jalankan seluruh file di proyek Supabase yang benar.
BEGIN;
CREATE TABLE IF NOT EXISTS public.procura_workspaces (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL CHECK(length(name) BETWEEN 1 AND 160),
 state jsonb NOT NULL, revision bigint NOT NULL DEFAULT 0, updated_at timestamptz NOT NULL DEFAULT now(),
 CHECK(jsonb_typeof(state)='object')
);
CREATE TABLE IF NOT EXISTS public.procura_members (
 workspace_id uuid NOT NULL REFERENCES public.procura_workspaces(id) ON DELETE CASCADE,
 user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
 name text NOT NULL CHECK(length(name) BETWEEN 1 AND 120),
 role text NOT NULL CHECK(role IN ('admin','procurement','finance','manager','employee','vendor')),
 department text NOT NULL DEFAULT 'IT', vendor_id text, active boolean NOT NULL DEFAULT true,
 PRIMARY KEY(workspace_id,user_id), CHECK(role<>'vendor' OR vendor_id IS NOT NULL)
);
CREATE INDEX IF NOT EXISTS procura_members_user_idx ON public.procura_members(user_id);
CREATE TABLE IF NOT EXISTS public.procura_events (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, workspace_id uuid NOT NULL REFERENCES public.procura_workspaces(id),
 actor_id uuid NOT NULL, action text NOT NULL, revision bigint NOT NULL, created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.procura_workspaces ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.procura_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.procura_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.procura_workspaces,public.procura_members,public.procura_events FROM anon,authenticated;
GRANT ALL ON public.procura_workspaces,public.procura_members,public.procura_events TO service_role;
GRANT USAGE,SELECT ON SEQUENCE public.procura_events_id_seq TO service_role;
-- Tidak ada kebijakan akses langsung browser: seluruh operasi melalui Edge Function.
CREATE OR REPLACE FUNCTION public.procura_commit(w uuid, expected bigint, next_state jsonb, actor uuid, actor_role text, event_action text)
RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE current_revision bigint; member_role text;
BEGIN
 SELECT revision INTO current_revision FROM public.procura_workspaces WHERE id=w FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Workspace tidak ditemukan'; END IF;
 SELECT role INTO member_role FROM public.procura_members WHERE workspace_id=w AND user_id=actor AND active FOR SHARE;
 IF member_role IS NULL OR member_role<>actor_role THEN RAISE EXCEPTION 'Akses akun berubah; masuk ulang'; END IF;
 IF current_revision<>expected THEN RAISE EXCEPTION 'Data berubah di perangkat lain. Muat ulang dan ulangi tindakan.'; END IF;
 IF (next_state->>'revision')::bigint<>expected+1 OR octet_length(next_state::text)>8388608 THEN RAISE EXCEPTION 'Versi atau ukuran data tidak valid'; END IF;
 UPDATE public.procura_workspaces SET state=next_state,revision=expected+1,updated_at=now() WHERE id=w;
 INSERT INTO public.procura_events(workspace_id,actor_id,action,revision) VALUES(w,actor,event_action,expected+1);
 RETURN expected+1;
END $$;
REVOKE ALL ON FUNCTION public.procura_commit(uuid,bigint,jsonb,uuid,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.procura_commit(uuid,bigint,jsonb,uuid,text,text) TO service_role;
CREATE OR REPLACE FUNCTION public.procura_update_member(w uuid, expected bigint, actor uuid, target uuid, new_name text,new_role text,new_department text,new_active boolean,new_vendor text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE current_revision bigint; target_email text;
BEGIN
 SELECT revision INTO current_revision FROM public.procura_workspaces WHERE id=w FOR UPDATE;
 IF NOT FOUND OR current_revision<>expected THEN RAISE EXCEPTION 'Data berubah; muat ulang dan ulangi tindakan'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.procura_members WHERE workspace_id=w AND user_id=actor AND active AND role='admin') THEN RAISE EXCEPTION 'Hanya admin'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.procura_members WHERE workspace_id=w AND user_id=target) THEN RAISE EXCEPTION 'Buat akun dan keanggotaan melalui Supabase terlebih dahulu'; END IF;
 IF target=actor AND (NOT new_active OR new_role<>'admin') THEN RAISE EXCEPTION 'Tidak dapat mencabut akses admin sendiri'; END IF;
 IF new_role='vendor' AND NOT EXISTS(SELECT 1 FROM public.procura_workspaces p,jsonb_array_elements(p.state->'vendors') v WHERE p.id=w AND v->>'id'=new_vendor) THEN RAISE EXCEPTION 'Vendor belum terdaftar'; END IF;
 UPDATE public.procura_members SET name=new_name,role=new_role,department=new_department,active=new_active,vendor_id=CASE WHEN new_role='vendor' THEN new_vendor ELSE NULL END WHERE workspace_id=w AND user_id=target;
 UPDATE public.procura_workspaces SET revision=expected+1,state=jsonb_set(state,'{revision}',to_jsonb(expected+1)),updated_at=now() WHERE id=w;
 INSERT INTO public.procura_events(workspace_id,actor_id,action,revision) VALUES(w,actor,'user.save',expected+1);
END $$;
REVOKE ALL ON FUNCTION public.procura_update_member(uuid,bigint,uuid,uuid,text,text,text,boolean,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.procura_update_member(uuid,bigint,uuid,uuid,text,text,text,boolean,text) TO service_role;
INSERT INTO storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
VALUES('procura-documents','procura-documents',false,300000,ARRAY['application/pdf','image/png','image/jpeg'])
ON CONFLICT(id) DO NOTHING;
DO $$ BEGIN IF EXISTS(SELECT 1 FROM storage.buckets WHERE id='procura-documents' AND public) THEN RAISE EXCEPTION 'Bucket procura-documents sudah publik. Gunakan proyek khusus atau ubah bucket menjadi privat sebelum melanjutkan.'; END IF; END $$;
-- Akses Storage browser ditutup. Upload/download memakai Edge setelah pemeriksaan keanggotaan.
COMMIT;
