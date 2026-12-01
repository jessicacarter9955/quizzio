#!/usr/bin/env python3
"""Independent recovery pass: actual attested meaning IDs and sentence links.
No generated translations, language aliases or spelling-based pivot joins.
"""
import bz2, collections, concurrent.futures, csv, hashlib, io, json, pathlib, re, sqlite3, tarfile, tempfile
from expand_priority_corpus import ASSET,DIST,add_roman,download,norm,valid_word
from expand_global_corpus import ISO,GOAL,supported,matrix
from grammar_decks import report_grammar

PANLEX='https://huggingface.co/datasets/cointegrated/panlex-meanings/resolve/ec6b80191128ec0b2de02452895498d22c8c2587/data/'
TATOEBA='https://downloads.tatoeba.org/exports/'
# Exact standards only. Norwegian Bokmal is nob, Montenegrin cnr, etc.
# Tatoeba identifies Mandarin as cmn and Standard Arabic as ara in its export.
SENTENCE_ISO={**ISO,'ar':'ara'}
MAX_NEW_WORD_ROWS=35000
MAX_NEW_SENTENCE_ROWS=15000

class Deficits:
    def __init__(self,rows,codes,kind,goal):
        self.codes=set(codes);self.goal=goal;self.seen=collections.defaultdict(set)
        self.kind=kind
        for row in rows:
            if row['kind']==kind and not row['category'].startswith('Grammar | '):self.add(row)
    def improvements(self,row):
        t={k:norm(v) for k,v in row['translations'].items() if k in self.codes and v}
        for a,v in t.items():
            for b in t:
                if a!=b:
                    s=self.seen[a,b]
                    if len(s)<self.goal and v not in s:yield a,b,v
    def add(self,row):
        changed=list(self.improvements(row))
        for a,b,v in changed:self.seen[a,b].add(v)
        return bool(changed)
    def missing(self):
        return [(a,b,self.goal-len(self.seen[a,b])) for a in sorted(self.codes) for b in sorted(self.codes) if a!=b and len(self.seen[a,b])<self.goal]

def lexical(terms,codes,folder,errors):
    import duckdb
    db=duckdb.connect(str(folder/'panlex.duckdb'))
    db.execute("SET memory_limit='2GB'")
    db.execute("SET threads=4")
    db.execute("CREATE TABLE forms(meaning BIGINT,lang VARCHAR,txt VARCHAR)")
    # Each file is released per exact ISO code. Keep only the generic variety
    # rather than silently teaching dialects or historical variants.
    def fetch(item):
        lang,iso=item
        try:return lang,iso,download(PANLEX+iso+'.tsv',folder/(iso+'.tsv')),None
        except Exception as e:return lang,iso,None,str(e)
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        for lang,iso,path,err in pool.map(fetch,[(a,b) for a,b in ISO.items() if a in codes]):
            if err:
                errors['panlex:'+lang]=err;continue
            try:
                # Quoting disabled: source is a tab-separated dump.
                db.execute("""
                    INSERT INTO forms
                    SELECT try_cast(meaning AS BIGINT), ?, min(trim(txt))
                    FROM read_csv(?, delim='\t',header=true,all_varchar=true,quote='',ignore_errors=true)
                    WHERE langvar_uid=? AND try_cast(meaning AS BIGINT) IS NOT NULL
                      AND length(trim(txt)) BETWEEN 1 AND 65
                      AND regexp_matches(txt,'\\p{L}')
                      AND NOT regexp_matches(txt,'[;|<>()\\[\\]{}!?]')
                      AND NOT regexp_matches(trim(txt),'\\S+\\s+\\S+\\s+\\S+\\s+\\S+')
                    GROUP BY meaning
                """,[lang,str(path),iso+'-000'])
                print('PanLex',lang,db.execute('SELECT count(*) FROM forms WHERE lang=?',[lang]).fetchone()[0],flush=True)
            except Exception as e:errors['panlex:'+lang]=str(e)
            finally:path.unlink(missing_ok=True)
    # Prefer broad direct meanings, then process remaining pairwise meanings.
    # No English pivot or transitive graph expansion.
    db.execute("""CREATE TABLE candidates AS
        SELECT meaning,list(lang ORDER BY lang) langs,list(txt ORDER BY lang) texts,count(*) n
        FROM forms GROUP BY meaning HAVING count(*)>=2""")
    d=Deficits(terms,codes,'word',GOAL['word']);out=[]
    cur=db.execute('SELECT meaning,langs,texts FROM candidates ORDER BY n DESC,meaning')
    while batch:=cur.fetchmany(2000):
        for mid,langs,texts in batch:
            t={a:b for a,b in zip(langs,texts) if valid_word(b)}
            if len(t)<2:continue
            row={'id':'panlex:'+str(mid),'kind':'word','category':'Core Vocabulary','subtopic':'PanLex dictionary',
                 'translations':t,'source':'PanLex 2024-03-01','license':'CC0 1.0','meaning_id':mid}
            # Precheck native coverage first; Latin variants are derived only
            # from an attested native form, never from another language.
            if not any(d.improvements(row)) and not any(a in t for a in ('ru','zh','ja','ko')):continue
            add_roman(row)
            if d.add(row):out.append(row)
            if len(out)>=MAX_NEW_WORD_ROWS:break
        if len(out)>=MAX_NEW_WORD_ROWS:break
    db.close()
    print('PANLEX RECOVERY',len(out),'remaining directed gaps',len(d.missing()),flush=True)
    return out

def stream_member(path):
    # Official Tatoeba .tar.bz2 archives contain one TSV file.
    with tarfile.open(path,'r:bz2') as archive:
        for member in archive:
            if member.isfile():
                with io.TextIOWrapper(archive.extractfile(member),encoding='utf-8',errors='strict') as stream:
                    yield from stream

def sentence_recovery(terms,codes,folder,errors):
    # Use CC0-only export: no author/attribution ambiguity; do not import audio.
    import duckdb
    db=duckdb.connect(str(folder/'sentences.duckdb'))
    db.execute("SET memory_limit='2GB'")
    sent=download(TATOEBA+'sentences_CC0.tar.bz2',folder/'sentences.tar.bz2')
    links=download(TATOEBA+'links.tar.bz2',folder/'links.tar.bz2')
    iso={v:k for k,v in SENTENCE_ISO.items() if k in codes}
    sfile=folder/'sentences.tsv';lfile=folder/'links.tsv'
    with sfile.open('w',encoding='utf-8',newline='') as f:
        writer=csv.writer(f,delimiter='\t',quoting=csv.QUOTE_MINIMAL)
        for line in stream_member(sent):
            cols=line.rstrip('\n').split('\t',3)
            if len(cols)<3:continue
            id,lang,txt=cols[:3]
            if id.isdigit() and lang in iso and 3<=len(txt.strip())<=180 and len(txt.split())<=24:
                writer.writerow((id,iso[lang],txt.strip()))
    with lfile.open('w',encoding='utf-8') as f:
        for line in stream_member(links):
            c=line.strip().split('\t')
            if len(c)==2 and all(x.isdigit() for x in c):f.write(line)
    db.execute("CREATE TABLE sentences AS SELECT * FROM read_csv(?,header=false,delim='\t',columns={'id':'BIGINT','lang':'VARCHAR','txt':'VARCHAR'})",[str(sfile)])
    db.execute("CREATE TABLE links AS SELECT * FROM read_csv(?,header=false,delim='\t',columns={'a':'BIGINT','b':'BIGINT'})",[str(lfile)])
    # English-centered DIRECT links only. Every translation refers to the
    # same sentence ID, not text equality or connected-component transitivity.
    db.execute("""CREATE TABLE aligned AS
      SELECT anchor,lang,min(txt) txt FROM (
        SELECT e.id anchor,t.lang,t.txt FROM links l JOIN sentences e ON e.id=l.a AND e.lang='en'
        JOIN sentences t ON t.id=l.b AND t.lang<>'en'
        UNION ALL SELECT id,lang,txt FROM sentences WHERE lang='en'
      ) GROUP BY anchor,lang""")
    cur=db.execute("""SELECT anchor,list(lang ORDER BY lang),list(txt ORDER BY lang)
       FROM aligned GROUP BY anchor HAVING count(*)>=2 ORDER BY count(*) DESC,anchor""")
    d=Deficits(terms,codes,'phrase',GOAL['phrase']);out=[]
    while batch:=cur.fetchmany(2000):
        for mid,langs,texts in batch:
            row={'id':'tatoeba-cc0:'+str(mid),'kind':'phrase','category':'Conversation',
                 'subtopic':'Short parallel sentences','translations':dict(zip(langs,texts)),
                 'source':'Tatoeba CC0 sentences / direct links','license':'CC0 1.0'}
            if not any(d.improvements(row)):continue
            add_roman(row)
            if d.add(row):out.append(row)
            if len(out)>=MAX_NEW_SENTENCE_ROWS:break
        if len(out)>=MAX_NEW_SENTENCE_ROWS:break
    db.close()
    print('TATOEBA RECOVERY',len(out),'remaining directed gaps',len(d.missing()),flush=True)
    return out

def audit(terms,codes,errors,baseline):
    general=[r for r in terms if not r['category'].startswith('Grammar | ')]
    after=matrix(general,codes)
    gaps=[{'source':a,'target':b,**v} for a,bs in after.items() for b,v in bs.items() if any(v[k]<goal for k,goal in GOAL.items())]
    stats={'languages':len(codes),'directions':len(codes)*(len(codes)-1),
           'target':GOAL,'fully_covered':len(codes)*(len(codes)-1)-len(gaps),
           'word_pairs_at_target':sum(v['word']>=GOAL['word'] for bs in after.values() for v in bs.values()),
           'phrase_pairs_at_target':sum(v['phrase']>=GOAL['phrase'] for bs in after.values() for v in bs.values()),
           'gaps':gaps,'source_errors':errors,'before':baseline,'after':after,
           'rows':len(terms),'status':'complete' if not gaps else 'partial'}
    DIST.mkdir(exist_ok=True)
    (DIST/'recovery-coverage.json').write_text(json.dumps(stats,ensure_ascii=False))
    report_grammar(terms,codes,DIST)
    grammar=json.loads((DIST/'grammar-coverage.json').read_text())
    required={k:v for k,v in grammar['topics'].items() if v['goal_per_pair'] is not None}
    missing_topics={k:stats['directions']-v['pairings_at_goal'] for k,v in required.items()}
    stats['grammar_pairs_below_target']=missing_topics
    stats['full_gate']=not gaps and len(required)==4 and not any(missing_topics.values()) and not errors
    (DIST/'recovery-coverage.json').write_text(json.dumps(stats,ensure_ascii=False))
    summary={k:v for k,v in stats.items() if k not in ('before','after','gaps')}
    print('COVERAGE RECOVERY SUMMARY',json.dumps(summary,ensure_ascii=False),flush=True)
    bylang={}
    for a,bs in after.items():
        bylang[a]={'min_words':min(v['word'] for v in bs.values()),'min_phrases':min(v['phrase'] for v in bs.values()),
                  'word_gaps':sum(v['word']<GOAL['word'] for v in bs.values()),'phrase_gaps':sum(v['phrase']<GOAL['phrase'] for v in bs.values())}
    print('PER-LANGUAGE GAPS',json.dumps(bylang),flush=True)
    return stats

def main():
    data=json.loads(ASSET.read_text(encoding='utf-8'));terms=data['terms'];codes=supported();errors={}
    baseline=matrix([r for r in terms if not r['category'].startswith('Grammar | ')],codes)
    with tempfile.TemporaryDirectory() as tmp:
        folder=pathlib.Path(tmp)
        for name,fn in [('panlex',lexical),('tatoeba',sentence_recovery)]:
            work=folder/name;work.mkdir()
            try:terms.extend(fn(terms,codes,work,errors))
            except Exception as e:errors[name]=repr(e);print(name,'failed',repr(e),flush=True)
    data['terms']=terms;data['version']=6
    ASSET.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    (ASSET.parent/'recovery_attribution.txt').write_text('PanLex 20240301 database, CC0 1.0, https://panlex.org/snapshot; curated split cointegrated/panlex-meanings. Tatoeba CC0 sentences and direct links, https://tatoeba.org/en/downloads. Selection and transliteration by WordWeaver. Dictionary and community translations are not individually human-reviewed.',encoding='utf-8')
    audit(terms,codes,errors,baseline)

if __name__=='__main__':main()
