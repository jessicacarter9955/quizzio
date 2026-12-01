"""Supplement lexical/grammar gaps from current Wiktextract English entries.
Each translation is tied to one published translation sense in one POS entry.
No cross-homograph pivot or machine-generated bilingual translations.
"""
import collections, hashlib, json, re
from wordfreq import zipf_frequency
from expand_priority_corpus import add_roman,download,valid_word,norm
from expand_global_corpus import ISO
from grammar_decks import TOPS, CLOSED, ADVERB_TYPES

URL='https://kaikki.org/dictionary/English/kaikki.org-dictionary-English.jsonl'
POS={'verb':'v','adj':'a','adv':'r','noun':'n'}
EXACT={**{k:k for k in ISO},**{v:k for k,v in ISO.items()},'cnr':'me','cmn':'zh'}
VARIETIES={'montenegrin':'me','bosnian':'bs','croatian':'hr','serbian':'sr','mandarin':'zh',
           'mandarin chinese':'zh','modern standard arabic':'ar','norwegian bokmål':'no',
           'eastern punjabi':'pa','iranian persian':'fa','standard malay':'ms'}
REJECT={'archaic','obsolete','dated','rare','nonstandard','dialectal','misspelling','historical','offensive','vulgar'}
def lang_of(t):
    lang=str(t.get('lang') or '').strip().casefold()
    code=str(t.get('lang_code') or t.get('code') or '').strip()
    tags={str(x).casefold() for x in t.get('tags',[])}
    if tags&REJECT:return None
    if code in ('sh','zh','no','hbs'):
        matches={VARIETIES[x] for x in tags|{lang} if x in VARIETIES}
        return next(iter(matches)) if len(matches)==1 else None
    return EXACT.get(code) or VARIETIES.get(lang)

def read_groups(entry):
    if entry.get('lang_code')!='en' and entry.get('lang')!='English':return
    en=str(entry.get('word') or '').strip()
    p=entry.get('pos','')
    if not valid_word(en) or p not in {*POS,'pron','prep','conj','det','article','intj','num','particle'}:return
    senses=entry.get('senses') or []
    # Exclude inflection-only and disallowed senses rather than teach them as lemmas.
    if senses and all(s.get('form_of') or s.get('alt_of') or set(s.get('tags',[]))&REJECT for s in senses):return
    groups=collections.defaultdict(list)
    for t in entry.get('translations') or []:
        sense=str(t.get('sense') or '').strip()
        if sense:groups['top:'+sense].append(t)
        elif len(senses)==1 and senses[0].get('glosses'):
            groups['top:'+senses[0]['glosses'][-1]].append(t)
    for i,sense in enumerate(senses):
        if sense.get('form_of') or sense.get('alt_of') or set(sense.get('tags',[]))&REJECT:continue
        gloss='; '.join(sense.get('glosses') or [])
        if not gloss:continue
        for t in sense.get('translations') or []:
            groups['sense:'+str(i)+':'+str(t.get('sense') or gloss)].append(t)
    for gloss,translations in groups.items():
        t={'en':en};roman={}
        for item in translations:
            lang=lang_of(item);value=str(item.get('word') or item.get('translation') or '').strip()
            if lang is None or lang=='en' or not valid_word(value) or lang in t:continue
            t[lang]=value
            r=str(item.get('roman') or '').strip()
            if lang in ('ar','ru','zh','ja','ko') and valid_word(r) and re.search(r'[A-Za-z]',r) and not re.search(r'[\u0600-\u06ff\u0400-\u052f\u3040-\u30ff\u3400-\u9fff\uac00-\ud7af]',r):
                roman[lang+'-latn']=r
        if len(t)<2:continue
        t.update(roman)
        digest=hashlib.sha256(json.dumps([en,p,gloss,sorted(t.items())],ensure_ascii=False).encode()).hexdigest()[:24]
        yield {'id':'wiktextract:'+digest,'kind':'word','category':'Core Vocabulary','subtopic':'Modern Wiktionary',
               'translations':t,'source':'English Wiktionary / Wiktextract','source_entry':en,
               'sense':gloss.split(':',1)[-1],'pos':p,'license':'CC BY-SA 4.0','roman_attested':sorted(roman)}

def grammar_labels(row):
    p=row['pos'];en=norm(row['translations']['en']);sense=row['sense']
    if p in POS:
        label,limit=TOPS[POS[p]]
        sub='Other'
        if p=='adv':
            sub=next((k for k,v in ADVERB_TYPES.items() if en in v.split()),'Other adverbs')
        elif p=='adj':sub='Descriptive / qualitative'
        elif p=='verb':sub='Frequent verbs'
        elif p=='noun':sub='Common nouns'
        yield label,sub,limit
        if p=='adv' and sub!='Other adverbs':yield 'Grammar | Adverbs - '+sub,sub,None
    for label,(items,pattern) in CLOSED.items():
        expected=('pron' if label.startswith('Pronouns') else 'prep' if label.startswith('Prepositions')
                  else 'conj' if label.startswith('Conjunctions') else 'det' if label.startswith('Determiners')
                  else 'article' if label.startswith('Articles') else 'intj' if label=='Interjections'
                  else 'verb' if label.startswith('Verbs') else '')
        if p!=expected:continue
        if en not in (items.split('|') if '|' in items else items.split()):continue
        # The POS alone disambiguates interjections and articles; other
        # multifunctional classes still require a matching gloss.
        if p not in ('article','intj') and not re.search(pattern,sense,re.I):continue
        yield 'Grammar | '+label,label.split(' - ')[-1],None

def recover(terms,codes,folder,errors,Deficits):
    source=download(URL,folder/'english.jsonl')
    sha=hashlib.sha256();candidates=[];seen=set();count=0
    with source.open('rb') as f:
        for line in f:
            sha.update(line);count+=1
            if b'"translations"' not in line:continue
            try:e=json.loads(line)
            except ValueError:continue
            for row in read_groups(e):
                if row['id'] not in seen:
                    seen.add(row['id'])
                    candidates.append(row)
    if not candidates:raise ValueError('No sense-linked translations parsed')
    print('WIKTEXTRACT',count,'entries',len(candidates),'groups','sha256',sha.hexdigest(),flush=True)
    source.unlink(missing_ok=True)
    candidates.sort(key=lambda r:(-zipf_frequency(r['translations']['en'],'en'),-len(r['translations']),r['id']))
    general=Deficits(terms,codes,'word',3000)
    decks={label:Deficits(terms,codes,'word',limit,category=label) for label,limit in TOPS.values()}
    # Closed classes are finite, so collect every distinct attested example
    # that adds coverage; no fake target of 500 for e.g. articles.
    out=[];rank=collections.Counter();closed_seen=set();base_count=0;deck_count=0
    for row in candidates:
        labels=list(grammar_labels(row))
        # Skip expensive romanization unless a native or Latin pairing is missing.
        # add_roman preserves explicitly published readings above.
        if not any(general.improvements(row)) and not any(
            limit and any(decks[label].improvements(row)) for label,_,limit in labels
        ) and not any(not limit for _,_,limit in labels) and not any(
            lang in row['translations'] for lang in ('ru','zh','ja','ko')
        ):continue
        add_roman(row)
        if base_count<35000 and general.add(row):
            out.append(row);base_count+=1
        for label,sub,limit in labels:
            if limit:
                if not decks[label].add(row):continue
            else:
                key=(label,tuple(sorted(row['translations'].items())))
                if key in closed_seen:continue
                closed_seen.add(key)
            rank[label]+=1
            clone={**row,'id':'grammar-modern:'+hashlib.sha256((label+'|'+row['id']).encode()).hexdigest()[:22],
                   'category':label,'subtopic':sub,'grammar_anchor':'en','grammar_rank':rank[label],
                   'grammar_core':False}
            if limit:clone['grammar_limit']=limit
            out.append(clone);deck_count+=1
    print('MODERN WIKTIONARY RECOVERY',base_count,'general',deck_count,'grammar',dict(rank),flush=True)
    return out
