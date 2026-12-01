import unittest
from modern_wiktionary import read_groups,grammar_labels,lang_of
from coverage_recovery import Deficits

class TestRecovery(unittest.TestCase):
    def test_sense_isolation_and_attested_roman(self):
        e={'lang_code':'en','word':'run','pos':'verb','senses':[{'glosses':['move fast']},{'glosses':['operate']}],
          'translations':[{'code':'it','word':'correre','sense':'move fast'},
            {'code':'ar','word':'رَكَضَ','roman':'rakaḍa','sense':'move fast'},
            {'code':'fr','word':'fonctionner','sense':'operate'},
            {'code':'es','word':'funcionar','sense':'operate'}]}
        rows=list(read_groups(e))
        self.assertEqual(len(rows),2)
        self.assertEqual(rows[0]['translations']['ar-latn'],'rakaḍa')
        self.assertNotIn('fr',rows[0]['translations'])
        self.assertNotIn('it',rows[1]['translations'])
        self.assertTrue(any(label.endswith('Top 1000') for label,_,_ in grammar_labels(rows[0])))
    def test_no_silent_language_alias(self):
        self.assertIsNone(lang_of({'code':'sh','lang':'Serbo-Croatian'}))
        self.assertEqual(lang_of({'code':'sh','tags':['Montenegrin']}),'me')
        self.assertIsNone(lang_of({'code':'zh','lang':'Chinese'}))
        self.assertEqual(lang_of({'code':'cmn','lang':'Mandarin'}),'zh')
    def test_directional_distinct_count(self):
        r={'kind':'word','category':'Core Vocabulary','translations':{'en':'a','it':'uno'}}
        d=Deficits([r],['en','it','fr'],'word',2)
        self.assertFalse(d.add(r))
        self.assertTrue(d.add({**r,'translations':{'en':'a','it':'un','fr':'un'}}))
        self.assertEqual(d.counts['en','it'],1)
        self.assertEqual(d.counts['it','en'],2)
        self.assertEqual(d.counts['en','fr'],1)
if __name__=='__main__':unittest.main()
