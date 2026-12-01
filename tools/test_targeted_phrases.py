import unittest
from recover_targeted_phrases import safe_pair,reading
class TestTargeted(unittest.TestCase):
    def test_quality(self):
        r={'src_text':'I am going home.','trg_text':'Idem svojoj kući.','bicleaner_ai_score':'.95','biroamer_entities_detected':'0'}
        self.assertIsNotNone(safe_pair(r))
        self.assertIsNone(safe_pair({**r,'biroamer_entities_detected':'1'}))
        self.assertIsNone(safe_pair({**r,'bicleaner_ai_score':'.4'}))
        self.assertIsNone(safe_pair({**r,'src_text':'Email me at foo@example.org.'}))
    def test_japanese(self):
        from fugashi import Tagger
        from pykakasi import kakasi
        r=reading('私は日本語を勉強します。',Tagger(),kakasi())
        self.assertIsNotNone(r)
        self.assertIn('nihongo',r)
