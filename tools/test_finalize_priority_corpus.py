import unittest
from finalize_priority_corpus import isolate,digest
class IntegrityTest(unittest.TestCase):
    def test_isolation_and_original_identity(self):
        old={'id':'old','category':'Food','subtopic':'Fruit','kind':'word','translations':{'en':'apple','it':'mela'}}
        new={'id':'new','category':'Food','subtopic':'Fruit','kind':'word','translations':{'en':'pear','it':'pera'},'source':'dictionary'}
        phrase={**new,'id':'p','kind':'phrase','category':'Conversation'}
        gram={**new,'id':'g','category':'Grammar | Verbs - Top 1000'}
        rows=isolate([old],[{**old,'translations':{'en':'wrong'}},new,phrase,gram])
        self.assertEqual(digest(rows[:1]),digest([old]))
        self.assertEqual([r['category'] for r in rows],['Food','Extended Vocabulary','Extended Sentences','Grammar | Verbs - Top 1000'])
        self.assertEqual(rows[1]['imported_category'],'Food')
        self.assertEqual(old['translations']['en'],'apple')
