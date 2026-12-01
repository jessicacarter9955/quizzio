"""Merge measured recovery artifacts, preserve original topics, and audit priority scope.
Cross-source additions are candidates, not independently human-certified translations.
"""
import collections,copy,hashlib,json,pathlib,re,unicodedata
from expand_priority_corpus import ASSET,DIST,add_roman
from expand_global_corpus import matrix
from grammar_decks import report_grammar
from wordfreq import zipf_frequency

CODES='en it es fr de pt ru ru-latn zh zh-latn ja ja-latn ko ko-latn ar ar-latn'.split()
NATIVE=[c for c in CODES if not c.endswith('-latn')]
TOPS={'Grammar | Verbs - Top 1000':1000,'Grammar | Adjectives - Top 500':500,
      'Grammar | Adverbs - Top 500':500,'Grammar | Nouns - Top 1000':1000}
def norm(s):return ' '.join(unicodedata.normalize('NFC',s).casefold().split())
def original_signature(row):
    return json.dumps(row,ensure_ascii=False,sort_keys=True,separators=(',',':'))
def digest(rows):
    return hashlib.sha256('\n'.join(original_signature(r) for r in rows).encode()).hexdigest()
def load(path):return json.loads(path.read_text(encoding='utf-8'))['terms']
def isolate(original, imported):
    ids={r['id'] for r in original}
    result=copy.deepcopy(original)
    seen=set(ids)
    for old in imported:
        if old['id'] in ids or not old.get('source'):continue
        if old['id'] in seen:continue
        row=copy.deepcopy(old)
        row['translations']={k:v for k,v in row['translations'].items() if k in CODES}
        if len(row['translations'])<2:continue
        if not row['category'].startswith('Grammar | '):
            row['imported_category']=row['category']
            row['imported_subtopic']=row.get('subtopic','')
            row['category']='Extended Sentences' if row['kind']=='phrase' else 'Extended Vocabulary'
            row['subtopic']='Parallel sentences' if row['kind']=='phrase' else 'Dictionary vocabulary'
        row['corpus_group']='grammar' if row['category'].startswith('Grammar | ') else 'extended'
        seen.add(row['id'])
        result.append(row)
    if [original_signature(r) for r in result[:len(original)]] != [original_signature(r) for r in original]:
        raise AssertionError('Original rows changed')
    if any(not (r['category'].startswith('Grammar | ') or r['category'] in ('Extended Vocabulary','Extended Sentences')) for r in result[len(original):]):
        raise AssertionError('Imported row contaminates original taxonomy')
    return result

def enrich(rows,panlex):
    meanings=[r for r in panlex if r.get('source')=='PanLex 2024-03-01' and r['translations'].get('en')]
    index=collections.defaultdict(list)
    for i,r in enumerate(meanings):
        t=r['translations'];en=norm(t['en'])
        for lang in NATIVE:
            if lang!='en' and t.get(lang):index[en,lang,norm(t[lang])].append(i)
    additions=collections.Counter()
    for r in rows:
        if r['category'] not in TOPS:continue
        t=r['translations'];en=norm(t.get('en',''));matches=collections.Counter()
        for lang in NATIVE:
            if lang!='en' and t.get(lang):
                for i in index.get((en,lang,norm(t[lang])),[]):matches[i]+=1
        best=matches.most_common(2)
        if not best or best[0][1]<2 or (len(best)>1 and best[0][1]==best[1][1]):continue
        other=meanings[best[0][0]]
        p=other['translations']
        agree=sum(norm(t[l])==norm(p[l]) for l in NATIVE if l in t and l in p)
        disagree=sum(norm(t[l])!=norm(p[l]) for l in NATIVE if l in t and l in p)
        if disagree>agree:continue
        extra={l:p[l] for l in CODES if p.get(l) and not t.get(l)}
        if not extra:continue
        t.update(extra)
        r['candidate_alignment']={'source':'PanLex CC0 meaning + dictionary POS sense','meaning_id':other['meaning_id'],
                                  'matching_native_languages':agree,'added_languages':sorted(extra),
                                  'status':'automatic candidate; needs review'}
        additions[r['category']]+=1
    print('CROSS-SOURCE GRAMMAR CANDIDATES',dict(additions),flush=True)

# Context examples, not claims that all languages have the English category.
# Arabic romanization is written explicitly. Other Latin variants derived from
# the corresponding native script. Phrases preserve functional meaning.
SEEDS=[
 ('Pronouns - Demonstrative','This is mine.','Questo è mio.','Esto es mío.','Ceci est à moi.','Das ist meins.','Isto é meu.','Это моё.','这是我的。','これは私のものです。','이것은 내 것이에요.','هٰذَا لِي.','hādhā lī.'),
 ('Pronouns - Demonstrative','That is yours.','Quello è tuo.','Eso es tuyo.','Cela est à toi.','Das ist deins.','Isso é teu.','То — твоё.','那是你的。','それはあなたのものです。','그것은 네 것이야.','ذٰلِكَ لَكَ.','dhālika laka.'),
 ('Determiners - Demonstrative','This book is new.','Questo libro è nuovo.','Este libro es nuevo.','Ce livre est neuf.','Dieses Buch ist neu.','Este livro é novo.','Эта книга новая.','这本书是新的。','この本は新しいです。','이 책은 새 책이에요.','هٰذَا الْكِتَابُ جَدِيدٌ.','hādhā al-kitābu jadīdun.'),
 ('Determiners - Demonstrative','Those books are old.','Quei libri sono vecchi.','Aquellos libros son viejos.','Ces livres-là sont vieux.','Jene Bücher sind alt.','Aqueles livros são velhos.','Те книги старые.','那些书很旧。','あの本は古いです。','저 책들은 오래됐어요.','تِلْكَ الْكُتُبُ قَدِيمَةٌ.','tilka al-kutubu qadīmatun.'),
 ('Pronouns - Reciprocal','We help each other.','Ci aiutiamo a vicenda.','Nos ayudamos mutuamente.','Nous nous aidons mutuellement.','Wir helfen einander.','Ajudamo-nos mutuamente.','Мы помогаем друг другу.','我们互相帮助。','私たちは助け合います。','우리는 서로 도와요.','نُسَاعِدُ بَعْضَنَا الْبَعْضَ.','nusāʿidu baʿḍanā al-baʿḍa.'),
 ('Pronouns - Reciprocal','They know each other.','Si conoscono.','Se conocen.','Ils se connaissent.','Sie kennen einander.','Eles conhecem-se.','Они знают друг друга.','他们彼此认识。','彼らはお互いを知っています。','그들은 서로 알아요.','يَعْرِفُونَ بَعْضَهُمُ الْبَعْضَ.','yaʿrifūna baʿḍahumu al-baʿḍa.'),
 ('Pronouns - Relative','The person who called is here.','La persona che ha chiamato è qui.','La persona que llamó está aquí.','La personne qui a appelé est ici.','Die Person, die angerufen hat, ist hier.','A pessoa que telefonou está aqui.','Человек, который звонил, здесь.','打电话的人在这里。','電話した人はここにいます。','전화한 사람이 여기 있어요.','الشَّخْصُ الَّذِي اتَّصَلَ هُنَا.','al-shakhṣu alladhī ittaṣala hunā.'),
 ('Pronouns - Relative','I read the book that you bought.','Leggo il libro che hai comprato.','Leo el libro que compraste.','Je lis le livre que tu as acheté.','Ich lese das Buch, das du gekauft hast.','Leio o livro que compraste.','Я читаю книгу, которую ты купил.','我在读你买的书。','あなたが買った本を読んでいます。','네가 산 책을 읽고 있어요.','أَقْرَأُ الْكِتَابَ الَّذِي اشْتَرَيْتَهُ.','aqraʾu al-kitāba alladhī ishtaraytahu.'),
 ('Articles - Definite and indefinite','I see a book.','Vedo un libro.','Veo un libro.','Je vois un livre.','Ich sehe ein Buch.','Vejo um livro.','Я вижу книгу.','我看到一本书。','本が見えます。','책 한 권이 보여요.','أَرَى كِتَابًا.','arā kitāban.'),
 ('Articles - Definite and indefinite','The book is on the table.','Il libro è sul tavolo.','El libro está sobre la mesa.','Le livre est sur la table.','Das Buch liegt auf dem Tisch.','O livro está sobre a mesa.','Книга на столе.','书在桌子上。','本は机の上にあります。','책은 탁자 위에 있어요.','الْكِتَابُ عَلَى الطَّاوِلَةِ.','al-kitābu ʿalā al-ṭāwilati.'),
]
def context_examples():
    for i,(category,*values) in enumerate(SEEDS):
        t=dict(zip([*NATIVE,'ar-latn'],values))
        r={'id':'grammar-context-v1:'+str(i),'kind':'phrase','category':'Grammar | '+category,
           'subtopic':'Functional equivalents in context','translations':t,'source':'WordWeaver authored contextual examples',
           'corpus_group':'grammar','review_status':'editorial draft; native review pending',
           'grammar_note':'Equivalent sentence function; not a claim that the target has the same grammatical class.'}
        add_roman(r)
        yield r

def restore_japanese(rows,original_ids):
    from fugashi import Tagger
    from pykakasi import kakasi
    tagger=Tagger();kk=kakasi();n=0
    for r in rows:
        if r['id'] in original_ids or r['kind']!='phrase':continue
        t=r['translations']
        if not t.get('ja') or t.get('ja-latn'):continue
        # Dictionary compound 日本語 has conventional reading nihongo;
        # morphological segmentation can otherwise misread it as nippon go.
        text=t['ja'].replace('日本語','にほんご').replace('・',' ').replace('･',' ');parts=[]
        for token in tagger(text):
            v=token.surface
            if re.search(r'[\u3040-\u30ff\u3400-\u9fff]',v):
                kana=getattr(token.feature,'kana',None)
                if v=='は' and getattr(token.feature,'pos1','')=='助詞':v='wa'
                elif v=='へ' and getattr(token.feature,'pos1','')=='助詞':v='e'
                elif v=='を' and getattr(token.feature,'pos1','')=='助詞':v='o'
                else:v=' '.join(x['hepburn'] for x in kk.convert(kana if kana and kana!='*' else v))
            parts.append(v)
        v=' '.join(parts).replace('・',' ').replace('･',' ').strip()
        if v and not re.search(r'[\u3040-\u30ff\u3400-\u9fff]',v):
            t['ja-latn']=v;r['ja_latin_reading_source']='UniDic-lite + pykakasi; automatic, not native-reviewed';n+=1
    print('JAPANESE RECOVERY',n,flush=True)

def audit(rows,original):
    ids={r['id'] for r in original}
    general=[r for r in rows if not r['category'].startswith('Grammar | ')]
    after=matrix(general,CODES)
    pairs=[(a,b) for a in CODES for b in CODES if a!=b]
    # Compare both uncapped counts and actual ranked deck selection.
    report_grammar(rows,CODES,DIST)
    g=json.loads((DIST/'grammar-coverage.json').read_text())['topics']
    metrics={k:sum(after[a][b][k]>=v for a,b in pairs) for k,v in {'word':3000,'phrase':2000}.items()}
    gaps={}
    for cat,v in g.items():
        goal=v['goal_per_pair'] or 1
        missing=[{'source':a,'target':b,'count':v['counts'].get(a+'>'+b,0)} for a,b in pairs if v['counts'].get(a+'>'+b,0)<goal]
        gaps[cat]=missing
        metrics[cat]=len(pairs)-len(missing)
    general_gaps=[{'source':a,'target':b,**after[a][b]} for a,b in pairs if after[a][b]['word']<3000 or after[a][b]['phrase']<2000]
    complete=sum(after[a][b]['word']>=3000 and after[a][b]['phrase']>=2000 and all(g.get(k,{}).get('counts',{}).get(a+'>'+b,0)>=v for k,v in TOPS.items()) for a,b in pairs)
    original_ok=digest([r for r in rows if r['id'] in ids])==digest(original)
    # Quantitative coverage never equals qualitative certification.
    report={'scope':CODES,'pairs':len(pairs),'original_rows':len(original),'original_sha256':digest(original),
        'original_integrity':original_ok,'rows':len(rows),'metrics':metrics,'six_targets_complete':complete,
        'general_gaps':general_gaps,'grammar_gaps':gaps,'general_counts':after,
        'quantitative_gate':original_ok and not general_gaps and all(not x for x in gaps.values()) and all(k in g for k in TOPS),
        'native_review':'pending','candidate_alignment_rows':sum('candidate_alignment' in r for r in rows)}
    (DIST/'priority-final-coverage.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
    print('PRIORITY FINAL',json.dumps({k:v for k,v in report.items() if k not in ('general_gaps','grammar_gaps','general_counts')},ensure_ascii=False),flush=True)
    if not original_ok:raise AssertionError('Original topic integrity failure')
    return report

def main():
    original=load(ASSET)
    modern=load(pathlib.Path('recovery/modern/assets/data/quizlab_terms.json'))
    panlex=load(pathlib.Path('recovery/panlex/assets/data/quizlab_terms.json'))
    rows=isolate(original,[*modern,*panlex])
    enrich(rows,panlex)
    rows.extend(context_examples())
    restore_japanese(rows,{r['id'] for r in original})
    # Retain exact original order and all existing IDs. Rank only grammar rows.
    tail=rows[len(original):]
    grammar=[r for r in tail if r['category'].startswith('Grammar | ')]
    grammar.sort(key=lambda r:(r['category'],-zipf_frequency(r['translations'].get('en',''),'en'),-len(r['translations']),r['id']))
    rows=rows[:len(original)]+[r for r in tail if not r['category'].startswith('Grammar | ')]+grammar
    DIST.mkdir(exist_ok=True)
    audit(rows,original)
    ASSET.write_text(json.dumps({'version':7,'source':'Original locked + separate extended and grammar corpora','terms':rows},ensure_ascii=False,separators=(',',':')),encoding='utf-8')
    (ASSET.parent/'priority_final_attribution.txt').write_text('Original corpus retained verbatim. Extended dictionary sources: PanLex CC0; English Wiktionary/Wiktextract and Tresoldi CC BY-SA 4.0; WikDict CC BY-SA; FLORES-200 CC BY-SA 4.0. Automatically aligned grammar candidates and Japanese readings require review. See individual record provenance.',encoding='utf-8')
if __name__=='__main__':main()
