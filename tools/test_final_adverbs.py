import tempfile,pathlib,unittest
from final_adverbs import parse,romanize_vocalized,options,bare
class FinalTests(unittest.TestCase):
    def test_roman(self):
        self.assertEqual(romanize_vocalized('سَرِيعًا'),'sarīʿan')
        self.assertEqual(romanize_vocalized('فَقَط'),'faqaṭ')
        self.assertIsNone(romanize_vocalized('فقط'))
    def test_nikl_sense(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d)/'data.xml'
            p.write_text('<LexicalResource><Lexicon><LexicalEntry val="12"><feat att="partOfSpeech" val="부사"/><Lemma><feat att="writtenForm" val="빨리"/></Lemma><Sense><Equivalent><feat att="language" val="영어"/><feat att="lemma" val="quickly, fast"/></Equivalent><Equivalent><feat att="language" val="아랍어"/><feat att="lemma" val="سريعا"/></Equivalent></Sense></LexicalEntry></Lexicon></LexicalResource>',encoding='utf-8')
            rs=list(parse(p));self.assertEqual(len(rs),1);self.assertEqual(rs[0][1]['en'],{'quickly':'','fast':''})

    def test_bad_entry_does_not_abort_file(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d)/'data.xml'
            good='<LexicalEntry val="12"><feat att="partOfSpeech" val="부사"/><Lemma><feat att="writtenForm" val="빨리"/></Lemma><Sense><Equivalent><feat att="language" val="영어"/><feat att="lemma" val="quickly"/></Equivalent></Sense></LexicalEntry>'
            p.write_bytes(b'<LexicalResource><LexicalEntry val="11"><bad>\x01</bad></LexicalEntry>'+good.encode()+b'</LexicalResource>')
            self.assertEqual(len(list(parse(p))),1)
