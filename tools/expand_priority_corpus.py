#!/usr/bin/env python3
"""Build a licensed priority corpus without inventing word-sense joins."""
from functools import lru_cache
import concurrent.futures, hashlib, json, pathlib, re, sqlite3, subprocess, tempfile, time, unicodedata, urllib.request
from pypinyin import lazy_pinyin, Style
from pykakasi import kakasi

ROOT=pathlib.Path(__file__).resolve().parent.parent
ASSET=ROOT/'assets/data/quizlab_terms.json'
DIST=ROOT/'dist'
DCT='https://download.wikdict.com/dictionaries/sqlite/2_2026-11/'
FLORES='https://huggingface.co/datasets/DGME/FLORES-200/resolve/3cb4c84/'
LANGS={'en':'eng_Latn','it':'ita_Latn','es':'spa_Latn','fr':'fra_Latn','de':'deu_Latn','pt':'por_Latn','ru':'rus_Cyrl','zh':'zho_Hans','ja':'jpn_Jpan','ko':'kor_Hang','ar':'arb_Arab','ar-latn':'arb_Latn'}
ROMAN={'ru':'ru-latn','zh':'zh-latn','ja':'ja-latn','ko':'ko-latn','ar':'ar-latn'}
SCRIPT={'ru':r'[\u0400-\u052f]','zh':r'[\u3400-\u9fff]','ja':r'[\u3040-\u30ff\u3400-\u9fff]','ko':r'[\uac00-\ud7af]','ar':r'[\u0600-\u06ff]'}
PAIRS=[('en','it')]+[(a,b) for a in ('en','it') for b in ('es','fr','de','pt','ru')]
WORD_GOAL=3000
MIN_WORDS=2000
MIN_PHRASES=1000
KAKASI=kakasi()
RUS=dict(zip('абвгдежзийклмнопрстуфхцчшщъыьэюяё',['a','b','v','g','d','e','zh','z','i','y','k','l','m','n','o','p','r','s','t','u','f','kh','ts','ch','sh','shch','ʺ','y','ʹ','e','yu','ya','yo']))
def norm(s): return ' '.join(unicodedata.normalize('NFC',s).casefold().split())
@lru_cache(maxsize=100000)
def romanize(lang,s):
    if lang=='ru': return ''.join(RUS.get(c.lower(),c).capitalize() if c.isupper() else RUS.get(c,c) for c in s)
    if lang=='zh': return ' '.join(lazy_pinyin(s,style=Style.TONE,errors=lambda x:[x]))
    if lang=='ja': return ' '.join(x['hepburn'] for x in KAKASI.convert(s))
    if lang=='ko': return subprocess.run(['uconv','-x','Hangul-Latin'],input=s,text=True,capture_output=True,check=True).stdout
    return ''
def download(url,path):
    for attempt in range(3):
        try:
            request=urllib.request.Request(url,headers={'User-Agent':'WordWeaver corpus builder/1.0'})
            with urllib.request.urlopen(request,timeout=90) as response, path.open('wb') as out:
                while chunk:=response.read(1024*1024): out.write(chunk)
            if path.stat().st_size==0: raise ValueError('empty download')
            return path
        except Exception:
            if attempt==2: raise
            time.sleep(2**attempt)
def valid_word(s):
    return bool(s and len(s)<=65 and len(s.split())<=3 and not re.search(r'[\n\t|;()<>\[\]{}!?]',s) and any(c.isalpha() for c in s))
def key(row,a,b):
    t=row['translations']
    return (norm(t[a]),norm(t[b]))
def add_roman(row):
    t=row['translations']
    for old,new in {'ru_it':'ru-latn','zh_it':'zh-latn','ja_it':'ja-latn','ko_it':'ko-latn','ar_it':'ar-latn'}.items():
        if old in t and new not in t:t[new]=t[old]
    for lang,latn in ROMAN.items():
        native=t.get(lang,'')
        if not native or not re.search(SCRIPT[lang],native):continue
        if not t.get(latn):
            v=romanize(lang,native)
            if v.strip() and not re.search(SCRIPT[lang],v):t[latn]=v.strip()
def load_flores(folder):
    jobs=[(split,lang,code) for split in ('dev','devtest') for lang,code in LANGS.items()]
    def fetch(job):
        split,lang,code=job
        name=code+'.'+split
        path=download(FLORES+split+'/'+name,folder/name)
        rows=path.read_text(encoding='utf-8-sig').splitlines()
        expected={'dev':997,'devtest':1012}[split]
        if len(rows)!=expected or any(not v.strip() for v in rows):raise ValueError((name,len(rows),expected))
        return split,lang,rows
    data={}
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        for split,lang,rows in pool.map(fetch,jobs):data.setdefault(split,{})[lang]=rows
    result=[]
    for split,columns in data.items():
        for i in range(len(columns['en'])):
            t={lang:rows[i].strip() for lang,rows in columns.items()}
            t['ar-latn']=re.sub(r'(?<=[A-Za-z])([2356789])|([2356789])(?=[A-Za-z])',lambda m:{'2':'ʾ','3':'ʿ','5':'kh','6':'ṭ','7':'ḥ','8':'gh','9':'ṣ'}[m.group(0)],t['ar-latn'])
            n=len(t['en'].split())
            row={'id':f'flores200:{split}:{i+1}','kind':'phrase','category':'Reading & Translation',
                'subtopic':'Short sentences' if n<=12 else 'Long sentences' if n>25 else 'Intermediate sentences',
                'translations':t,'source':'FLORES-200 / '+split,'license':'CC BY-SA 4.0'}
            add_roman(row);result.append(row)
    return result
def load_dictionary(folder,pair,existing,topic_lookup,reverse=False):
    a,b=pair
    name=f'{b}-{a}.sqlite3' if reverse else f'{a}-{b}.sqlite3'
    path=download(DCT+name,folder/name)
    with sqlite3.connect(path) as db:
        cursor=db.execute('SELECT written_rep, trans_list FROM simple_translation WHERE max_score >= 100 ORDER BY rel_importance DESC, max_score DESC, written_rep')
        used=set(existing); used_source={x[0] for x in existing}; rows=[]
        for head,variants in cursor:
            if not isinstance(head,str) or not isinstance(variants,str):continue
            for variant in variants.split(' | '):
                source,target=(variant.strip(),head.strip()) if reverse else (head.strip(),variant.strip())
                if not valid_word(source) or norm(source) in used_source:continue
                if not valid_word(target) or (norm(source),norm(target)) in used:continue
                if b in SCRIPT and not re.search(SCRIPT[b],target):continue
                category,subtopic=topic_lookup.get((a,norm(source)),('Core Vocabulary','Common dictionary terms'))
                row={'id':'wikdict:'+a+'-'+b+':'+hashlib.sha256((source+'\0'+target).encode()).hexdigest()[:20],
                     'kind':'word','category':category,'subtopic':subtopic,
                     'translations':{a:source,b:target},'source':'WikDict '+name.removesuffix('.sqlite3')+' 2026-11','license':'CC BY-SA'}
                add_roman(row);rows.append(row)
                used.add((norm(source),norm(target)));used_source.add(norm(source))
                if not reverse or len(used_source)>=WORD_GOAL:break
            if len(used_source)>=WORD_GOAL:break
    print('WIKDICT',a,b,'new',len(rows),'distinct source words',len(used_source),flush=True)
    return rows
def coverage(terms):
    out={}
    for a in ('en','it'):
        for b in sorted(set(LANGS)|set(ROMAN.values())):
            if a==b:continue
            counts={}
            for kind in ('word','phrase'):
                rows=[r for r in terms if r['kind']==kind and a in r['translations'] and b in r['translations']]
                counts[kind]=len({key(r,a,b) for r in rows})
                counts[kind+'_unique_source']=len({key(r,a,b)[0] for r in rows})
            out[f'{a}>{b}']=counts
    return out
def main():
    data=json.loads(ASSET.read_text(encoding='utf-8'))
    terms=data['terms']; before=coverage(terms)
    for row in terms:add_roman(row)
    topic_lookup={}
    for row in terms:
        if row['kind']!='word':continue
        for a in ('en','it'):
            if a in row['translations']:topic_lookup.setdefault((a,norm(row['translations'][a])),(row['category'],row['subtopic']))
    with tempfile.TemporaryDirectory() as tmp:
        folder=pathlib.Path(tmp)
        # Direct dictionary pairs; no uncertain English pivot joins.
        tasks=[]
        for a,b in PAIRS:
            existing={key(r,a,b) for r in terms if r['kind']=='word' and a in r['translations'] and b in r['translations']}
            if len({x[0] for x in existing})<WORD_GOAL:tasks.append((a,b,existing))
        with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
            jobs=[pool.submit(load_dictionary,folder,(a,b),existing,topic_lookup) for a,b,existing in tasks]
            for job in jobs:terms.extend(job.result())
        # Fill sparse direct dictionaries using attested reverse entries only.
        for a,b in PAIRS+[('it','en')]:
            existing={key(r,a,b) for r in terms if r['kind']=='word' and a in r['translations'] and b in r['translations']}
            if len({x[0] for x in existing})<WORD_GOAL:
                terms.extend(load_dictionary(folder,(a,b),existing,topic_lookup,reverse=True))
        terms.extend(load_flores(folder))
    after=coverage(terms)
    issues=[]
    for a,b in PAIRS+[('it','en')]:
        if after[f'{a}>{b}']['word_unique_source']<MIN_WORDS:issues.append(f'{a}>{b}: word count below {MIN_WORDS}')
    for a in ('en','it'):
        for b in sorted(set(LANGS)|set(ROMAN.values())):
            if a!=b and after[f'{a}>{b}']['phrase_unique_source']<MIN_PHRASES:issues.append(f'{a}>{b}: phrase count below {MIN_PHRASES}')
        if after[f'{a}>ru-latn']['word_unique_source']<MIN_WORDS:issues.append(f'{a}>ru-latn: word count below {MIN_WORDS}')
    DIST.mkdir(exist_ok=True)
    notice='Vocabulary adaptations from WikDict (Karl Bartel, Wiktionary contributors via DBnary; CC BY-SA; https://www.wikdict.com/page/download), FLORES-200 (NLLB Team et al.; CC BY-SA 4.0; https://github.com/facebookresearch/flores/tree/main/flores200). Adaptations: selection, topic grouping, romanization. License: https://creativecommons.org/licenses/by-sa/4.0/\n'
    (ASSET.parent/'priority_corpus_attribution.txt').write_text(notice,encoding='utf-8')
    (DIST/'priority-corpus-attribution.txt').write_text(notice,encoding='utf-8')
    report={'before':before,'after':after,'rows':len(terms),'word_minimum':MIN_WORDS,'word_goal':WORD_GOAL,'phrase_minimum':MIN_PHRASES,'issues':issues,
            'sources':{'WikDict':DCT,'FLORES-200':'https://github.com/facebookresearch/flores/tree/main/flores200','mirror':FLORES},
            'limitations':['Dictionary entries are sense-ranked, not human-reviewed individually.','FLORES sentences are reading/translation material, not exclusively everyday dialogue.','Russian transliteration is orthographic; Chinese/Japanese/Korean readings are automatically generated and may need corrections.','Arabic Romanized uses published Arabizi with consonant substitutions.']}
    (DIST/'priority-corpus-coverage.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    data.update(version=4,terms=terms,source='Original corpus + published web + WikDict + FLORES-200')
    ASSET.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    print(json.dumps(after,ensure_ascii=False));print('Coverage issues:',issues)
    if issues:raise SystemExit('Priority corpus did not satisfy coverage gate: '+str(issues))
if __name__=='__main__':main()
