const url=(process.env.VITE_SUPABASE_URL||'').trim();
const key=(process.env.VITE_SUPABASE_ANON_KEY||'').trim();
function stop(message){console.error('::error::'+message);process.exit(1)}
if(!url||!key)stop('Konfigurasi Supabase kosong. Isi VITE_SUPABASE_URL dan VITE_SUPABASE_ANON_KEY pada Settings > Secrets and variables > Actions > Variables atau Secrets, lalu jalankan workflow baru.');
try{const u=new URL(url);if(u.protocol!=='https:'||u.pathname!=='/'||u.search||u.hash||u.username||u.password)throw Error()}catch{stop('VITE_SUPABASE_URL harus Project URL HTTPS, tanpa path API, query, atau kredensial.');}
if(key.startsWith('sb_secret_'))stop('Secret key tidak boleh dipakai frontend. Gunakan publishable key atau legacy anon key.');
if(!key.startsWith('sb_publishable_')){
 try{const parts=key.split('.');if(parts.length!==3)throw Error();const payload=JSON.parse(Buffer.from(parts[1],'base64url').toString());if(payload.role!=='anon')throw Error()}catch{stop('Key frontend tidak valid. Gunakan publishable key atau legacy anon key, bukan service_role/secret.');}
}
console.log('Konfigurasi Supabase tersedia dan formatnya valid. Nilai key tidak ditampilkan.');
