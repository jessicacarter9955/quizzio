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
MAX_NEW_WORD_ROWS=60000
MAX_NEW_SENTENCE_ROWS=15000

class Deficits:
    """Track only distinct source expressions using target-language bitsets."""
    def __init__(self,rows,codes,kind,goal,category=None):
        self.codes=set(codes);self.goal=goal;self.index={c:i for i,c in enumerate(sorted(codes))}
        self.counts=collections.Counter();self.seen=collections.defaultdict(dict)
        for row in rows:
            if row['kind']!=kind:continue
            if category is not None and row['category']!=category:continue
            if category is None and row['category'].startswith('Grammar | '):continue
            self.add(row)
    def improvements(self,row):
        t={k:norm(v) for k,v in row['translations'].items() if k in self.codes and v}
        for a,v in t.items():
            previous=self.seen[a].get(v,0)
            for b in t:
                if a!=b and self.counts[a,b]<self.goal and not (previous&(1<<self.index[b])):
                    yield a,b,v
    def add(self,row):
        changed=list(self.improvements(row))
        for a,b,v in changed:
            self.seen[a][v]=self.seen[a].get(v,0)|(1<<self.index[b])
            self.counts[a,b]+=1
        return bool(changed)
    def missing(self):
        return [(a,b,self.goal-self.counts[a,b]) for a in sorted(self.codes) for b in sorted(self.codes) if a!=b and self.counts[a,b]<self.goal]

def lexical(terms,codes,folder,errors):
    import duckdb
    db=duckdb.connect(str(folder/'panlex.duckdb'))
    db.execute("SET memory_limit='2GB'")
    db.execute("SET threads=1")
    db.execute("SET preserve_insertion_order=false")
    db.execute("SET temp_directory=?",[str(folder/'spill')])
    db.execute("CREATE TABLE forms(meaning BIGINT,lang VARCHAR,txt VARCHAR)")
    # Each file is released per exact ISO code. Keep only the generic variety
    # rather than silently teaching dialects or historical variants.
    def fetch(item):
        lang,iso=item
        try:return lang,iso,download(PANLEX+iso+'.tsv',folder/(iso+'.tsv')),None
        except Exception as e:return lang,iso,None,str(e)
    # Discover available ISO files from pinned repository metadata; a missing
    # language is explicitly reported, rather than retrying known absent files.
    import urllib.request
    meta='https://huggingface.co/api/datasets/cointegrated/panlex-meanings/revision/ec6b80191128ec0b2de02452895498d22c8c2587'
    with urllib.request.urlopen(meta,timeout=60) as r:
        available={x['rfilename'] for x in json.load(r)['siblings']}
    jobs=[]
    for a,b in {**ISO,'et':'ekk'}.items():
        if a not in codes:continue
        if 'data/'+b+'.tsv' in available:jobs.append((a,b))
        else:errors['panlex:'+a]='No file for exact ISO standard '+b
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
        for lang,iso,path,err in pool.map(fetch,jobs):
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
    # Partition by meaning ID before constructing lists. DuckDB's global list
    # aggregate can exhaust RAM even with a disk-backed database.
    # Each complete meaning stays in exactly one partition.
    partition=folder/'partitions'
    db.execute("COPY (SELECT *, meaning % 128 AS bucket FROM forms) TO ? (FORMAT PARQUET, PARTITION_BY (bucket))",[str(partition)])
    d=Deficits(terms,codes,'word',GOAL['word']);out=[]
    files=sorted(partition.glob('bucket=*/*.parquet'))
    if not files:raise ValueError('No PanLex partitions produced')
    buckets=collections.defaultdict(list)
    for p in files:buckets[p.parent.name].append(str(p))
    checkpoint=folder/'panlex-progress.jsonl'
    with checkpoint.open('w',encoding='utf-8') as journal:
        # Scan broad concepts first across *all* buckets, then rarer ones.
        # Each query aggregates a bounded fraction of the source.
        for minimum,maximum in [(12,1000),(5,11),(2,4)]:
            for bucket,paths in sorted(buckets.items()):
                try:
                    cur=db.execute("""SELECT meaning,list(lang ORDER BY lang),list(txt ORDER BY lang),count(*) n
                      FROM read_parquet(?, hive_partitioning=false)
                      GROUP BY meaning HAVING count(*) BETWEEN ? AND ?
                      ORDER BY n DESC,meaning""",[paths,minimum,maximum])
                    while batch:=cur.fetchmany(512):
                        for mid,langs,texts,n in batch:
                            t={a:b for a,b in zip(langs,texts) if valid_word(b)}
                            if len(t)<2:continue
                            row={'id':'panlex:'+str(mid),'kind':'word','category':'Core Vocabulary','subtopic':'PanLex dictionary',
                                 'translations':t,'source':'PanLex 2024-03-01','license':'CC0 1.0','meaning_id':mid}
                            # Romanize only if a remaining relevant direction
                            # can benefit, including native-script-to-Latin pairs.
                            if not any(d.improvements(row)):
                                relevant=False
                                for native in ('ru','zh','ja','ko'):
                                    lat=native+'-latn'
                                    if native in t and any(d.counts[lat,x]<d.goal or d.counts[x,lat]<d.goal for x in t):
                                        relevant=True;break
                                if not relevant:continue
                            add_roman(row)
                            if d.add(row):
                                out.append(row)
                                journal.write(json.dumps(row,ensure_ascii=False)+'\n')
                            if len(out)>=MAX_NEW_WORD_ROWS:break
                        if len(out)>=MAX_NEW_WORD_ROWS:break
                    journal.flush()
                except Exception as e:
                    errors['panlex-partition:'+str(minimum)+':'+bucket]=str(e)
                    print('PanLex partition failed',bucket,repr(e),flush=True)
                if len(out)>=MAX_NEW_WORD_ROWS:break
            print('PANLEX TIER',minimum,maximum,'rows',len(out),'gaps',len(d.missing()),flush=True)
            if len(out)>=MAX_NEW_WORD_ROWS or not d.missing():break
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
    # Use the detailed public CC BY export, preserving the original sentence IDs and author handles. No audio.
    import duckdb
    db=duckdb.connect(str(folder/'sentences.duckdb'))
    db.execute("SET memory_limit='2GB'")
    sent=download(TATOEBA+'sentences_detailed.tar.bz2',folder/'sentences.tar.bz2')
    links=download(TATOEBA+'links.tar.bz2',folder/'links.tar.bz2')
    iso={v:k for k,v in SENTENCE_ISO.items() if k in codes}
    sfile=folder/'sentences.tsv';lfile=folder/'links.tsv'
    with sfile.open('w',encoding='utf-8',newline='') as f:
        writer=csv.writer(f,delimiter='\t',quoting=csv.QUOTE_MINIMAL)
        for line in stream_member(sent):
            cols=line.rstrip('\n').split('\t')
            if len(cols)<3:continue
            id,lang,txt=cols[:3]
            if id.isdigit() and lang in iso and 3<=len(txt.strip())<=180 and len(txt.split())<=24:
                writer.writerow((id,iso[lang],txt.strip(),cols[3] if len(cols)>3 else ''))
    with lfile.open('w',encoding='utf-8') as f:
        for line in stream_member(links):
            c=line.strip().split('\t')
            if len(c)==2 and all(x.isdigit() for x in c):f.write(line)
    db.execute("CREATE TABLE sentences AS SELECT * FROM read_csv(?,header=false,delim='\t',columns={'id':'BIGINT','lang':'VARCHAR','txt':'VARCHAR','author':'VARCHAR'})",[str(sfile)])
    db.execute("CREATE TABLE links AS SELECT * FROM read_csv(?,header=false,delim='\t',columns={'a':'BIGINT','b':'BIGINT'})",[str(lfile)])
    # English-centered DIRECT links only. Every translation refers to the
    # same sentence ID, not text equality or connected-component transitivity.
    db.execute("""CREATE TABLE aligned AS
      SELECT anchor,lang,arg_min(txt,id) txt,min(id) sentence_id,arg_min(author,id) author FROM (
        SELECT e.id anchor,t.lang,t.txt,t.id,t.author FROM links l JOIN sentences e ON e.id=l.a AND e.lang='en'
        JOIN sentences t ON t.id=l.b AND t.lang<>'en'
        UNION ALL SELECT id,lang,txt,id,author FROM sentences WHERE lang='en'
      ) GROUP BY anchor,lang""")
    cur=db.execute("""SELECT anchor,list(lang ORDER BY lang),list(txt ORDER BY lang),list(sentence_id ORDER BY lang),list(author ORDER BY lang)
       FROM aligned GROUP BY anchor HAVING count(*)>=2 ORDER BY count(*) DESC,anchor""")
    d=Deficits(terms,codes,'phrase',GOAL['phrase']);out=[]
    while batch:=cur.fetchmany(2000):
        for mid,langs,texts,ids,authors in batch:
            row={'id':'tatoeba:'+str(mid),'kind':'phrase','category':'Conversation',
                 'subtopic':'Short parallel sentences','translations':dict(zip(langs,texts)),
                 'source':'Tatoeba / direct links','license':'CC BY 2.0 FR','attribution':{lang:{'id':id,'author':author or 'Tatoeba contributors','url':'https://tatoeba.org/en/sentences/show/'+str(id)} for lang,id,author in zip(langs,ids,authors)}}
            if not any(d.improvements(row)) and not any(a in row['translations'] for a in ('ru','zh','ja','ko')):continue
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
    stats['closed_topic_pairing_gaps']={k:stats['directions']-v['covered_pairings'] for k,v in grammar['topics'].items() if v['goal_per_pair'] is None}
    # Finite grammatical classes are language-dependent; absence must be
    # reported and never manufactured. Require at least one attested
    # functional equivalent per pairing to call the entire request complete.
    stats['full_gate']=not gaps and len(required)==4 and not any(missing_topics.values()) and not any(stats['closed_topic_pairing_gaps'].values()) and not errors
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
    import os
    with tempfile.TemporaryDirectory() as tmp:
        folder=pathlib.Path(tmp)
        from modern_wiktionary import recover
        stages=[('modern_wiktionary',lambda t,c,f,e:recover(t,c,f,e,Deficits)),('panlex',lexical),('tatoeba',sentence_recovery)]
        selected=set(os.environ.get('RECOVERY_STAGES','modern_wiktionary,panlex,tatoeba').split(','))
        for name,fn in stages:
            if name not in selected:continue
            work=folder/name;work.mkdir()
            try:terms.extend(fn(terms,codes,work,errors))
            except Exception as e:errors[name]=repr(e);print(name,'failed',repr(e),flush=True)
    # Preserve frequency preference across old and modern grammar sources.
    from wordfreq import zipf_frequency
    regular=[r for r in terms if not r['category'].startswith('Grammar | ')]
    grammar=[r for r in terms if r['category'].startswith('Grammar | ')]
    grammar.sort(key=lambda r:(r['category'],-zipf_frequency(r['translations'].get('en',''),'en'),-len(r['translations']),r['id']))
    terms=regular+grammar
    data['terms']=terms;data['version']=6
    ASSET.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    (ASSET.parent/'recovery_attribution.txt').write_text('PanLex 20240301 database, CC0 1.0, https://panlex.org/snapshot; curated split cointegrated/panlex-meanings. English Wiktionary contributors, CC BY-SA 4.0, https://en.wiktionary.org; Wiktextract by Tatu Ylonen (LREC 2022), https://kaikki.org. Tatoeba contributors, CC BY 2.0 France, https://tatoeba.org/en/downloads; original author and sentence URLs preserved in each record. Selection and transliteration by WordWeaver. Dictionary and community translations are not individually human-reviewed.',encoding='utf-8')
    audit(terms,codes,errors,baseline)

if __name__=='__main__':main()
