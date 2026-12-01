"""Recover independently attested Montenegrin pairs and missing Japanese readings."""
import hashlib,json,re,tempfile,pathlib,urllib.request
from expand_priority_corpus import ASSET,DIST,download,norm,SCRIPT
from expand_global_corpus import supported,matrix
from coverage_recovery import audit
from collections import Counter
URL='https://datasets-server.huggingface.co/parquet?dataset=MaCoCu%2Fparallel_data'
def reading(text,tagger,kk):
    parts=[]
    for token in tagger(text):
        s=token.surface
        if not re.search(SCRIPT['ja'],s):parts.append(s);continue
        kana=getattr(token.feature,'kana',None)
        v=' '.join(x['hepburn'] for x in kk.convert(kana if kana and kana!='*' else s))
        if not v.strip() or re.search(SCRIPT['ja'],v):return None
        parts.append(v)
    return ' '.join(parts).strip() or None
def sentence(s):
    if not isinstance(s,str):return None
    s=' '.join(s.split())
    if not 8<=len(s)<=160 or not 2<=len(s.split())<=24:return None
    if re.search(r'https?://|www\.|[\w.+-]+@[\w.-]+|\d{6,}|[<>]',s,re.I):return None
    return s if re.search(r'[.!?]$',s) else None
def safe_pair(row):
    if str(row.get('biroamer_entities_detected','')).strip().casefold() not in ('0','0.0','false','no'):return None
    try:
        if float(row['bicleaner_ai_score'])<.90:return None
    except (ValueError,TypeError,KeyError):return None
    a,b=sentence(row.get('src_text')),sentence(row.get('trg_text'))
    return (a,b) if a and b and norm(a)!=norm(b) else None
def montenegrin(terms,folder):
    import pyarrow.parquet as pq
    with urllib.request.urlopen(URL,timeout=90) as r:meta=json.load(r)
    sources=[r for r in meta.get('parquet_files',[]) if r.get('config')=='en-cnr' and r.get('split')=='train']
    if not sources:raise ValueError('MaCoCu en-cnr parquet unavailable')
    seen_a={norm(r['translations']['en']) for r in terms if r['kind']=='phrase' and 'en' in r['translations'] and 'me' in r['translations']}
    seen_b={norm(r['translations']['me']) for r in terms if r['kind']=='phrase' and 'en' in r['translations'] and 'me' in r['translations']}
    out=[];required=['src_text','trg_text','bicleaner_ai_score','biroamer_entities_detected']
    for i,source in enumerate(sorted(sources,key=lambda r:r['filename'])):
        if not source['url'].startswith('https://huggingface.co/'):raise ValueError('Unexpected dataset host')
        path=download(source['url'],folder/(str(i)+'.parquet'))
        sha=hashlib.sha256()
        with path.open('rb') as f:
            while chunk:=f.read(1048576):sha.update(chunk)
        reader=pq.ParquetFile(path)
        if not set(required)<=set(reader.schema_arrow.names):raise ValueError('Unexpected schema: '+str(reader.schema_arrow.names))
        for batch in reader.iter_batches(batch_size=2048,columns=required):
            for r in batch.to_pylist():
                pair=safe_pair(r)
                if pair is None:continue
                a,b=pair
                if norm(a) in seen_a or norm(b) in seen_b:continue
                seen_a.add(norm(a));seen_b.add(norm(b))
                out.append({'id':'macocu-en-cnr:'+hashlib.sha256((a+'\0'+b).encode()).hexdigest()[:24],'kind':'phrase','category':'Reading & Translation','subtopic':'Montenegrin parallel sentences','translations':{'en':a,'me':b},'source':'MaCoCu-cnr-en 1.0','license':'CC0 1.0','source_dataset':'https://hdl.handle.net/11356/1821','source_file_sha256':sha.hexdigest(),'alignment_score':float(r['bicleaner_ai_score'])})
                if len(seen_a)>=2200 and len(seen_b)>=2200:break
            if len(seen_a)>=2200 and len(seen_b)>=2200:break
        path.unlink()
        if len(seen_a)>=2200 and len(seen_b)>=2200:break
    print('MACOCU RECOVERY',len(out),'distinct en',len(seen_a),'distinct me',len(seen_b),flush=True)
    return out
def main():
    from fugashi import Tagger
    from pykakasi import kakasi
    data=json.loads(ASSET.read_text(encoding='utf-8'));terms=data['terms'];codes=supported()
    baseline=matrix([r for r in terms if not r['category'].startswith('Grammar | ')],codes)
    errors={};n=0;tagger=Tagger();kk=kakasi()
    for r in terms:
        t=r['translations']
        if r['kind']!='phrase' or not t.get('ja') or t.get('ja-latn'):continue
        try:v=reading(t['ja'],tagger,kk)
        except Exception as e:errors.setdefault('Japanese reading',repr(e));continue
        if v:
            t['ja-latn']=v;r['ja_latin_reading_source']='UniDic-lite + pykakasi (automatic, unreviewed)';n+=1
    print('JAPANESE RECOVERY',n,flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        try:terms.extend(montenegrin(terms,pathlib.Path(tmp)))
        except Exception as e:errors['MaCoCu']=repr(e);print('MaCoCu failed',repr(e),flush=True)
    ASSET.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    (ASSET.parent/'targeted_attribution.txt').write_text('MaCoCu-cnr-en 1.0, CC0 1.0, https://hdl.handle.net/11356/1821. Japanese readings: UniDic-lite + pykakasi; automatically produced, not human reviewed.',encoding='utf-8')
    audit(terms,codes,errors,baseline)
if __name__=='__main__':main()
