"""Recover remaining Korean adverb pairs from NIKL's multilingual learner dictionary.
Only sense-level dictionary equivalents; candidate cross-source links are explicitly marked.
All previously stored rows are immutable.
"""
import collections,concurrent.futures,copy,functools,hashlib,json,pathlib,re,tempfile,unicodedata,xml.etree.ElementTree as ET
from adverb_sprint import ADV,Coverage,accepted,latin,readings,attach_reading,candidates,hashid
from finalize_priority_corpus import CODES,NATIVE,audit,digest,norm
from expand_priority_corpus import ASSET,DIST,add_roman,download
from wordfreq import zipf_frequency

PIN='42c0d01889f34536e9cf94fe57f62bd2055b1bde'
URL='https://raw.githubusercontent.com/spellcheck-ko/korean-dict-nikl/'+PIN+'/krdict/'
LANG={'영어':'en','러시아어':'ru','프랑스어':'fr','스페인어':'es','중국어':'zh','일본어':'ja','아랍어':'ar','이탈리아어':'it','독일어':'de','포르투갈어':'pt'}
LICENSE='CC BY-SA 2.0 KR'
SOURCE='NIKL Korean Learners Dictionary'
AR_LETTERS=dict(zip('ابتثجحخدذرزسشصضطظعغفقكلمنهوي','a b t th j ḥ kh d dh r z s sh ṣ ḍ ṭ ẓ ʿ gh f q k l m n h w y'.split()))
AR_LETTERS.update({'ء':'ʾ','أ':'ʾ','إ':'ʾ','ؤ':'ʾ','ئ':'ʾ','آ':'ʾā','ى':'ā','ة':'h','ٱ':'a'})
VOWELS={'َ':'a','ِ':'i','ُ':'u','ً':'an','ٍ':'in','ٌ':'un','ْ':''}
def bare(s):return ''.join(c for c in unicodedata.normalize('NFC',s) if not unicodedata.combining(c) and c!='ـ')
def romanize_vocalized(text):
    # Explicit, deterministic written transliteration; not a claim of audio quality.
    result=[]
    for word in text.split():
        if not re.search(r'[ًٌٍَُِّْ]',word):return None
        graphemes=[]
        for ch in unicodedata.normalize('NFC',word):
            if unicodedata.combining(ch):
                if graphemes:graphemes[-1][1]+=ch
            elif ch!='ـ':graphemes.append([ch,''])
        out=''
        for i,(ch,marks) in enumerate(graphemes):
            if ch not in AR_LETTERS:return None
            previous=graphemes[i-1][1] if i else ''
            if ch=='ا' and i and 'ً' in previous:continue
            if ch in 'اوي' and i and not any(m in VOWELS and m!='ْ' for m in marks) and {'ا':'َ','و':'ُ','ي':'ِ'}[ch] in previous:
                out=out[:-1]+{'ا':'ā','و':'ū','ي':'ī'}[ch];continue
            if ch=='ا' and i==0:out+='a';continue
            c=AR_LETTERS[ch]
            if ch=='ة' and any(v in marks for v in VOWELS if v!='ْ'):c='t'
            out+=c+c if 'ّ' in marks else c
            out+=''.join(VOWELS[m] for m in marks if m in VOWELS)
        result.append(out)
    value=' '.join(result).strip()
    return value if latin(value) else None

@functools.lru_cache(maxsize=20000)
def model_reading(a):
    import ichkil
    raw=bare(a)
    vocalized=ichkil.diacritize(raw)
    if bare(vocalized)!=raw:return None
    return romanize_vocalized(vocalized)

def options(s,lang):
    # Each alternative comes from a single official dictionary Equivalent element.
    out=[]
    for v in re.split(r'[,，;；]',s or ''):
        v=v.strip()
        if accepted(lang,v) and not re.search(r'[(){}\[\]<>/…]',v):out.append(v)
    return list(dict.fromkeys(out))

def feature(node,name):
    if node is None:return ''
    return next((f.attrib.get('val','') for f in node.findall('feat') if f.attrib.get('att')==name),'')
def parse(path):
    # Isolate complete lexical entries at byte boundaries. Reject malformed
    # entries individually instead of repairing or inventing lexical values.
    # An invalid XML token in an example must not abort the remaining file.
    bad=0;total=0
    data=path.read_bytes()
    for match in re.finditer(rb'<LexicalEntry(?=[\s>])[^>]*>.*?</LexicalEntry\s*>',data,re.S):
        total+=1
        try:e=ET.fromstring(match.group())
        except ET.ParseError:
            bad+=1;continue
        if feature(e,'partOfSpeech')!='부사':continue
        ko=feature(e.find('Lemma'),'writtenForm')
        if not accepted('ko',ko):continue
        for i,sense in enumerate(e.findall('Sense')):
            opts={'ko':{ko:''}}
            for equivalent in sense.findall('Equivalent'):
                lang=LANG.get(feature(equivalent,'language'))
                if lang:
                    for v in options(feature(equivalent,'lemma'),lang):
                        opts.setdefault(lang,{})[v]=''
            if len(opts)>1:
                yield str(e.attrib.get('val',e.attrib.get('id',ko)))+':'+str(i),opts
    if not total:raise ValueError('No complete lexical entries in '+path.name)
    print('XML ENTRY VALIDATION',path.name,'entries',total,'malformed skipped',bad,flush=True)


class SenseIndex:
    def __init__(self,rows):
        self.rows=[r for r in rows if r['category']==ADV and r.get('source') and not r.get('candidate_alignment')]
        self.idx=collections.defaultdict(list)
        for i,r in enumerate(self.rows):
            for l,v in r['translations'].items():
                if l in NATIVE:self.idx[l,norm(v)].append(i)
    def corroborated(self,opts,target):
        hits=collections.Counter()
        for l,values in opts.items():
            found=set()
            for v in values:found.update(self.idx.get((l,norm(v)),[]))
            for i in found:hits[i]+=1
        scored=[]
        for i,n in hits.items():
            row=self.rows[i];t=row['translations']
            if target not in t or n<3:continue
            overlap=[l for l in opts if l in t and norm(t[l]) in {norm(v) for v in opts[l]}]
            if not any(l not in ('ko','en') for l in overlap):continue
            mismatch=sum(l in t and l not in overlap for l in opts)
            if mismatch>n:continue
            scored.append((n,-mismatch,i))
        if not scored:return None
        best=max(s[:2] for s in scored)
        matches=[self.rows[i] for n,m,i in scored if (n,m)==best]
        vals={norm(r['translations'][target]) for r in matches}
        if len(vals)!=1:return None
        return matches[0]['translations'][target],matches[0]['id'],best[0]

def main():
    data=json.loads(ASSET.read_text(encoding='utf-8'));rows=data['terms'];previous=json.loads((DIST/'priority-final-coverage.json').read_text())
    original=copy.deepcopy(rows[:previous['original_rows']]);old_count=len(rows);before=digest(rows)
    assert digest(original)==previous['original_sha256']
    tr=Coverage(rows,ADV);known=readings(rows);idx=SenseIndex(rows);ids={r['id'] for r in rows}
    initial={'complete':tr.complete(),'deficit':tr.deficit()}
    errors={};counts=collections.Counter()
    def append(t,key,source,meta):
        t={k:v for k,v in t.items() if k in CODES and v}
        if len(t)<2 or not tr.gain(t):return
        id='grammar-final-adverbs:'+hashid([key,sorted(t.items())])
        if id in ids:return
        ids.add(id);tr.add(t)
        rows.append({'id':id,'kind':'word','category':ADV,'subtopic':'Adverbial equivalents','translations':t,
            'source':source,'grammar_anchor':'en','grammar_limit':500,'grammar_rank':200000+len(rows),
            'grammar_core':False,'corpus_group':'grammar','review_status':'automatic extraction / native review pending',**meta})
        counts[source]+=1
    # Prefer attested readings, then derive missing readings from the original Arabic text.
    for r in list(rows):
        if r['category']!=ADV:continue
        t=dict(r['translations'])
        if not t.get('ar') or t.get('ar-latn'):continue
        attach_reading(t,known)
        if not t.get('ar-latn'):
            try:t['ar-latn']=model_reading(t['ar'])
            except Exception as e:errors.setdefault('Arabic vocalization',repr(e));break
        if t.get('ar-latn'):append(t,r['id'],r.get('source','Dictionary'),{'source_record':r['id'],'license':r.get('license','See original source'),'arabic_reading_source':'Ichkil 1.1.0 / deterministic transliteration; automatic and unreviewed'})
    print('AFTER ARABIC READINGS',tr.complete(),tr.deficit(),flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        folder=pathlib.Path(tmp)
        def fetch(i):
            name=f'{i:03}.xml';return download(URL+name,folder/name)
        try:
            with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
                for path in pool.map(fetch,range(1,12)):
                    n=0
                    for sid,opts in parse(path):
                        n+=1
                        if not tr.deficit():break
                        extras={}
                        for target in ('it','de','pt'):
                            if target not in opts:
                                match=idx.corroborated(opts,target)
                                if match:
                                    v,ref,agree=match;opts[target]={v:''};extras[target]={'source_record':ref,'agreeing_languages':agree}
                        # Arabic vocalization is derived from the exact published Arabic lemma.
                        if 'ar' in opts:
                            for a in list(opts['ar']):
                                attested=known.get(norm(a),set())
                                if len(attested)==1:opts['ar'][a]=next(iter(attested))
                                else:
                                    try:opts['ar'][a]=model_reading(a) or ''
                                    except Exception as e:errors.setdefault('Arabic vocalization',repr(e))
                        for t in candidates(opts,known):
                            append(t,[PIN,path.name,sid],SOURCE,{'license':LICENSE,'source_entry':sid,'source_file':path.name,'source_commit':PIN,'candidate_alignment':extras,'arabic_reading_source':'attested dictionary or automatic Ichkil 1.1.0; review pending'})
                    print('NIKL',path.name,'adverb senses',n,'complete',tr.complete(),'deficit',tr.deficit(),flush=True)
                    path.unlink()
        except Exception as e:errors['NIKL']=repr(e)
    assert digest(rows[:old_count])==before
    assert digest(rows[:len(original)])==previous['original_sha256']
    report={'before':initial,'after':{'complete':tr.complete(),'deficit':tr.deficit()},'added':dict(counts),'errors':errors}
    (DIST/'final-adverbs.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
    print('FINAL ADVERBS',json.dumps(report,ensure_ascii=False),flush=True)
    audit(rows,original)
    ASSET.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    (ASSET.parent/'nikl_attribution.txt').write_text('National Institute of Korean Language (국립국어원), Korean Learners Dictionary, https://krdict.korean.go.kr/, CC BY-SA 2.0 KR. Source snapshot: '+PIN+'. Only lexical equivalents; no examples or media. Candidate alignments and automatic Arabic readings require review.',encoding='utf-8')
if __name__=='__main__':main()
