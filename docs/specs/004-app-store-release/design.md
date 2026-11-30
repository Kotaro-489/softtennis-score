# Design 004 App Store公開準備

- `AppInfoView`を第4タブに追加する。試合入力のボタン・イベント・編集権は既存の責務のままにする。
- `PrivacyPolicyView`は同梱した`app/assets/legal/privacy_ja.txt`を読む。公開URLは同じファイルのGitHub上の表示を使用するため本文の二重管理を避ける。`develop`へのマージ後にログアウト状態で公開URLを確認する。
- 外部リンクは`url_launcher`を使い、`externalLinkOpenerProvider`をテスト時に差し替える。利用者が操作した時だけブラウザを開く。試合データはURL・投稿に添付しない。
- Flutterの標準UIは`flutter_localizations`で日本語へ揃える。
- 両AppleターゲットのResourcesへ`PrivacyInfo.xcprivacy`を明示追加する。Watchの自前コードには現時点でRequired Reason APIの直接利用がないため空配列とする。iPhoneは同期用UserDefaultsを宣言する。
- `WatchVersion.xcconfig`からFlutterの生成設定を読み、`MARKETING_VERSION`と`CURRENT_PROJECT_VERSION`を共用する。`flutter build ... --build-name/--build-number`も両アプリに適用される。
- OS・WatchConnectivityによる暗号化のみを使う実装に対して、`ITSAppUsesNonExemptEncryption=false`を両バンドルへ設定する。独自暗号やSDK追加時は見直す。
- `generate_app_icons.swift`はコートと白いボールを図形描画し、Xcode定義に従う全サイズをRGB PNGとして再生成する。
- `check_release.py`は公開ファイル検査・アイコン検査・Manifest検査を実施する。`--archive`では最終バンドルのSDK・バージョン・同梱ポリシー・依存SDKのManifestを検査する。`--check-public-urls`はマージ後のネット接続時に使う。
- `release-private/`に審査用の個人連絡先、配布設定、実機試験記録を置く。秘密値はリポジトリへ入れず、ignore対象でも公開資料やログへ転記しない。
