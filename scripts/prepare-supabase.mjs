import fs from 'node:fs/promises';import ts from 'typescript';
const text=await fs.readFile('src/domain.ts','utf8');await fs.writeFile('supabase/functions/_shared/domain.ts',text);
const js=ts.transpile(text,{target:ts.ScriptTarget.ES2022,module:ts.ModuleKind.ES2022});
const {seed}=await import('data:text/javascript;base64,'+Buffer.from(js).toString('base64'));
const d=seed();for(const k of ['vendors','prs','rfqs','quotes','pos','receipts','invoices','contracts','evaluations','users','audit'])d[k]=[];
const json=JSON.stringify(d).replaceAll("'","''");
await fs.writeFile('supabase/02-bootstrap.sql',`-- Buat akun demosys@gmail.com di Authentication dahulu.\n-- Password dibuat di Authentication, bukan dalam SQL. Jalankan SELURUH file.\nBEGIN;\nDO $procura$\nDECLARE u uuid; w uuid := 'f77a8fcb-b73e-477c-bdf6-191bf6596430';\nBEGIN\n SELECT id INTO u FROM auth.users WHERE lower(email)='demosys@gmail.com';\n IF u IS NULL THEN RAISE EXCEPTION 'Buat akun demosys@gmail.com di Authentication terlebih dahulu.'; END IF;\n INSERT INTO public.procura_workspaces(id,name,state) VALUES(w,'PT Arunika Nusantara','${json}'::jsonb) ON CONFLICT(id) DO NOTHING;\n INSERT INTO public.procura_members(workspace_id,user_id,name,role) VALUES(w,u,'Bos Keren','admin') ON CONFLICT(workspace_id,user_id) DO NOTHING;\nEND $procura$;\nCOMMIT;\n`);
console.log('Shared domain and bootstrap SQL prepared.');
