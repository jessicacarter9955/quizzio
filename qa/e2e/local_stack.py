import json,os,re,secrets,subprocess,urllib.request,base64,io
from PIL import Image
from pathlib import Path
root=Path.cwd()
work=root/'qa-local-stack'
work.mkdir(exist_ok=True)
subprocess.run(['supabase','init'],cwd=work,check=True)
cfg=work/'supabase/config.toml'
s=cfg.read_text()
a=s.index('[auth.email]')
b=s.find('\n[',a+1)
if b<0:b=len(s)
section=s[a:b]
section,n=re.subn(r'(?m)^enable_confirmations\s*=\s*true','enable_confirmations = false',section)
assert 'enable_confirmations = false' in section
cfg.write_text(s[:a]+section+s[b:])
m=work/'supabase/migrations';m.mkdir(exist_ok=True)
(m/'20261204000000_group_qa.sql').write_bytes((root/'qa/e2e/group_schema.sql').read_bytes())
subprocess.run(['supabase','start'],cwd=work,check=True)
env=subprocess.check_output(['supabase','status','-o','env'],cwd=work,text=True)
kv=dict(re.findall(r'^([A-Z_]+)="([^"]*)"',env,re.M))
key=kv.get('ANON_KEY') or kv.get('PUBLISHABLE_KEY')
assert key,'Missing local publishable key'
url=kv['API_URL']
assert url.startswith('http://127.0.0.1:') or url.startswith('http://localhost:'),'Not local'
with open(os.environ['GITHUB_ENV'],'a') as f:
 f.write('RADQUIZ_LOCAL_KEY='+key+'\n')
 for role in ['host','guest']:
  email=role+'@radquiz.example.com'
  password=secrets.token_hex(18)
  req=urllib.request.Request(url+'/auth/v1/signup',data=json.dumps({'email':email,'password':password}).encode(),headers={'apikey':key,'Content-Type':'application/json'})
  with urllib.request.urlopen(req,timeout=20) as res:body=json.load(res)
  assert body.get('access_token') and body.get('user',{}).get('id'),'Local signup did not authenticate'
  def rpc(name,payload):
   request=urllib.request.Request(url+'/rest/v1/rpc/'+name,data=json.dumps(payload).encode(),headers={'apikey':key,'Authorization':'Bearer '+body['access_token'],'Content-Type':'application/json'})
   with urllib.request.urlopen(request,timeout=20) as res:return json.load(res)
  photo=Image.open(root/'assets/images'/('rad_sample_0.jpg' if role=='host' else 'rad_sample_1.jpg')).convert('RGB').resize((128,128))
  buf=io.BytesIO();photo.save(buf,format='PNG');encoded=base64.b64encode(buf.getvalue()).decode()
  profile=rpc('radiology_trivia_profile',{'op':'put','payload':{'display_name':'Host' if role=='host' else 'Guest','avatar_png':encoded}})
  assert profile['avatar_png']==encoded and profile['display_name']==('Host' if role=='host' else 'Guest')
  assert rpc('radiology_trivia_progress',{'op':'get'})['revision']==0
  print('::add-mask::'+password)
  f.write('QA_'+role.upper()+'_EMAIL='+email+'\nQA_'+role.upper()+'_PASSWORD='+password+'\n')
print('PASS: two isolated local Auth identities, no external email or hosted configuration')
