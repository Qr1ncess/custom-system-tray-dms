from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from icon_theme import lookup


class ApplicationIconLookupTest(unittest.TestCase):
    def setUp(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.base = Path(temporary.name)
        self.theme = self.base / "Example"
        for group in ("apps", "panel"):
            (self.theme / "32x32" / group).mkdir(parents=True)
        (self.theme / "index.theme").write_text(
            "[Icon Theme]\nName=Example\nDirectories=32x32/apps,32x32/panel\n"
            "[32x32/apps]\nSize=32\nContext=Applications\n"
            "[32x32/panel]\nSize=32\nContext=Status\n",
            encoding="utf-8",
        )

    def icon(self, name, group="apps"):
        path = self.theme / "32x32" / group / (name + ".svg")
        path.touch()
        return path

    def resolve(self, tray_name="", app_names=(), app_directory=""):
        return lookup("Example", tray_name, 32, 1, app_directory,
                      [self.base], [self.base], app_names)

    def test_themed_app_icon_takes_priority_over_native_tray_variant(self):
        self.icon("steam_tray_mono", "panel")
        themed = self.icon("steam")
        self.assertEqual(self.resolve("steam_tray_mono", ["steam"]), themed)

    def test_pixmap_only_items_match_application_names_and_reverse_dns_aliases(self):
        teams = self.icon("teams-for-linux")
        music = self.icon("app.ytmdesktop.ytmdesktop")
        self.assertEqual(self.resolve(app_names=["Teams-for-Linux"]), teams)
        self.assertEqual(self.resolve(app_names=["YTMDesktop"]), music)

    def test_ambiguous_aliases_do_not_replace_the_native_icon(self):
        self.icon("com.example.player")
        self.icon("org.other.player")
        self.assertIsNone(self.resolve(app_names=["Player"]))

    def test_named_status_icon_and_private_path_are_preserved_as_fallbacks(self):
        warning = self.icon("dialog-warning", "panel")
        self.assertEqual(self.resolve("dialog-warning"), warning)
        private = self.base / "private"
        private.mkdir()
        icon = private / "app-private.svg"
        icon.touch()
        self.assertEqual(self.resolve("app-private", ["Unmatched"], str(private)), icon)


if __name__ == "__main__":
    unittest.main()
