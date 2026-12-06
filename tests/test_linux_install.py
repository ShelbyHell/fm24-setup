import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import zipfile


ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "linux-install.sh"
FM_USER = "Sports Interactive/Football Manager 2024"
SKIN = "Buildup24 v2.fmf"
LNC = ("FM24 Fix by FMScout.lnc", "FM24 Club Names by FMScout.lnc")
FILES = (
    "lnc/all/fake.lnc",
    "edt/permanent/fake.edt",
    "dbc/germany.dbc",
    "dbc/permanent/germany.dbc",
    "dbc/permanent/1_japan_removed_clubs.dbc",
    "dbc/permanent/brazil_kits.dbc",
    "dbc/permanent/forbidden names.dbc",
    "dbc/permanent/italy.dbc",
    "dbc/permanent/japan_fake.dbc",
    "dbc/permanent/j league non player.dbc",
    "dbc/permanent/language/Licensing2.dbc",
    "dbc/permanent/language/Licensing2_chn.dbc",
    "dbc/permanent/Licensing2.dbc",
    "dbc/permanent/Licensing2_chn.dbc",
    "lnc/all/acc Inter unlic 24.lnc",
    "lnc/all/acmilan unlic 24.lnc",
    "lnc/all/inter unlic 24.lnc",
    "lnc/all/japanese names.lnc",
    "lnc/all/lic_dan_swe_fra.lnc",
    "lnc/all/licensing club name_fm24.lnc",
    "lnc/all/roma.lnc",
    "lnc/all/nleague.lnc",
    "lnc/all/FM27 Fix by FMScout.lnc",
    "lnc/all/FM27 Club Names by FMScout.lnc",
)


class LinuxInstallTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="fm24-linux-")
        self.addCleanup(self.temp.cleanup)
        self.work = Path(self.temp.name)
        self.home = self.work / "home"
        self.steam = self.home / ".local/share/Steam"
        (self.steam / "steamapps").mkdir(parents=True)
        self.bin = self.work / "bin"
        self.bin.mkdir()
        self.env = os.environ.copy()
        for key in ("WINEPREFIX", "FM24_GAME_DIR", "FM24_USER_DIR", "FM24_CACHE_DIR", "BASH_ENV", "CDPATH"):
            self.env.pop(key, None)
        self.env.update(
            HOME=str(self.home),
            XDG_DATA_HOME=str(self.home / ".local/share"),
            XDG_CACHE_HOME=str(self.home / ".cache"),
            PATH=f"{self.bin}{os.pathsep}{self.env['PATH']}",
            TERM="dumb",
        )
        self.stub("pgrep", "exit 1\n")
        # Never make real network requests, including when a test fails.
        self.stub("curl", "exit 99\n")

    def stub(self, name, body):
        path = self.bin / name
        path.write_text("#!/usr/bin/env bash\n" + body)
        path.chmod(0o755)

    def run_bash(self, command, *, input="", **env):
        return subprocess.run(
            ["bash", "-c", 'source "$1"\n' + command, "test-linux-install", str(SCRIPT)],
            input=input,
            text=True,
            capture_output=True,
            env={**self.env, **{key: str(value) for key, value in env.items()}},
            timeout=10,
        )

    def assert_success(self, result):
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def make_db(self, game, versions=("2400", "2430", "2500")):
        db = game / "data/database/db"
        for version in versions:
            for name in (*FILES, "lnc/all/keep.lnc"):
                path = db / version / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("original")
        return db

    def assert_fixed(self, db):
        for version in db.iterdir():
            for name in FILES:
                self.assertFalse((version / name).exists(), version / name)
            for name in LNC:
                self.assertEqual((version / "lnc/all" / name).read_bytes(), (ROOT / name).read_bytes())
            self.assertEqual((version / "lnc/all/keep.lnc").read_text(), "original")

    def make_profile(self, prefix=None):
        if prefix is None:
            prefix = self.steam / "steamapps/compatdata/2252570/pfx"
        user = prefix / "drive_c/users/steamuser"
        docs = user / "Documents" / FM_USER
        cache = user / "AppData/Local" / FM_USER / "Caches"
        docs.mkdir(parents=True)
        cache.mkdir(parents=True)
        return docs, cache

    def test_steam_libraries_all_versions_and_idempotence(self):
        extra = self.work / "Extra Steam Library"
        dbs = [self.make_db(lib / "steamapps/common/Football Manager 2024") for lib in (self.steam, extra)]
        (self.steam / "steamapps/libraryfolders.vdf").write_text(
            f'"libraryfolders"\n{{\n\t"1"\n\t{{\n\t\t"path"\t\t"{extra}"\n\t}}\n}}\n'
        )
        (self.home / ".steam").mkdir()
        (self.home / ".steam/root").symlink_to(self.steam, target_is_directory=True)
        result = self.run_bash("apply_fix")
        self.assert_success(result)
        for db in dbs:
            self.assert_fixed(db)
            self.assertEqual(result.stdout.count(f"[{db}/2430]"), 1)
        result = self.run_bash("apply_fix")
        self.assert_success(result)
        self.assertIn("0 changes", result.stdout)

    def test_flatpak_steam(self):
        steam = self.home / ".var/app/com.valvesoftware.Steam/.local/share/Steam"
        db = self.make_db(steam / "steamapps/common/Football Manager 2024")
        self.assert_success(self.run_bash("apply_fix"))
        self.assert_fixed(db)

    def test_manual_quoted_path_preserves_spaces_and_apostrophes(self):
        game = self.work / "Football Manager's 2024"
        db = self.make_db(game)
        self.assert_success(self.run_bash("apply_fix", input=f'"{game}"\n'))
        self.assert_fixed(db)

    def test_explicit_database_version_resolves_siblings(self):
        db = self.make_db(self.work / "Custom Game")
        self.assert_success(self.run_bash("apply_fix", FM24_GAME_DIR=db / "2430"))
        self.assert_fixed(db)

    def test_invalid_override_does_not_change_detected_installation(self):
        db = self.make_db(self.steam / "steamapps/common/Football Manager 2024")
        result = self.run_bash("apply_fix", FM24_GAME_DIR=self.work / "missing")
        self.assertNotEqual(result.returncode, 0)
        self.assertTrue((db / "2430/lnc/all/fake.lnc").is_file())

    def test_running_game_blocks_fix_and_cache_clear(self):
        db = self.make_db(self.steam / "steamapps/common/Football Manager 2024")
        _, cache = self.make_profile()
        (cache / "keep").write_text("cache")
        self.stub("pgrep", "exit 0\n")
        for command in ("apply_fix", "clear_cache"):
            with self.subTest(command=command):
                result = self.run_bash(command)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("is running", result.stdout)
        self.assertTrue((db / "2430/lnc/all/fake.lnc").is_file())
        self.assertTrue((cache / "keep").is_file())

    def test_cache_clear_includes_hidden_entries_but_not_symlink_targets(self):
        docs, cache = self.make_profile()
        (docs / "save.fm").write_text("save")
        (cache / ".hidden").write_text("cache")
        (cache / "nested").mkdir()
        (cache / "nested/file").write_text("cache")
        (cache / "external").symlink_to(docs, target_is_directory=True)
        self.assert_success(self.run_bash("clear_cache"))
        self.assertEqual(list(cache.iterdir()), [])
        self.assertEqual((docs / "save.fm").read_text(), "save")

    def test_cache_override_refuses_non_cache_folder(self):
        (self.home / "keep").write_text("important")
        result = self.run_bash("clear_cache", FM24_CACHE_DIR=self.home)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual((self.home / "keep").read_text(), "important")

    def test_backup_contains_only_existing_selected_folders(self):
        docs, _ = self.make_profile()
        for name in ("games/save.fm", "tactics/test.fmf", "editor data/test.fmf", "skins/skip.fmf"):
            path = docs / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(name)
        self.assert_success(self.run_bash("do_backup"))
        archives = list((docs / "Backups").glob("FM24_Backup_*.zip"))
        self.assertEqual(len(archives), 1)
        with zipfile.ZipFile(archives[0]) as archive:
            files = {name for name in archive.namelist() if not name.endswith("/")}
            self.assertEqual(files, {"games/save.fm", "tactics/test.fmf", "editor data/test.fmf"})

    def test_local_skin_and_explicit_user_directory(self):
        docs = self.work / "Custom User Data"
        docs.mkdir()
        (self.work / SKIN).write_bytes(b"local skin")
        result = self.run_bash('RES="$LOCAL_RES"; install_skin', LOCAL_RES=self.work, FM24_USER_DIR=docs)
        self.assert_success(result)
        self.assertEqual((docs / "skins" / SKIN).read_bytes(), b"local skin")

    def test_existing_skin_is_not_downloaded_again(self):
        docs, _ = self.make_profile()
        (docs / "skins").mkdir()
        (docs / "skins" / SKIN).write_bytes(b"x" * 1000001)
        self.assert_success(self.run_bash("install_skin"))

    def test_download_is_validated_before_installation(self):
        docs, _ = self.make_profile()
        self.stub("curl", 'while [ "$1" != -o ]; do shift; done\nhead -c 1000001 /dev/zero > "$2"\n')
        self.assert_success(self.run_bash("install_skin"))
        self.assertEqual((docs / "skins" / SKIN).stat().st_size, 1000001)
        self.assertEqual(list((docs / "skins").glob(".buildup24.*")), [])

    def test_failed_download_keeps_existing_skin_and_removes_partial_file(self):
        docs, _ = self.make_profile()
        (docs / "skins").mkdir()
        (docs / "skins" / SKIN).write_bytes(b"old skin")
        for code in (0, 22):
            with self.subTest(curl_exit=code):
                self.stub("curl", f'while [ "$1" != -o ]; do shift; done\nprintf "error page" > "$2"\nexit {code}\n')
                self.assertNotEqual(self.run_bash("install_skin").returncode, 0)
                self.assertEqual((docs / "skins" / SKIN).read_bytes(), b"old skin")
                self.assertEqual(list((docs / "skins").glob(".buildup24.*")), [])

    def test_custom_wineprefix(self):
        prefix = self.work / "Heroic Prefix"
        docs, cache = self.make_profile(prefix)
        result = self.run_bash('require_user_dir && printf "%s\\n" "${USER_DIRS[@]}" "${CACHE_DIRS[@]}"', WINEPREFIX=prefix)
        self.assert_success(result)
        self.assertEqual(result.stdout.splitlines(), [str(docs), str(cache)])

    def test_full_setup_stops_on_failure_and_menu_exits_on_eof(self):
        result = self.run_bash("main", input="5\n\n0\n", FM24_GAME_DIR=self.work / "missing")
        self.assert_success(result)
        self.assertIn("Full setup stopped", result.stdout)
        self.assertNotIn("FULL SETUP COMPLETE", result.stdout)
        self.assert_success(self.run_bash("main"))


if __name__ == "__main__":
    unittest.main()
