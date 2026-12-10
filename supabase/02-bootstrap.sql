-- Buat akun demosys@gmail.com di Authentication dahulu.
-- Password dibuat di Authentication, bukan dalam SQL. Jalankan SELURUH file.
BEGIN;
DO $procura$
DECLARE u uuid; w uuid := 'f77a8fcb-b73e-477c-bdf6-191bf6596430';
BEGIN
 SELECT id INTO u FROM auth.users WHERE lower(email)='demosys@gmail.com';
 IF u IS NULL THEN RAISE EXCEPTION 'Buat akun demosys@gmail.com di Authentication terlebih dahulu.'; END IF;
 INSERT INTO public.procura_workspaces(id,name,state) VALUES(w,'PT Arunika Nusantara','{"revision":0,"company":"PT Arunika Nusantara","settings":{"name":"PT Arunika Nusantara","address":"Jl. Jenderal Sudirman No. 28, Jakarta","email":"procurement@example.test","taxRate":11,"priceWeight":35,"qualityWeight":25,"deliveryWeight":20,"serviceWeight":10,"complianceWeight":10,"warning":80},"vendors":[],"prs":[],"rfqs":[],"quotes":[],"pos":[],"receipts":[],"invoices":[],"contracts":[],"budgets":[{"id":"b0","name":"Anggaran IT","department":"IT","category":"IT","amount":600000000,"year":2026,"project":"Operasional 2026"},{"id":"b1","name":"Anggaran Operasional","department":"Operasional","category":"Operasional","amount":450000000,"year":2026,"project":"Operasional 2026"},{"id":"b2","name":"Anggaran Marketing","department":"Marketing","category":"Marketing","amount":300000000,"year":2026,"project":"Operasional 2026"},{"id":"b3","name":"Anggaran Office","department":"Office","category":"Office","amount":250000000,"year":2026,"project":"Operasional 2026"},{"id":"b4","name":"Anggaran Produksi","department":"Produksi","category":"Produksi","amount":400000000,"year":2026,"project":"Operasional 2026"}],"evaluations":[],"users":[],"audit":[]}'::jsonb) ON CONFLICT(id) DO NOTHING;
 INSERT INTO public.procura_members(workspace_id,user_id,name,role) VALUES(w,u,'Bos Keren','admin') ON CONFLICT(workspace_id,user_id) DO NOTHING;
END $procura$;
COMMIT;
