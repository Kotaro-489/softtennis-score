"""実際の秘密値を使わず、提出前検査の失敗条件を検証する。"""

import plistlib
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import check_release as checks


class PublicFilesTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        subprocess.run(["git", "init", "--quiet", str(self.root)], check=True)
        (self.root / ".gitignore").write_text("release-private/\n*.p8\n")
        patcher = patch.object(checks, "ROOT", self.root)
        patcher.start()
        self.addCleanup(patcher.stop)

    def test_ignored_private_files_do_not_block_public_sources(self):
        (self.root / "AuthKey_test.p8").write_text("local-only")
        (self.root / "source.dart").write_text("const name = 'SoftTennis Score';")
        checks.check_public_files()

    def test_force_added_ignored_key_is_rejected(self):
        (self.root / "AuthKey_test.p8").write_text("local-only")
        subprocess.run(["git", "add", "-f", "AuthKey_test.p8"], cwd=self.root, check=True)
        with self.assertRaisesRegex(ValueError, "非公開ファイル"):
            checks.check_public_files()

    def test_credential_content_is_rejected_without_printing_value(self):
        secret = "ghp_" + "A" * 36
        (self.root / "config.txt").write_text(secret)
        with self.assertRaises(ValueError) as caught:
            checks.check_public_files()
        self.assertNotIn(secret, str(caught.exception))


class ArchiveTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.archive = Path(self.directory.name)
        self.phone = self.archive / "Products/Applications/Runner.app"
        self.watch = self.phone / "Watch/SoftTennisScoreWatch.app"
        for bundle, identifier in ((self.phone, checks.PHONE_ID), (self.watch, checks.WATCH_ID)):
            bundle.mkdir(parents=True, exist_ok=True)
            info = {
                "CFBundleIdentifier": identifier,
                "CFBundleShortVersionString": "1.2.3",
                "CFBundleVersion": "42",
                "DTSDKName": "watchos26.2" if bundle == self.watch else "iphoneos26.2",
                "ITSAppUsesNonExemptEncryption": False,
                "WKCompanionAppBundleIdentifier": checks.PHONE_ID,
            }
            (bundle / "Info.plist").write_bytes(plistlib.dumps(info))
            source = checks.ROOT / f"app/ios/{'Runner' if bundle == self.phone else 'SoftTennisScoreWatch'}/PrivacyInfo.xcprivacy"
            (bundle / "PrivacyInfo.xcprivacy").write_bytes(source.read_bytes())
        self.policy = self.phone / "Frameworks/App.framework/flutter_assets/assets/legal/privacy_ja.txt"
        self.policy.parent.mkdir(parents=True)
        self.policy.write_bytes((checks.ROOT / "app/assets/legal/privacy_ja.txt").read_bytes())
        for relative in (
            "Frameworks/Flutter.framework/PrivacyInfo.xcprivacy",
            "sqflite_darwin_privacy.bundle/PrivacyInfo.xcprivacy",
            "url_launcher_ios_privacy.bundle/PrivacyInfo.xcprivacy",
        ):
            path = self.phone / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(plistlib.dumps({}))

    def test_complete_archive_and_nondefault_versions_are_accepted(self):
        checks.check_archive(self.archive)

    def test_mismatched_watch_build_is_rejected(self):
        path = self.watch / "Info.plist"
        info = checks.read_plist(path)
        info["CFBundleVersion"] = "1"
        path.write_bytes(plistlib.dumps(info))
        with self.assertRaisesRegex(ValueError, "CFBundleVersion"):
            checks.check_archive(self.archive)

    def test_old_sdk_is_rejected(self):
        path = self.phone / "Info.plist"
        info = checks.read_plist(path)
        info["DTSDKName"] = "iphoneos18.3"
        path.write_bytes(plistlib.dumps(info))
        with self.assertRaisesRegex(ValueError, "提出SDK"):
            checks.check_archive(self.archive)

    def test_missing_dependency_manifest_is_rejected(self):
        (self.phone / "url_launcher_ios_privacy.bundle/PrivacyInfo.xcprivacy").unlink()
        with self.assertRaisesRegex(ValueError, "依存SDK"):
            checks.check_archive(self.archive)

    def test_outdated_bundled_policy_is_rejected(self):
        self.policy.write_text("old policy")
        with self.assertRaisesRegex(ValueError, "同梱ポリシー"):
            checks.check_archive(self.archive)

    def test_missing_required_reason_is_rejected(self):
        path = self.phone / "PrivacyInfo.xcprivacy"
        manifest = checks.read_plist(path)
        manifest["NSPrivacyAccessedAPITypes"] = []
        path.write_bytes(plistlib.dumps(manifest))
        with self.assertRaisesRegex(ValueError, "UserDefaults"):
            checks.check_archive(self.archive)


if __name__ == "__main__":
    unittest.main()
