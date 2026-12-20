import unittest
from src.dowvideo.xray import extract_candidates


class XRayTests(unittest.TestCase):
    def test_extracts_hls_and_resolves_relative_url(self):
        html = '<video><source src="//cdn.example.test/movie/index.m3u8"></video>'
        found = extract_candidates(html, "https://site.example.test/watch/1")
        self.assertEqual(found[0]["kind"], "HLS")
        self.assertEqual(found[0]["url"], "https://cdn.example.test/movie/index.m3u8")

    def test_marks_placeholder(self):
        html = '<video src="/assets/1s_blank.mp4"></video>'
        found = extract_candidates(html, "https://site.example.test/watch")
        self.assertEqual(found[0]["status"], "PLACEHOLDER - LOAI BO")

    def test_finds_iframe_and_deduplicates(self):
        html = '<iframe src="/player/embed?id=5"></iframe><iframe src="/player/embed?id=5"></iframe>'
        found = extract_candidates(html, "https://site.example.test/watch")
        self.assertEqual(len(found), 1)
        self.assertEqual(found[0]["kind"], "IFRAME")

    def test_ignores_data_and_javascript_urls(self):
        html = '<video src="data:video/mp4,abc"></video><a href="javascript:void(0)">x</a>'
        self.assertEqual(extract_candidates(html, "https://site.example.test/"), [])


if __name__ == "__main__":
    unittest.main()
