import unittest
from adverb_sprint import sense_options,ADV,Coverage,source_allowed,attach_reading
class SprintTests(unittest.TestCase):
    def test_senses_stay_separate(self):
        e={'lang_code':'en','pos':'adv','word':'fast','translations':[{'lang_code':'it','word':'velocemente','sense':'quickly'},{'lang_code':'ko','word':'빨리','sense':'quickly'},{'lang_code':'it','word':'saldamente','sense':'firmly'}]}
        groups=list(sense_options(e))
        self.assertEqual(len(groups),2)
        self.assertNotIn('ko',groups[1][3])
        self.assertEqual(groups[0][0],ADV)
    def test_no_restricted_source(self):
        self.assertFalse(source_allowed('CC BY-NC-SA 4.0'))
        self.assertFalse(source_allowed(''))
        self.assertTrue(source_allowed('https://creativecommons.org/licenses/by-sa/4.0/'))
    def test_reading_does_not_guess(self):
        t={'ar':'فَقَط'}
        attach_reading(t,{'فَقَط':{'faqaṭ'}})
        self.assertEqual(t['ar-latn'],'faqaṭ')
        t={'ar':'فقط'}
        attach_reading(t,{'فقط':{'faqaṭ'}})
        self.assertNotIn('ar-latn',t)
