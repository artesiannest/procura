import {createClient} from 'npm:@supabase/supabase-js@2.95.3';
import {seed,transition,validate,roles} from '../_shared/domain.ts';
import {actorFor,visibleState,authorize,validateFiles,walk} from '../_shared/security.ts';
const cors={'Access-Control-Allow-Origin':'*','Access-Control-Allow-Headers':'authorization,apikey,content-type,x-client-info','Access-Control-Allow-Methods':'POST,OPTIONS'};
const reply=(d:any,status=200)=>new Response(JSON.stringify(d),{status,headers:{...cors,'Content-Type':'application/json','Cache-Control':'no-store'}});
Deno.serve(async(req)=>{
 if(req.method==='OPTIONS')return new Response('ok',{headers:cors});if(req.method!=='POST')return reply({error:'Method tidak didukung'},405);
 try{
 const token=(req.headers.get('Authorization')||'').replace(/^Bearer\s+/i,'');if(!token)return reply({error:'Silakan login terlebih dahulu.'},401);
 const admin=createClient(Deno.env.get('SUPABASE_URL')!,Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:{user},error:authError}=await admin.auth.getUser(token);if(authError||!user)return reply({error:'Sesi berakhir. Silakan masuk kembali.'},401);
 const text=await req.text();if(text.length>2000000)return reply({error:'Permintaan terlalu besar.'},413);const body=JSON.parse(text);const input=body.input||{};delete input.__revision;
 const {data:memberships,error:membershipError}=await admin.from('procura_members').select('*,procura_workspaces(id,name)').eq('user_id',user.id).eq('active',true);if(membershipError)throw membershipError;
 const member=memberships?.find(m=>m.workspace_id===body.workspaceId)||(!body.workspaceId?memberships?.[0]:null);if(!member)return reply({error:'Akun belum memiliki keanggotaan aktif pada perusahaan ini.',code:'NO_ACCESS'},403);
 const w=member.workspace_id,actor=actorFor(member);
 const {data:row,error:stateError}=await admin.from('procura_workspaces').select('*').eq('id',w).single();if(stateError)throw stateError;
 const {data:memberList,error:listError}=await admin.from('procura_members').select('*').eq('workspace_id',w);if(listError)throw listError;
 // Email is fetched only for admin's membership directory; no Auth records are exposed.
 const members=memberList||[];const make=(state:any)=>({workspace:{id:w,name:row.name},workspaces:memberships!.map(m=>({id:m.workspace_id,name:(m.procura_workspaces as any).name})),actor,state:visibleState(state,actor,members)});
 const state=row.state;
 if(body.action==='load')return reply(make(state));
 if(body.action==='file.upload'){
  if(!['admin','procurement','finance','employee','vendor'].includes(actor.role))return reply({error:'Akses unggah ditolak.'},403);
  const allowed=['application/pdf','image/png','image/jpeg'];if(!allowed.includes(input.type)||typeof input.name!=='string'||input.name.length>200)return reply({error:'Format file tidak didukung.'},400);
  const match=String(input.data).match(/^data:([^;]+);base64,([A-Za-z0-9+/=]+)$/);if(!match||match[1]!==input.type)return reply({error:'Berkas tidak valid.'},400);
  const bytes=Uint8Array.from(atob(match[2]),c=>c.charCodeAt(0));if(bytes.length>300000||!bytes.length)return reply({error:'Maksimal 300 KB per file.'},400);
  const valid=input.type==='application/pdf'?String.fromCharCode(...bytes.slice(0,5))==='%PDF-':input.type==='image/png'?[137,80,78,71,13,10,26,10].every((v,i)=>bytes[i]===v):bytes[0]===255&&bytes[1]===216&&bytes[2]===255;if(!valid)return reply({error:'Isi file tidak cocok dengan formatnya.'},400);
  const path=w+'/'+user.id+'/'+crypto.randomUUID()+'.'+({'application/pdf':'pdf','image/png':'png','image/jpeg':'jpg'}[input.type]);
  const {error}=await admin.storage.from('procura-documents').upload(path,bytes,{contentType:input.type,upsert:false});if(error)throw error;
  return reply({file:{path,name:input.name,type:input.type,size:bytes.length}});
 }
 if(body.action==='file.download'){
  let found=false;walk(visibleState(state,actor,members),(v:any)=>{if(v.path===input.path)found=true});if(!found)return reply({error:'Dokumen tidak ditemukan pada data yang boleh diakses.'},403);
  const {data,error}=await admin.storage.from('procura-documents').createSignedUrl(input.path,60,{download:true});if(error)throw error;return reply({url:data.signedUrl});
 }
 if(body.revision!==row.revision)return reply({error:'Data berubah di perangkat lain. Data terbaru akan dimuat; ulangi tindakan.'},409);
 if(body.action==='workspace.initialize'){
  if(actor.role!=='admin'||state.prs.length||state.pos.length||state.vendors.length)return reply({error:'Isi contoh hanya tersedia bagi admin pada workspace kosong.'},403);
  const next=seed(row.name);next.revision=row.revision+1;next.users=[];next.prs=next.prs.map((p:any)=>({...p,requesterId:user.id}));validate(next);
  const {error}=await admin.rpc('procura_commit',{w,expected:row.revision,next_state:next,actor:user.id,actor_role:actor.role,event_action:'workspace.initialize'});if(error)throw error;return reply({...make(next),message:'Data contoh berhasil ditambahkan.'});
 }
 if(body.action==='user.save'){
  if(actor.role!=='admin')return reply({error:'Hanya administrator dapat mengatur keanggotaan.'},403);
  const target=members.find(m=>m.user_id===input.id);if(!target)return reply({error:'Buat akun dan keanggotaan melalui Authentication dan 03-member.sql terlebih dahulu.'},400);
  if(!roles[input.role]||!input.name?.trim()||input.name.length>120)return reply({error:'Nama atau peran tidak valid.'},400);
  const {error}=await admin.rpc('procura_update_member',{w,expected:row.revision,actor:user.id,target:input.id,new_name:input.name.trim(),new_role:input.role,new_department:input.department||'IT',new_active:!!input.active,new_vendor:input.vendorId||target.vendor_id});if(error)throw error;
  return reply({...(make({...state,revision:row.revision+1})),state:visibleState({...state,revision:row.revision+1},actor,members.map(m=>m.user_id===input.id?{...m,name:input.name,role:input.role,department:input.department,active:!!input.active,vendor_id:input.vendorId||target.vendor_id}:m)),message:'Keanggotaan tersimpan.'});
 }
 authorize(state,body.action,input,actor);validateFiles(input,visibleState(state,actor,members),w,user.id);
 // Do not trust client identity, revision, approval histories or nested side effects.
 if(body.action==='pr.create')input.requesterId=user.id;
 const next=transition(state,body.action,input,actor);
 const {error}=await admin.rpc('procura_commit',{w,expected:row.revision,next_state:next,actor:user.id,actor_role:actor.role,event_action:body.action});if(error)throw error;
 return reply({...make(next),message:next.audit[0]?.label||'Perubahan tersimpan.'});
 }catch(e:any){return reply({error:e.message||'Permintaan tidak dapat diproses.'},400)}
});
