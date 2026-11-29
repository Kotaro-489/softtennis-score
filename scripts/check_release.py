#!/usr/bin/env python3
"""公開対象の秘密情報、Apple設定、任意のアーカイブを提出前に検査する。"""

import argparse
import json
import plistlib
import re
import struct
import subprocess
import sys
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
PHONE_ID = "com.kotaro489.softtennisscore"
WATCH_ID = PHONE_ID + ".watchapp"
PUBLIC_URLS = (
    "https://github.com/Kotaro-489/softtennis-score/blob/develop/app/assets/legal/privacy_ja.txt",
    "https://github.com/Kotaro-489/softtennis-score/issues",
)
PRIVATE_SUFFIXES = {
    ".p8", ".p12", ".pfx", ".pem", ".key", ".cer", ".der",
    ".mobileprovision", ".provisionprofile", ".jks", ".keystore",
    ".ipa", ".db", ".sqlite", ".sqlite3",
}
SECRET_PATTERNS = (
    re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    re.compile(rb"gh[pousr]_[A-Za-z0-9]{30,}"),
    re.compile(rb"github_pat_[A-Za-z0-9_]{40,}"),
    re.compile(rb"AKIA[A-Z0-9]{16}"),
    re.compile(rb"sk-(?:proj-)?[A-Za-z0-9_-]{32,}"),
)


def require(condition, message):
    """検査失敗を、秘密情報の値を含めないメッセージで通知する。"""
    if not condition:
        raise ValueError(message)


def read_plist(path):
    """ソースまたはアーカイブのProperty Listを読み込む。"""
    with path.open("rb") as stream:
        return plistlib.load(stream)


def check_public_files():
    """追跡済みと追加予定の非ignoreファイルを検査し、秘密値自体は出力しない。"""
    output = subprocess.check_output(
        ["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z"],
        cwd=ROOT,
    )
    for raw in set(output.split(b"\0")) - {b""}:
        relative = Path(raw.decode())
        path = ROOT / relative
        require(relative.suffix.lower() not in PRIVATE_SUFFIXES, f"非公開ファイル: {relative}")
        require("release-private" not in relative.parts, f"非公開フォルダ: {relative}")
        require(not relative.name.startswith(".env"), f"環境設定: {relative}")
        require(relative.name not in {"key.properties", "ExportOptions.local.plist", "Signing.local.xcconfig"},
                f"ローカル設定: {relative}")
        require(not any(part.endswith((".xcarchive", ".xcresult", ".dSYM")) for part in relative.parts),
                f"配布生成物: {relative}")
        if path.is_file():
            data = path.read_bytes()
            require(not any(pattern.search(data) for pattern in SECRET_PATTERNS),
                    f"秘密情報の可能性: {relative}（値は非表示）")
    ignored = subprocess.run(
        ["git", "check-ignore", "--quiet", "release-private/account.txt"], cwd=ROOT
    )
    require(ignored.returncode == 0, "release-private/を.gitignoreへ追加してください")


def check_manifest(path, phone=False):
    """追跡・収集の申告と、自前UserDefaultsに必要な理由宣言を検査する。"""
    manifest = read_plist(path)
    require(manifest.get("NSPrivacyTracking") is False, f"追跡申告: {path}")
    for key in ("NSPrivacyTrackingDomains", "NSPrivacyCollectedDataTypes", "NSPrivacyAccessedAPITypes"):
        require(isinstance(manifest.get(key), list), f"Manifestの必須配列: {path} / {key}")
    require(manifest["NSPrivacyCollectedDataTypes"] == [], f"収集の実装とポリシーを再確認: {path}")
    if phone:
        require(any(
            entry.get("NSPrivacyAccessedAPIType") == "NSPrivacyAccessedAPICategoryUserDefaults"
            and "CA92.1" in entry.get("NSPrivacyAccessedAPITypeReasons", [])
            for entry in manifest["NSPrivacyAccessedAPITypes"]
        ), f"UserDefaultsの理由宣言がありません: {path}")


def check_icons():
    """Xcode定義の全PNGについて、サイズと不透明RGB形式を確認する。"""
    for target in ("Runner", "SoftTennisScoreWatch"):
        directory = ROOT / f"app/ios/{target}/Assets.xcassets/AppIcon.appiconset"
        catalog = json.loads((directory / "Contents.json").read_text())
        for entry in catalog["images"]:
            require("filename" in entry, f"アイコン未設定: {target}")
            data = (directory / entry["filename"]).read_bytes()
            require(data[:8] == b"\x89PNG\r\n\x1a\n", "PNG形式ではありません")
            width, height = struct.unpack(">II", data[16:24])
            scale = float(entry.get("scale", "1x")[:-1])
            expected = int(float(entry["size"].split("x")[0]) * scale)
            require(width == height == expected, f"アイコンサイズ不一致: {target}/{entry['filename']}")
            chunk_types = []
            offset = 8
            while offset + 12 <= len(data):
                length = struct.unpack(">I", data[offset:offset + 4])[0]
                chunk_types.append(data[offset + 4:offset + 8])
                offset += length + 12
            require(data[25] == 2 and b"tRNS" not in chunk_types, f"不透明RGBアイコンが必要: {target}/{entry['filename']}")


def check_archive(archive):
    """実際の成果物のSDK、同梱Watch、両バージョン、プライバシー資材を検査する。"""
    phone = archive / "Products/Applications/Runner.app"
    watch = phone / "Watch/SoftTennisScoreWatch.app"
    infos = [read_plist(bundle / "Info.plist") for bundle in (phone, watch)]
    for bundle, info, identifier in zip((phone, watch), infos, (PHONE_ID, WATCH_ID)):
        require(info.get("CFBundleIdentifier") == identifier, f"Bundle ID不一致: {bundle.name}")
        require(info.get("ITSAppUsesNonExemptEncryption") is False, f"暗号申告がありません: {bundle.name}")
        sdk = re.search(r"(\d+)", info.get("DTSDKName", ""))
        require(sdk is not None and int(sdk.group(1)) >= 26, f"提出SDKが古い: {bundle.name}")
        check_manifest(bundle / "PrivacyInfo.xcprivacy", phone=bundle == phone)
    for key in ("CFBundleShortVersionString", "CFBundleVersion"):
        require(bool(infos[0].get(key)) and infos[0][key] == infos[1].get(key), f"iPhone/Watchの{key}が一致しません")
    require(infos[1].get("WKCompanionAppBundleIdentifier") == PHONE_ID, "Watch連携先が不正です")
    policy = phone / "Frameworks/App.framework/flutter_assets/assets/legal/privacy_ja.txt"
    require(policy.read_bytes() == (ROOT / "app/assets/legal/privacy_ja.txt").read_bytes(), "同梱ポリシーが一致しません")
    require((phone / "Frameworks/Flutter.framework/PrivacyInfo.xcprivacy").is_file(), "FlutterのPrivacy Manifestがありません")
    for sdk_name in ("sqflite_darwin", "url_launcher_ios"):
        require(any(sdk_name in str(path.relative_to(phone)) for path in phone.rglob("PrivacyInfo.xcprivacy")),
                f"依存SDKのPrivacy Manifestがありません: {sdk_name}")


def main():
    """ローカル検査を常に行い、指定時だけネット接続とアーカイブを追加検査する。"""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path)
    parser.add_argument("--check-public-urls", action="store_true")
    args = parser.parse_args()
    check_public_files()
    check_icons()
    check_manifest(ROOT / "app/ios/Runner/PrivacyInfo.xcprivacy", phone=True)
    check_manifest(ROOT / "app/ios/SoftTennisScoreWatch/PrivacyInfo.xcprivacy")
    if args.archive:
        check_archive(args.archive.resolve())
    if args.check_public_urls:
        for url in PUBLIC_URLS:
            request = Request(url, headers={"User-Agent": "SoftTennisScore-release-check"})
            with urlopen(request, timeout=30) as response:
                require(response.status == 200, f"公開URLを確認してください: {url}")
    print("公開ファイル・Apple提出設定の検査に成功しました。")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, plistlib.InvalidFileException) as error:
        print(f"提出前検査エラー: {error}", file=sys.stderr)
        sys.exit(1)
