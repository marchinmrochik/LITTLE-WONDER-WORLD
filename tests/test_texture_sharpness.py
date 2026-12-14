"""Import policy for SVG artwork: DPITexture everywhere except the listed raster exceptions."""
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
import texture_sharpness


class TextureSharpnessTests(unittest.TestCase):
    def test_every_svg_follows_the_import_policy(self):
        self.assertEqual(texture_sharpness.problems(), [])

    def test_conversion_keeps_uid_and_source(self):
        old = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\nuid="uid://abc"\npath="res://.godot/x.ctex"\n'
        text = texture_sharpness.dpi_import('assets/ui/x.svg', old)
        self.assertTrue(texture_sharpness.is_dpi(text))
        self.assertIn('uid="uid://abc"', text)
        self.assertIn('source_file="res://assets/ui/x.svg"', text)
        self.assertNotIn('.ctex', text)

    def test_raster_exceptions_exist(self):
        for source in texture_sharpness.KEEP_RASTER:
            self.assertTrue((ROOT / source).exists(), source)


if __name__ == '__main__':
    unittest.main()
