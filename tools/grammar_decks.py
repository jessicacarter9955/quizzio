"""Grammar decks based on English sense anchors, not fabricated pairwise translations.
Frequency ranks are independent wordfreq ranks, not a copy of TalkEnglish.
Only use attested dictionary senses; ambiguous POS is excluded unless gloss matches.
"""
import collections, hashlib, json, re
from wordfreq import zipf_frequency
from nltk.corpus import wordnet as wn

TOPS={'v':('Grammar | Verbs - Top 1000',1000),'a':('Grammar | Adjectives - Top 500',500),
      'r':('Grammar | Adverbs - Top 500',500),'n':('Grammar | Nouns - Top 1000',1000)}
def normal(s):return re.sub(r'\s+',' ',s.strip().casefold())
def words(s):return set(re.findall(r"[a-z]+",s.lower()))-{'a','an','the','of','to','in','on','or','and','is','be','as','for','with','that'}
def pos(s):return 'a' if s=='s' else s
def classify(en,sense):
    syn=wn.synsets(en.replace(' ','_'))
    if not syn:return None
    d=words(sense)
    if not d:return None
    ranked=[]
    for synset in syn:
        g=words(synset.definition())
        score=len(d&g)/max(1,len(d|g))
        ranked.append((score,pos(synset.pos()),synset))
    ranked.sort(key=lambda t:t[0],reverse=True)
    best=ranked[0]
    # Require explicit gloss overlap even for a single POS; polysemy is common.
    if best[0]<.16:return None
    if any(p!=best[1] and score>=best[0]-.05 for score,p,_ in ranked):return None
    return best[1],best[2]
# Closed-class decks use explicit English sense words. These are learning
# categories, not an assertion that every language has English grammatical classes.
CLOSED={
 'Pronouns - Personal subject':('i you he she it we they','pronoun|first.person|second.person|third.person|speaker|addressee'),
 'Pronouns - Personal object':('me you him her it us them','object|accusative|dative|pronoun'),
 'Pronouns - Possessive':('mine yours his hers ours theirs','possessive|belong'),
 'Pronouns - Reflexive':('myself yourself himself herself itself ourselves yourselves themselves','reflexive|oneself|self|pronoun'),
 'Pronouns - Demonstrative':('this that these those','demonstrative|pronoun|pointing'),
 'Pronouns - Relative':('who whom whose which that','relative|clause'),
 'Pronouns - Interrogative':('who whom whose what which','interrogative|question|asks'),
 'Pronouns - Indefinite':('someone somebody anyone anybody everyone everybody nobody nothing something anything everything one none','indefinite|pronoun|person|thing'),
 'Pronouns - Reciprocal':('each other|one another','reciprocal|mutual|pronoun'),
 'Determiners - Possessive':('my your his her its our their','possessive|belong'),
 'Determiners - Demonstrative':('this that these those','demonstrative|determiner|adjective'),
 'Determiners - Quantifiers':('some any all each every many much few several both either neither no enough','determiner|quantity|quantifier|number|amount'),
 'Articles - Definite and indefinite':('the a an','article|definite|indefinite'),
 'Prepositions - Place and direction':('in on at under above over below beside between among behind before near into onto from toward through across around beyond opposite','preposition|location|position|direction|spatial'),
 'Prepositions - Time':('during since until before after by at on in within throughout','time|period|duration|temporal'),
 'Prepositions - Relation and means':('with without of by for about against like as despite except via','preposition|means|relation|manner|purpose'),
 'Conjunctions - Coordinating':('and or but nor yet so for','conjunction|coordinate|connect'),
 'Conjunctions - Subordinating':('because although if unless while when whether since until before after though whereas','conjunction|subordinat|clause|condition'),
 'Interjections':('oh ah wow ouch hey hello goodbye alas bravo hooray','interjection|exclamation|greeting'),
 'Verbs - Auxiliaries and modals':('be have do can could may might must shall should will would','auxiliary|modal|ability|obligation|permission|possibility'),
}
def closed_categories(en,sense):
    out=[]
    for label,(items,pattern) in CLOSED.items():
        terms=items.split('|') if '|' in items else items.split()
        if en not in terms or not re.search(pattern,sense,re.I):continue
        # Avoid "noun denoting pronoun" false matches where possible.
        out.append(label)
    return out
# Explicitly authored, context-labeled seed translations for common closed
# classes. Missing languages are left absent, never filled with English.
# Gender and formality are kept distinct where necessary.
SEEDS=[
 ('Pronouns - Personal subject','I','io','yo','je','ich','я','eu'),
 ('Pronouns - Personal subject','you (singular informal)','tu','tú','tu','du','ты','tu'),
 ('Pronouns - Demonstrative','this one','questo','este','celui-ci','dieser','этот','este'),
 ('Pronouns - Demonstrative','that one','quello','ese','celui-là','jener','тот','esse'),
 ('Determiners - Demonstrative','this book','questo libro','este libro','ce livre','dieses Buch','эта книга','este livro'),
 ('Pronouns - Possessive','mine (masculine singular)','il mio','el mío','le mien','meiner','мой','o meu'),
 ('Pronouns - Relative','who (relative subject)','che','que','qui','der','который','que'),
 ('Pronouns - Reciprocal','each other','l’un l’altro','el uno al otro','l’un l’autre','einander','друг друга','um ao outro'),
 ('Articles - Definite and indefinite','the book','il libro','el libro','le livre','das Buch','','o livro'),
 ('Articles - Definite and indefinite','a book','un libro','un libro','un livre','ein Buch','','um livro'),
 ('Verbs - Auxiliaries and modals','can (ability)','potere','poder','pouvoir','können','мочь','poder'),
 ('Verbs - Auxiliaries and modals','must (obligation)','dovere','deber','devoir','müssen','должен','dever'),
 ('Pronouns - Personal subject','we','noi','nosotros','nous','wir','мы','nós'),
 ('Pronouns - Personal subject','he','lui','él','il','er','он','ele'),
 ('Pronouns - Personal subject','she','lei','ella','elle','sie','она','ela'),
 ('Pronouns - Personal subject','they','loro','ellos','ils','sie','они','eles'),
 ('Pronouns - Personal object','me','me','me','moi','mich','меня','mim'),
 ('Pronouns - Personal object','us','noi','nos','nous','uns','нас','nós'),
 ('Pronouns - Reflexive','myself','me stesso','yo mismo','moi-même','ich selbst','сам','eu mesmo'),
 ('Pronouns - Reflexive','ourselves','noi stessi','nosotros mismos','nous-mêmes','wir selbst','мы сами','nós mesmos'),
 ('Pronouns - Interrogative','who?','chi?','¿quién?','qui ?','wer?','кто?','quem?'),
 ('Pronouns - Interrogative','what?','che cosa?','¿qué?','quoi ?','was?','что?','o quê?'),
 ('Pronouns - Indefinite','someone','qualcuno','alguien',"quelqu’un",'jemand','кто-то','alguém'),
 ('Pronouns - Indefinite','nothing','niente','nada','rien','nichts','ничего','nada'),
 ('Pronouns - Indefinite','everyone','tutti','todos','tout le monde','alle','все','todos'),
 ('Determiners - Quantifiers','every','ogni','cada','chaque','jeder','каждый','cada'),
 ('Prepositions - Place and direction','under','sotto','debajo de','sous','unter','под','sob'),
 ('Prepositions - Place and direction','between','tra','entre','entre','zwischen','между','entre'),
 ('Prepositions - Place and direction','behind','dietro','detrás de','derrière','hinter','за','atrás de'),
 ('Prepositions - Time','during','durante','durante','pendant','während','во время','durante'),
 ('Prepositions - Relation and means','without','senza','sin','sans','ohne','без','sem'),
 ('Conjunctions - Coordinating','and','e','y','et','und','и','e'),
 ('Conjunctions - Coordinating','or','o','o','ou','oder','или','ou'),
 ('Conjunctions - Coordinating','but','ma','pero','mais','aber','но','mas'),
 ('Conjunctions - Subordinating','because','perché','porque','parce que','weil','потому что','porque'),
 ('Conjunctions - Subordinating','although','sebbene','aunque','bien que','obwohl','хотя','embora'),
 ('Adverbs - Time','yesterday','ieri','ayer','hier','gestern','вчера','ontem'),
 ('Adverbs - Frequency','always','sempre','siempre','toujours','immer','всегда','sempre'),
 ('Adverbs - Frequency','never','mai','nunca','jamais','nie','никогда','nunca'),
 ('Adverbs - Place','here','qui','aquí','ici','hier','здесь','aqui'),
 ('Adverbs - Manner','slowly','lentamente','lentamente','lentement','langsam','медленно','lentamente'),
 ('Adverbs - Degree','very','molto','muy','très','sehr','очень','muito'),
 ('Interjections','wow!','wow!','¡guau!','waouh !','wow!','ух ты!','uau!'),
]
ADVERB_TYPES={'Frequency':'always usually often sometimes rarely seldom never frequently occasionally regularly daily weekly monthly yearly repeatedly',
 'Time':'today tomorrow yesterday now then soon already recently later early immediately eventually finally yet still',
 'Place':'here there everywhere nowhere somewhere away nearby inside outside upstairs downstairs abroad',
 'Degree':'very too quite rather extremely almost enough completely partly entirely really slightly highly deeply',
 'Manner':'quickly slowly carefully quietly loudly easily badly well clearly happily sadly politely gently directly',
 'Interrogative':'how when where why'}
def subcategory(p,en,syn):
    if p=='v':return syn.lexname().replace('verb.','').replace('_',' ').title()
    if p=='n':return syn.lexname().replace('noun.','').replace('_',' ').title()
    if p=='a':return 'Relational / classifying' if syn.lexname()=='adj.pert' else 'Descriptive / qualitative'
    if p=='r':
        return next((k for k,v in ADVERB_TYPES.items() if en in v.split()),'Other adverbs')
    return 'Other'
def build_grammar_decks(rows,existing):
    groups=collections.defaultdict(lambda:collections.defaultdict(list));extra=[]
    def clone(row,label,sub,rank=None):
        value=dict(row)
        value.update(id='grammar:'+hashlib.sha256((label+'|'+row['id']).encode()).hexdigest()[:22],
            category=label,subtopic=sub,grammar_anchor='en',grammar_rank=rank)
        return value
    for row in rows:
        t=row['translations'];en=normal(t.get('en',''));sense=row.get('sense','')
        if not en or not sense:continue
        for label in closed_categories(en,sense):
            extra.append(clone(row,'Grammar | '+label,label.split(' - ')[-1]))
        match=classify(en,sense)
        if match:
            p,syn=match
            if p in TOPS:
                groups[p][en].append((row,syn))
    for p,(label,limit) in TOPS.items():
        ordered=sorted(groups[p].items(),key=lambda x:(-zipf_frequency(x[0],'en'),x[0]))
        # Keep the canonical top list first, then include additional attested
        # senses/lemmas only if they improve an underfilled directed deck.
        # Native hydration enforces the goal and distinct source expressions.
        seen=collections.defaultdict(set)
        core=0;fallback=0
        for rank,(en,senses) in enumerate(ordered,1):
            senses.sort(key=lambda t:(-len(t[0]['translations']),t[0]['id']))
            for n,(row,syn) in enumerate(senses):
                t={k:normal(v) for k,v in row['translations'].items() if isinstance(v,str) and v.strip()}
                core_item=rank<=limit and n==0
                changes=[]
                for a,value in t.items():
                    for b in t:
                        if a==b:continue
                        values=seen[a,b]
                        if len(values)<limit and value not in values:changes.append((a,b,value))
                if not core_item and not changes:continue
                for a,b,value in changes:seen[a,b].add(value)
                sub=subcategory(p,en,syn)
                result=clone(row,label,sub,rank)
                result['grammar_limit']=limit
                result['grammar_core']=core_item
                extra.append(result)
                if core_item:core+=1
                else:fallback+=1
                if p=='r' and sub!='Other adverbs' and core_item:
                    extra.append(clone(row,'Grammar | Adverbs - '+sub,sub,rank))
        print('Ranked grammar pool',label,'core',core,'fallback',fallback,flush=True)
    for i,(label,*texts) in enumerate(SEEDS):
        t={k:v for k,v in zip(('en','it','es','fr','de','ru','pt'),texts) if v}
        extra.append({'id':'grammar-seed:'+str(i),'kind':'word','category':'Grammar | '+label,
            'subtopic':label.split(' - ')[-1],'translations':t,'source':'WordWeaver authored context examples',
            'grammar_anchor':'en'})
    print('Grammar decks:',dict(collections.Counter(r['category'] for r in extra)),flush=True)
    return extra
def report_grammar(rows,codes,dist):
    dist.mkdir(exist_ok=True)
    groups=collections.defaultdict(list)
    for r in rows:
        if r['category'].startswith('Grammar | '):groups[r['category']].append(r)
    result={};indices={c:i for i,c in enumerate(codes)}
    for cat,items in sorted(groups.items()):
        per_source={a:{} for a in codes}
        for r in items:
            t={a:normal(v) for a,v in r['translations'].items() if a in indices and v}
            mask=sum(1<<indices[a] for a in t)
            for a,value in t.items():
                m=per_source[a];m[value]=m.get(value,0)|mask
        counts=collections.Counter()
        for a,items_by_source in per_source.items():
            for mask in items_by_source.values():
                mask&=~(1<<indices[a])
                while mask:
                    bit=mask&-mask;b=codes[bit.bit_length()-1]
                    counts[a+'>'+b]+=1;mask^=bit
        goal=next((v for label,v in TOPS.values() if label==cat),None)
        counts={k:min(v,goal) if goal else v for k,v in counts.items()}
        result[cat]={'rows':len(items),'core_rows':sum(r.get('grammar_core',False) for r in items),
          'covered_pairings':len(counts),'goal_per_pair':goal,
          'pairings_at_goal':sum(n>=goal for n in counts.values()) if goal else None,'counts':counts}
    (dist/'grammar-coverage.json').write_text(json.dumps({'anchor':'en','frequency':'wordfreq; English lemma rank with availability fallback; not source-language rank','total_pairings':len(codes)*(len(codes)-1),'topics':result},ensure_ascii=False))
    print('GRAMMAR COVERAGE',json.dumps({k:{a:b for a,b in v.items() if a!='counts'} for k,v in result.items()}),flush=True)
