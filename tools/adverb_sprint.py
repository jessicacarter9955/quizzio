"""Priority adverb and verb recovery. Append only; original rows remain immutable.
Use published sense groups, not English spelling-only pivot translations.
"""
import collections,copy,gzip,hashlib,itertools,json,pathlib,re,shutil,sqlite3,tempfile,unicodedata
from expand_priority_corpus import ASSET,DIST,add_roman,download,valid_word
from finalize_priority_corpus import CODES,NATIVE,TOPS,audit,digest,norm
from wordfreq import zipf_frequency
ADV='Grammar | Adverbs - Top 500'
VERB='Grammar | Verbs - Top 1000'
URL='https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl'
CYGNET='https://github.com/omwn/cygnet/releases/download/2026.05.12/'
REJECT={'archaic','obsolete','dated','rare','nonstandard','dialectal','misspelling','historical','offensive','vulgar'}
MAP={**{c:c for c in NATIVE},'eng':'en','ita':'it','spa':'es','fra':'fr','deu':'de','por':'pt','rus':'ru','jpn':'ja','kor':'ko','arb':'ar','ara':'ar','cmn':'zh','cmn-Hans':'zh','zh-Hans':'zh'}
SCRIPT={'ar':r'[\u0600-\u06ff]','ja':r'[\u3040-\u30ff\u3400-\u9fff]','zh':r'[\u3400-\u9fff]','ko':r'[\uac00-\ud7af]','ru':r'[\u0400-\u052f]'}
def language(t):
    code=t.get('lang_code') or t.get('code')
    name=str(t.get('lang','')).casefold()
    tags={str(x).casefold() for x in t.get('tags',[])}
    if tags&REJECT:return None
    if code in ('zh','zho'):
        return 'zh' if name in ('mandarin','mandarin chinese','chinese') and not tags&{'cantonese','hakka','min','wu'} else None
    return MAP.get(code)
def accepted(lang,s):
    return valid_word(s) and (lang not in SCRIPT or bool(re.search(SCRIPT[lang],s))) and not re.search(r'[=\u200b]',s)
def latin(s):return bool(s and valid_word(s) and re.search(r'[A-Za-z]',s) and not re.search(r'[\u0600-\u06ff\u0400-\u052f\u3040-\u30ff\u3400-\u9fff\uac00-\ud7af]',s))
def freq(lang,value):
    try:return zipf_frequency(value,lang) if lang in NATIVE else 0
    except Exception:return 0
def hashid(obj):return hashlib.sha256(json.dumps(obj,ensure_ascii=False,sort_keys=True).encode()).hexdigest()[:26]
class Coverage:
    def __init__(self,rows,cat):
        self.cat=cat;self.goal=TOPS[cat];self.seen=collections.defaultdict(set)
        for r in rows:
            if r['category']==cat:self.add(r['translations'])
    def gain(self,t):
        return sum(len(self.seen[a,b])<self.goal and norm(v) not in self.seen[a,b] for a,v in t.items() for b in t if a!=b)
    def add(self,t):
        for a,v in t.items():
            for b in t:
                if a!=b:self.seen[a,b].add(norm(v))
    def complete(self):return sum(len(self.seen[a,b])>=self.goal for a in CODES for b in CODES if a!=b)
    def deficit(self):return sum(max(0,self.goal-len(self.seen[a,b])) for a in CODES for b in CODES if a!=b)
def readings(rows):
    # Only explicitly linked Arabic readings from published translation entries.
    known=collections.defaultdict(set)
    for r in rows:
        t=r['translations'];a=t.get('ar');b=t.get('ar-latn')
        if a and latin(b) and 'ar-latn' in r.get('roman_attested',[]):
            known[norm(a)].add(b)
    return known
def attach_reading(t,known):
    a=t.get('ar')
    if a and not t.get('ar-latn') and re.search(r'[\u064e-\u0652]',a):
        options=known.get(norm(a),set())
        if len(options)==1:t['ar-latn']=next(iter(options))
def sense_options(entry):
    pos=entry.get('pos')
    if entry.get('lang_code')!='en' or pos not in ('adv','verb'):return
    en=str(entry.get('word') or '').strip()
    if not valid_word(en):return
    senses=entry.get('senses') or []
    if senses and all(s.get('form_of') or s.get('alt_of') or set(s.get('tags',[]))&REJECT for s in senses):return
    groups=collections.defaultdict(list)
    for t in entry.get('translations') or []:
        sense=str(t.get('sense') or '').strip()
        if sense:groups[sense].append(t)
        elif len(senses)==1 and senses[0].get('glosses'):groups[senses[0]['glosses'][-1]].append(t)
    for i,sense in enumerate(senses):
        if sense.get('form_of') or sense.get('alt_of') or set(sense.get('tags',[]))&REJECT:continue
        gloss='; '.join(sense.get('glosses') or [])
        if gloss:
            for t in sense.get('translations') or []:groups[str(t.get('sense') or gloss)].append(t)
    for gloss,translations in groups.items():
        options=collections.defaultdict(dict)
        options['en'][en]=''
        for t in translations:
            lang=language(t);v=str(t.get('word') or t.get('translation') or '').strip()
            if lang not in NATIVE or lang=='en' or not accepted(lang,v):continue
            ro=str(t.get('roman') or '').strip()
            options[lang][v]=ro if latin(ro) else options[lang].get(v,'')
        if len(options)>1:yield (ADV if pos=='adv' else VERB),en,gloss,options
def candidates(options,known):
    ranked={}
    for lang,values in options.items():
        ranked[lang]=sorted(values,key=lambda v:(-bool(values[v]) if lang=='ar' else 0,-freq(lang,v),len(v),v))[:24]
    def make(overrides):
        t={}
        for lang,vs in ranked.items():
            v=overrides.get(lang,vs[0]);t[lang]=v
            if lang+'-latn' in CODES and latin(options[lang][v]):t[lang+'-latn']=options[lang][v]
        attach_reading(t,known)
        add_roman({'translations':t})
        return {k:v for k,v in t.items() if k in CODES}
    # All variants are tied to the SAME published sense, not separate senses.
    # Rotate one native lemma at a time; no combinatorial synonym explosion.
    yield make({})
    for lang,vs in ranked.items():
        for v in vs[1:]:yield make({lang:v})
    # Two-languages missing coverage can need alternative forms on both sides.
    for a,b in [('ko','ar'),('ko','ja'),('ko','zh'),('ar','ja'),('ar','zh')]:
        if a not in ranked or b not in ranked:continue
        for x,y in zip(ranked[a][1:8],ranked[b][1:8]):yield make({a:x,b:y})
def source_allowed(licence):
    v=str(licence or '').lower()
    if any(x in v for x in ('noncommercial','non-commercial','by-nc','no-derivatives','by-nd','research only','unknown')):return False
    return any(x in v for x in ('creativecommons.org/licenses/by/','creativecommons.org/licenses/by-sa/','creativecommons.org/publicdomain/','cc-by','cc by','cc0','wordnet','apache','mit license','bsd'))
def cygnet_groups(folder):
    for name in ('cygnet','provenance'):
        p=download(CYGNET+name+'.db.gz',folder/(name+'.db.gz'))
        with gzip.open(p,'rb') as src,(folder/(name+'.db')).open('wb') as dst:shutil.copyfileobj(src,dst)
        p.unlink()
    db=sqlite3.connect(folder/'cygnet.db')
    db.execute('ATTACH DATABASE ? AS prov',[str(folder/'provenance.db')])
    resources={code:{'code':code,'label':label,'license':lic,'url':url,'citation':cite} for code,label,lic,url,cite in db.execute('SELECT code,label,licence,url,citation FROM resources')}
    allowed={k:v for k,v in resources.items() if source_allowed(v['license'])}
    print('CYGNET ALLOWED SOURCES',sorted(allowed),flush=True)
    cur=db.execute("""SELECT sy.ili,sy.pos,l.code,f.form,pr.code
        FROM synsets sy JOIN senses s ON s.synset_rowid=sy.rowid
        JOIN entries e ON e.rowid=s.entry_rowid JOIN languages l ON l.rowid=e.language_rowid
        JOIN forms f ON f.entry_rowid=e.rowid AND f.rank=0
        JOIN prov.provenance p ON p.item_rowid=s.rowid
        JOIN prov.prov_tables pt ON pt.rowid=p.table_rowid AND pt.name='senses'
        JOIN prov.prov_resources pr ON pr.rowid=p.resource_rowid
        WHERE sy.pos IN ('ADV','VERB','r','v') AND sy.ili IS NOT NULL AND sy.ili<>''
        ORDER BY sy.ili,sy.pos""")
    for (ili,pos),items in itertools.groupby(cur,key=lambda x:x[:2]):
        opts=collections.defaultdict(dict);sources={}
        for _,_,code,value,resource in items:
            lang=MAP.get(code)
            if lang not in NATIVE or resource not in allowed or not accepted(lang,value):continue
            opts[lang][value]='';sources[lang+'\0'+value]=allowed[resource]
        if len(opts)<2 or 'en' not in opts:continue
        yield ADV if pos in ('ADV','r') else VERB,ili,opts,sources
    db.close()
def main():
    data=json.loads(ASSET.read_text(encoding='utf-8'));rows=data['terms'];previous=json.loads((DIST/'priority-final-coverage.json').read_text())
    original_count=previous['original_rows'];original=copy.deepcopy(rows[:original_count]);assert digest(original)==previous['original_sha256']
    before=digest(rows);known=readings(rows);ids={r['id'] for r in rows}
    trackers={c:Coverage(rows,c) for c in (ADV,VERB)}
    result={'before':{c:{'complete':v.complete(),'deficit':v.deficit()} for c,v in trackers.items()},'sources':{},'errors':{}}
    def add(cat,t,source,key,metadata):
        tracker=trackers[cat]
        if len(t)<2 or not tracker.gain(t):return False
        id='grammar-sprint:'+hashid([cat,key,sorted(t.items())])
        if id in ids:return False
        ids.add(id);tracker.add(t)
        rows.append({'id':id,'kind':'word','category':cat,'subtopic':'Adverbial equivalents' if cat==ADV else 'Frequent verbs',
            'translations':t,'source':source,'grammar_anchor':'en','grammar_limit':tracker.goal,
            'grammar_rank':100000+len(rows),'grammar_core':False,'corpus_group':'grammar',
            'review_status':'automatically extracted; native review pending',**metadata})
        return True
    # Reuse explicit grammar and bilingual reading evidence without modifying old records.
    for r in list(rows):
        cat=r['category']
        if cat not in trackers:
            cat={'adv':ADV,'verb':VERB}.get(r.get('pos'))
        if cat not in trackers:continue
        t={k:v for k,v in r['translations'].items() if k in CODES}
        attach_reading(t,known)
        add(cat,t,r.get('source','Existing attested dictionary'),r['id'],{'source_record':r['id'],'license':r.get('license','See source record')})
    print('AFTER EXISTING EVIDENCE',[(c,v.complete(),v.deficit()) for c,v in trackers.items()],flush=True)
    with tempfile.TemporaryDirectory() as tmp:
        folder=pathlib.Path(tmp)
        # Native sense-linked WordNet entries, with per-language license attribution.
        try:
            n=0
            for cat,ili,opts,sources in cygnet_groups(folder):
                if trackers[cat].deficit()==0:continue
                for t in candidates(opts,known):
                    provenance={l:sources[l+'\0'+t[l]] for l in NATIVE if l in t and l+'\0'+t[l] in sources}
                    if add(cat,t,'Cygnet 2026.05.12 / multilingual WordNet',ili,{'ili':ili,'source_provenance':provenance,'license':'Per-language source_provenance'}):n+=1
            result['sources']['Cygnet']=n
        except Exception as e:result['errors']['Cygnet']=repr(e)
        print('AFTER CYGNET',[(c,v.complete(),v.deficit()) for c,v in trackers.items()],result,flush=True)
        try:
            path=download(URL,folder/'english.jsonl');sha=hashlib.sha256();groups=[]
            with path.open('rb') as f:
                for line in f:
                    sha.update(line)
                    if b'"translations"' not in line:continue
                    try:e=json.loads(line)
                    except ValueError:continue
                    for cat,en,gloss,opts in sense_options(e):
                        if cat in trackers and trackers[cat].deficit():
                            groups.append((cat,en,gloss,opts))
                            for a,b in opts.get('ar',{}).items():
                                if latin(b):known[norm(a)].add(b)
            groups.sort(key=lambda x:(x[0]!=ADV,-freq('en',x[1]),-len(x[3]),x[1],x[2]))
            n=0
            for cat,en,gloss,opts in groups:
                if trackers[cat].deficit()==0:continue
                for t in candidates(opts,known):
                    if add(cat,t,'English Wiktionary / Wiktextract sense variants',[en,gloss],{'sense':gloss,'pos':'adv' if cat==ADV else 'verb','source_entry':en,'license':'CC BY-SA 4.0','source_sha256':sha.hexdigest()}):n+=1
            result['sources']['Wiktextract variants']=n
        except Exception as e:result['errors']['Wiktextract variants']=repr(e)
    assert digest(rows[:original_count])==previous['original_sha256']
    # Preserve all previously delivered rows, including grammar. Append only.
    old_count=len(data['terms']) # same list, digest of prefix verified below using previous rows count
    assert digest(rows[:previous['rows']])==before
    result['after']={c:{'complete':v.complete(),'deficit':v.deficit()} for c,v in trackers.items()}
    DIST.mkdir(exist_ok=True)
    (DIST/'adverb-sprint.json').write_text(json.dumps(result,ensure_ascii=False,indent=2))
    print('ADVERB SPRINT',json.dumps(result,ensure_ascii=False),flush=True)
    audit(rows,original)
    ASSET.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    (ASSET.parent/'adverb_sprint_attribution.txt').write_text('English Wiktionary / Wiktextract CC BY-SA 4.0. Cygnet 2026.05.12, per-entry source provenance and licenses retained. Automatic lexical alignments and readings not yet human reviewed.',encoding='utf-8')
if __name__=='__main__':main()
