#!/usr/bin/env python3
"""Build a concept-aligned, multi-language extension and audit all directions.
Never create cross-language word matches from spelling alone.
"""
import collections, concurrent.futures, csv, hashlib, io, json, pathlib, re, tarfile, tempfile
from expand_priority_corpus import ASSET,DIST,FLORES,LANGS,ROMAN,add_roman,download,norm,valid_word

ROOT=ASSET.parents[2]
# Explicit mappings only. Distinct standards/dialects are not aliases.
FLORES_MAP={
 **LANGS,'hi':'hin_Deva','tr':'tur_Latn','pl':'pol_Latn','nl':'nld_Latn','sv':'swe_Latn',
 'no':'nob_Latn','da':'dan_Latn','fi':'fin_Latn','cs':'ces_Latn','hu':'hun_Latn','ro':'ron_Latn',
 'bg':'bul_Cyrl','hr':'hrv_Latn','sk':'slk_Latn','sl':'slv_Latn','et':'est_Latn',
 'lv':'lvs_Latn','lt':'lit_Latn','mt':'mlt_Latn','ga':'gle_Latn','cy':'cym_Latn','eu':'eus_Latn',
 'ca':'cat_Latn','gl':'glg_Latn','is':'isl_Latn','mk':'mkd_Cyrl','sr':'srp_Cyrl','bs':'bos_Latn',
 'sq':'als_Latn','uk':'ukr_Cyrl','be':'bel_Cyrl','hy':'hye_Armn','ka':'kat_Geor',
 'he':'heb_Hebr','fa':'pes_Arab','ur':'urd_Arab','bn':'ben_Beng','ta':'tam_Taml',
 'te':'tel_Telu','ml':'mal_Mlym','kn':'kan_Knda','gu':'guj_Gujr','pa':'pan_Guru',
 'mr':'mar_Deva','ne':'npi_Deva','si':'sin_Sinh','my':'mya_Mymr','km':'khm_Khmr',
 'lo':'lao_Laoo','th':'tha_Thai','vi':'vie_Latn','id':'ind_Latn','ms':'zsm_Latn',
 'tl':'tgl_Latn','sw':'swh_Latn','zu':'zul_Latn','af':'afr_Latn','am':'amh_Ethi',
 'so':'som_Latn','ha':'hau_Latn','yo':'yor_Latn','ig':'ibo_Latn',
}
# The ISO aliases below select the particular published standard, not a
# neighbouring language. Montenegrin remains distinct from Serbian.
ISO={'en':'eng','it':'ita','es':'spa','fr':'fra','de':'deu','pt':'por','ru':'rus','zh':'cmn',
 'ja':'jpn','ko':'kor','ar':'arb','hi':'hin','tr':'tur','pl':'pol','nl':'nld','sv':'swe','no':'nob',
 'da':'dan','fi':'fin','cs':'ces','hu':'hun','ro':'ron','bg':'bul','hr':'hrv','sk':'slk',
 'sl':'slv','et':'est','lv':'lvs','lt':'lit','mt':'mlt','ga':'gle','cy':'cym','eu':'eus',
 'ca':'cat','gl':'glg','is':'isl','mk':'mkd','sr':'srp','bs':'bos','me':'cnr','sq':'als',
 'uk':'ukr','be':'bel','hy':'hye','ka':'kat','he':'heb','fa':'pes','ur':'urd','bn':'ben',
 'ta':'tam','te':'tel','ml':'mal','kn':'kan','gu':'guj','pa':'pan','mr':'mar','ne':'npi',
 'si':'sin','my':'mya','km':'khm','lo':'lao','th':'tha','vi':'vie','id':'ind','ms':'zsm',
 'tl':'tgl','sw':'swh','zu':'zul','af':'afr','am':'amh','so':'som','ha':'hau','yo':'yor','ig':'ibo'}
ZENODO='https://zenodo.org/records/1286991/files/enwiktionary_translations.tar.gz?download=1'
GLOTTOLOG='https://raw.githubusercontent.com/glottolog/glottolog-cldf/84977fcab99ddca540550ba99984a32e908a7fcf/cldf/languages.csv'
GOAL={'word':3000,'phrase':2000}
MAX_CONCEPTS=45000
def supported():
    p=ROOT/'lib/models/language.dart'
    return list(dict.fromkeys(re.findall(r"code:\s*'([^']+)'",p.read_text())))
def extend_sentences(terms,folder,errors):
    rows={r['id']:r for r in terms if r['id'].startswith('flores200:')}
    extras={k:v for k,v in FLORES_MAP.items() if k not in LANGS}
    def fetch(item):
        lang,code=item
        try:
            for split,n in [('dev',997),('devtest',1012)]:
                name=code+'.'+split
                path=download(FLORES+split+'/'+name,folder/name)
                lines=path.read_text(encoding='utf-8-sig').splitlines()
                if len(lines)!=n or any(not v.strip() for v in lines):raise ValueError((name,len(lines),n))
                for i,text in enumerate(lines):
                    rows[f'flores200:{split}:{i+1}']['translations'][lang]=text.strip()
            print('FLORES',lang,'2009 aligned sentences',flush=True)
        except Exception as e:
            errors['phrase:'+lang]=str(e)
    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as pool:list(pool.map(fetch,extras.items()))
    return set(FLORES_MAP)-{k.split(':')[1] for k in errors if k.startswith('phrase:')}

def field(s):return re.sub(r'[^a-z0-9]','',s.lower().lstrip('\ufeff'))
def pick(headers,*names):return next((headers[n] for n in names if n in headers),None)
def member_rows(archive,member):
    stream=io.TextIOWrapper(archive.extractfile(member),encoding='utf-8-sig',errors='strict',newline='')
    first=stream.readline()
    delimiter='\t' if first.count('\t')>=first.count(',') and '\t' in first else ','
    cols=next(csv.reader([first],delimiter=delimiter))
    return cols,csv.DictReader(stream,fieldnames=cols,delimiter=delimiter)
def load_glottolog(folder):
    iso_to_code={v:k for k,v in ISO.items()}
    path=download(GLOTTOLOG,folder/'languages.csv')
    mapping={**iso_to_code,**{k:k for k in ISO}}
    with path.open(encoding='utf-8-sig',newline='') as f:
        for row in csv.DictReader(f):
            headers={field(k):k for k in row}
            iso=pick(headers,'iso639p3code','iso6393','iso6393code')
            gc=pick(headers,'glottocode','id')
            if iso and gc and row.get(iso) in iso_to_code:
                mapping[row[gc]]=iso_to_code[row[iso]]
    # Some 2018 Wiktionary language IDs refer to the conventional language
    # rather than its later standard-variety ISO identifier. Only map
    # explicitly equivalent names; do not merge neighboring languages.
    exact_names={'arabic':'ar','standard arabic':'ar','modern standard arabic':'ar',
      'croatian':'hr','estonian':'et','standard estonian':'et','latvian':'lv',
      'standard latvian':'lv','serbian':'sr','bosnian':'bs','albanian':'sq',
      'standard albanian':'sq','persian':'fa','iranian persian':'fa',
      'eastern panjabi':'pa','punjabi (eastern)':'pa','montenegrin':'me',
      'norwegian bokmål':'no','malay (individual language)':'ms'}
    with path.open(encoding='utf-8-sig',newline='') as f:
        for row in csv.DictReader(f):
            headers={field(k):k for k in row}
            name=pick(headers,'name','glottologname')
            gc=pick(headers,'glottocode','id')
            if name and gc and (code:=exact_names.get(row[name].strip().casefold())):
                mapping.setdefault(row[gc],code)
    return mapping
def load_concepts(folder,terms,errors):
    mapping=load_glottolog(folder)
    path=download(ZENODO,folder/'wiktionary.tar.gz')
    h=hashlib.md5()
    with path.open('rb') as f:
        while chunk:=f.read(1048576):h.update(chunk)
    if h.hexdigest()!='98c640c85123470d926e02637562b629':
        raise ValueError('Published archive MD5 mismatch')
    groups={}; descriptions={}; candidates=[]
    with tarfile.open(path,'r:gz') as archive:
        members=[m for m in archive.getmembers() if m.isfile() and m.name.lower().endswith(('.tsv','.csv'))]
        print('Archive members:',[(m.name,m.size) for m in members],flush=True)
        iso_to_code={v:k for k,v in ISO.items()}
        for m in members:
            if m.name.endswith('/languages.csv'):
                _,reader=member_rows(archive,m)
                for row in reader:
                    code=iso_to_code.get(row.get('ISO639P3Code')) or mapping.get(row.get('Glottocode',''))
                    if code:
                        for value in (row.get('ID'),row.get('Glottocode')):
                            if value:mapping[value]=code
        print('Mapped language identifiers:',len(mapping),flush=True)
        for m in members:
            cols,_=member_rows(archive,m)
            print('Schema',m.name,cols,flush=True)
            h={field(c):c for c in cols}
            concept=pick(h,'conceptid','parameterid','concept','parameter')
            language=pick(h,'languageid','glottocode','languoid','language','doculect','lang')
            value=pick(h,'translation','form','value','word','text','entry')
            desc=pick(h,'description','conceptdescription','gloss','meaning','definition','conceptname','concept','source')
            if desc==concept:desc=None
            if concept and language and value:candidates.append((m,concept,language,value,desc))
            # CLDF parameter table can carry the English sense separately.
            elif not language:
                cid=pick(h,'id','conceptid','parameterid')
                label=pick(h,'name','description','concept','gloss','meaning')
                if cid and label and ('parameter' in m.name.lower() or 'concept' in m.name.lower()):
                    _,reader=member_rows(archive,m)
                    for row in reader:
                        if row.get(cid) and row.get(label):descriptions[row[cid]]=row[label]
        if not candidates:raise ValueError('No translation table with concept/language/value columns found')
        # Prefer the source table containing explicit English sense descriptions.
        m,c,l,v,d=max(candidates,key=lambda x:(x[4] is not None,x[0].size))
        _,reader=member_rows(archive,m)
        print('Selected source table',m.name,'fields',c,l,v,d,flush=True)
        seen_rows=0; selected_rows=0; lang_counts=collections.Counter(); examples=[]
        for row in reader:
            seen_rows+=1
            if len(examples)<5:examples.append({k:row.get(k) for k in (c,l,v,d) if k})
            cid=(row.get(c) or '').strip()
            lang=mapping.get((row.get(l) or '').strip())
            text=(row.get(v) or '').strip()
            if not cid or lang is None or not valid_word(text):continue
            if lang=='en':continue
            if d and row.get(d):descriptions.setdefault(cid,row[d])
            group=groups.setdefault(cid,{})
            group.setdefault(lang,text)
            selected_rows+=1;lang_counts[lang]+=1
        print('Source rows',seen_rows,'matched rows',selected_rows,'groups',len(groups),'language counts',dict(lang_counts),'examples',examples,flush=True)
    try:
        from wordfreq import zipf_frequency
    except ImportError:
        zipf_frequency=lambda *_:0
    topic_by_en={}
    for row in terms:
        t=row['translations']
        if row['kind']=='word' and t.get('en'):topic_by_en.setdefault(norm(t['en']),(row['category'],row['subtopic']))
    rows=[]
    for cid,t in groups.items():
        desc=descriptions.get(cid,'')
        # The published description is "English lemma/definition".
        # If no explicit sense can be recovered, do not infer English from IDs.
        en,sep,definition=desc.partition('/')
        en=en.strip()
        if not sep or not definition.strip() or not valid_word(en):continue
        if len(t)<1:continue
        t['en']=en
        category,subtopic=topic_by_en.get(norm(en),('Core Vocabulary','Common dictionary terms'))
        row={'id':'wiktionary-concept:'+hashlib.sha256(cid.encode()).hexdigest()[:20],
          'kind':'word','category':category,'subtopic':subtopic,
          'translations':t,'source':'Tresoldi 2018 / English Wiktionary','sense':definition.strip(),'license':'CC BY-SA 4.0'}
        # Prefer commonly used lemmas, but coverage is an independent criterion.
        score=zipf_frequency(en,'en')
        rows.append((score,len(t),row))
    if not rows:raise ValueError('No concept-aligned lexical rows recovered; inspect archive schema')
    rows.sort(key=lambda x:(x[0]>=3,x[1],x[0]),reverse=True)
    # First select the broadly attested concepts. Then expand specifically for
    # low-coverage language directions until budget is reached.
    chosen=[]
    remaining=[]
    for score,n,row in rows:
        if len(chosen)<12000:chosen.append(row)
        else:remaining.append(row)
    covered=collections.defaultdict(set)
    def improvements(row,apply=False):
        t={k:norm(v) for k,v in row['translations'].items() if v}
        changed=False
        for a,value in t.items():
            for b in t:
                if a==b:continue
                seen=covered[a,b]
                if len(seen)<GOAL['word'] and value not in seen:
                    if not apply:return True
                    seen.add(value);changed=True
        return changed
    for row in chosen:improvements(row,True)
    for row in remaining:
        if len(chosen)>=MAX_CONCEPTS:break
        if improvements(row):
            chosen.append(row)
            improvements(row,True)
    # Add grammar decks from the *full* attested concept inventory, not
    # just the general-corpus coverage sample.
    from grammar_decks import build_grammar_decks
    grammar=build_grammar_decks([r for _,_,r in rows],terms)
    # Automatically romanize the four previously supported Latin variants.
    # Preserve Arabic Latin only where a vocalized reading already exists.
    for row in [*chosen,*grammar]:add_roman(row)
    print('Lexical concepts:',len(rows),'selected:',len(chosen),flush=True)
    return chosen+grammar

def matrix(rows,codes):
    # For each source expression, a bitset represents target availability.
    # Counts are distinct source expressions, not inflated by sense variants.
    index={c:i for i,c in enumerate(codes)}
    totals={a:{b:{'word':0,'phrase':0} for b in codes if a!=b} for a in codes}
    for kind in ('word','phrase'):
        per_source={a:{} for a in codes}
        for row in rows:
            if row['kind']!=kind:continue
            t={c:norm(v) for c,v in row['translations'].items() if c in index and isinstance(v,str) and v.strip()}
            mask=sum(1<<index[c] for c in t)
            for a,text in t.items():
                d=per_source[a];d[text]=d.get(text,0)|mask
        for a,items in per_source.items():
            for mask in items.values():
                mask&=~(1<<index[a])
                while mask:
                    bit=mask&-mask;b=codes[bit.bit_length()-1]
                    totals[a][b][kind]+=1
                    mask^=bit
    return totals
def main():
    codes=supported();data=json.loads(ASSET.read_text(encoding='utf-8'))
    terms=data['terms'];errors={};before=matrix(terms,codes)
    with tempfile.TemporaryDirectory() as tmp:
        folder=pathlib.Path(tmp)
        loaded=extend_sentences(terms,folder,errors)
        try:
            terms.extend(load_concepts(folder,terms,errors))
        except Exception as e:
            errors['lexical-source']=str(e)
            print('Lexical source error:',repr(e),flush=True)
    from grammar_decks import report_grammar
    report_grammar(terms,codes,DIST)
    # General corpus coverage excludes grammar fallback pools, whose runtime
    # selection is capped separately. This avoids inflating global coverage.
    after=matrix([r for r in terms if not r['category'].startswith('Grammar | ')],codes)
    dirs=[(a,b,c) for a,targets in after.items() for b,c in targets.items()]
    complete=sum(all(c[k]>=v for k,v in GOAL.items()) for a,b,c in dirs)
    gaps=[{'source':a,'target':b,**c} for a,b,c in dirs if any(c[k]<v for k,v in GOAL.items())]
    report={'languages':len(codes),'directions':len(dirs),'target':GOAL,'fully_covered':complete,'gaps':gaps,
      'phrase_source_languages':sorted(loaded),'source_errors':errors,'before':before,'after':after,
      'phrase_pairs_at_target':sum(c['phrase']>=GOAL['phrase'] for a,b,c in dirs),
      'word_pairs_at_target':sum(c['word']>=GOAL['word'] for a,b,c in dirs),
      'rows':len(terms),'status':'complete' if not gaps and not errors else 'partial',
      'sources':{'FLORES-200':FLORES,'Wiktionary parallel translations':'https://doi.org/10.5281/zenodo.1286991'}}
    DIST.mkdir(exist_ok=True)
    (DIST/'global-corpus-coverage.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
    data.update(terms=terms,version=5,source='Priority corpus + global aligned sentences and concepts')
    ASSET.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    notice='Tiago Tresoldi (2018), Parallel Translations from the English Wiktionary, DOI 10.5281/zenodo.1286991, CC BY-SA 4.0; Wiktionary contributors; adapted by selection, sense alignment and romanization. FLORES-200: NLLB Team et al., CC BY-SA 4.0. https://creativecommons.org/licenses/by-sa/4.0/'
    (ASSET.parent/'global_corpus_attribution.txt').write_text(notice,encoding='utf-8')
    print(json.dumps({k:v for k,v in report.items() if k not in ('before','after','gaps')},ensure_ascii=False),flush=True)
    print('Examples of missing coverage:',gaps[:20],flush=True)
if __name__=='__main__':main()
