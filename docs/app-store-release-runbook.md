# SoftTennis Score App Store公開作業手順書

確認日：2026年11月30日。対象はiPhone／iPadアプリとApple Watchコンパニオン。アプリの準備が終わった後、以下の順で実機試験、署名、App Store Connect登録、審査提出を行う。Appleアカウントの認証、契約への同意、実機操作、配信判断は利用者が行う。

## 1 公開用のソースを確定する

1. 対応PRのCI成功を確認し、レビュー後に`develop`へマージする。公開するコミットを記録する。
2. 作業フォルダの差分を確認してから最新版を取得する。未保存の差分がある場合は保護してから更新する。
3. `.fvmrc`のFlutter 3.47.2を選び、ルートで`./scripts/verify.sh`を実行する。
4. 外部から次のURLをログインなしで開く。ポリシー本文と問い合わせ窓口が読めることを確認する。PR未マージ時はポリシーが404になるため提出しない。

| App Store Connectの項目 | 入力するURL |
| --- | --- |
| プライバシーポリシーURL | https://github.com/Kotaro-489/softtennis-score/blob/develop/app/assets/legal/privacy_ja.txt |
| サポートURL | https://github.com/Kotaro-489/softtennis-score/issues |

5. `python3 scripts/check_release.py --check-public-urls`も実行する。URLの疎通に加え、表示内容とIssuesが有効なことをブラウザで確認する。

問い合わせの投稿にはGitHubアカウントが必要で、投稿内容は公開される。個人情報は投稿しない。将来非公開の問い合わせ窓口へ変更する場合は、ポリシー・アプリ内リンク・ストア情報を一緒に更新する。

## 2 Apple Developerと配信範囲を準備する

1. Apple Developer Programの有効なメンバーシップを確認する。Xcode Settings > Accountsで本人のApple Accountへログインする。
2. App Store Connectの契約・規約を確認する。有料配信や課金を選ぶ場合は該当する税務・銀行情報の登録も済ませる。
3. DeveloperのIdentifiersで以下を確認する。既存登録があれば同じものを使う。

| 対象 | Bundle ID |
| --- | --- |
| iPhone | `com.kotaro489.softtennisscore` |
| Apple Watch | `com.kotaro489.softtennisscore.watchapp` |

4. 公開する国・地域、無料／有料を決める。EUに配信する場合は、DSAのトレーダー該当性を本人が判断してApp Store Connectで申告する。連絡先の提出や公開が必要な場合がある。[AppleのDSA案内](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/)
5. 日本語以外のUIは提供していないため、主言語は日本語にする。ストアの提供地域と表示言語は別設定である。

Apple Accountのパスワード、2段階認証コード、API秘密鍵、証明書と秘密鍵、税務・銀行情報、審査連絡先はGitHubやIssuesへ書かない。必要なローカルファイルは`release-private/`へ保存する。このディレクトリはGit対象外。

## 3 実機で出荷前試験をする

1. iPhoneとApple Watchをペアリングし、両方へアプリをインストールする。Xcodeは`app/ios/Runner.xcworkspace`を開く。`flutter clean`後は先に`app/`で`flutter pub get`を行う。
2. [Apple Watch実機確認手順](apple-watch-runbook.md)を一通り実行し、試した機種・OS・ビルド番号・結果を`release-private/device-checks.txt`へ記録する。スクリーンショットには架空の選手名を使う。
3. iPhoneで以下を確認する。
   - オフライン起動、3・5・7・9ゲーム、デュースあり／なし、1st／2nd、ダブルフォルト、2段階取消。
   - 試合途中のアプリ終了後に、ポイント・サービス状態が復元されること。
   - 完了試合の履歴・集計・削除、アプリ情報のオフラインポリシー、問い合わせの注意文、外部リンク。
   - 文字拡大、ダークモード、VoiceOver、縦横表示。iPadも配信対象なのでiPadのレイアウトを確認する。
4. Watchで通信切断中の操作・再起動・試合完了を行い、再接続後にiPhoneへ同じ内容が重複なく保存されることを確認する。通常復帰・強制復帰、Watch操作中のiPhone編集禁止も確認する。
5. OSバックアップからの復元を別端末または検証環境で確認する。アプリ独自のJSON出力・クラウド同期は提供していない。記録が必要な実データを消して試験しない。

全データ削除の試験では、iOSの「Appを取り除く」ではなく「Appを削除」を選ぶ。OSバックアップやWatch側に残る情報の管理は別途行う。

## 4 署名付きアーカイブを作る

調査時点の最低提出要件はXcode 26以降とiOS／watchOS 26 SDK。現在の固定Xcode 26.3はこの条件を満たす。提出当日に[Appleの最新要件](https://developer.apple.com/news/upcoming-requirements/)を再確認し、変わっていれば先にツールチェーン更新を行う。

1. `app/pubspec.yaml`の`version`を確認する。初回は`1.0.0+1`。同じビルド番号をアップロード済みなら、`+2`以降へ進める。
2. `app/`で次を実行する。最後の数値は実際の提出番号に合わせる。

   ```bash
   flutter pub get
   flutter build ios --release --config-only --build-name=1.0.0 --build-number=1
   ```

3. XcodeでRunnerとSoftTennisScoreWatchのSigning & Capabilitiesを開き、本人の同一TeamとAutomatically manage signingを確認する。Bundle IDは上記の値を使う。秘密鍵のエクスポートやAPIキーは通常のXcodeアップロードに不要。
4. Runnerスキーム、Any iOS Deviceを選び、Product > Archiveを実行する。Watchも同梱される。
5. Organizerで作成したアーカイブを右クリックし、Show in Finderで場所を調べる。次のコマンドにその絶対パスを渡す。

   ```bash
   python3 scripts/check_release.py --archive "/実際の保存先/SoftTennisScore.xcarchive"
   ```

6. OrganizerからGenerate Privacy Reportを実行し、自作ManifestとFlutter・SQLite・URL起動SDKを含む申告を確認する。iPhone／Watchのバージョン・ビルド番号は同じ値でなければならない。
7. Validate Appを実行し、問題を解消する。CIの未署名成功はここでの本人署名・検証の代わりにはならない。
8. Distribute App > App Store Connect > Uploadでアップロードする。ビルド処理の完了を待つ。

現在の実装は独自暗号を持たず、OS提供機能だけを使うため両Info.plistに`ITSAppUsesNonExemptEncryption=false`を設定している。SDKや暗号処理を追加した場合は再評価する。本人に適用される輸出関連の申告義務は[Appleの暗号輸出案内](https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations)で確認する。

## 5 App Store Connectへ登録する

1. My Apps > ＋ > New AppでiOSアプリを登録する。Bundle IDはiPhone側を選び、主言語を日本語にする。Watchはコンパニオンとして同じアプリに含める。
2. 表示名は`SoftTennis Score`を基本とする。登録済み名称との競合がある場合は、利用可能な名前を選ぶ。SKUは管理用の任意の識別子にする。
3. カテゴリはスポーツを候補とし、価格・配信地域を本人の方針どおり設定する。
4. 以下の文面を実機で確認した機能に合わせて登録する。実機未確認の互換性や「連盟公認」といった主張は追加しない。

サブタイトル案：`ポイント入力・試合履歴・勝敗集計`

説明文案：

> ソフトテニスのダブルスを、試合中も手軽に記録。自分・相手の得点を大きなボタンで入力し、履歴と集計で試合を振り返れます。
>
> 3・5・7・9ゲーム、デュースあり／なし、サービス順、1st／2nd、フォルト・取消に対応。試合途中の記録は端末内へ保存し、通信なしでも再開できます。
>
> iPhoneではApple Watchへ試合を引き渡して記録できます。Watchは切断中も記録を保存し、再接続後にiPhoneへ同期します。Watchでの試合作成はできません。
>
> 広告・アカウント登録はありません。記録は端末内に保存します。共有・共同編集・アプリ独自のクラウド同期には対応していません。

キーワード案：`ソフトテニス,スコア,試合,記録,ダブルス,得点,集計,部活,練習`

5. ポリシーURL・サポートURLを第1節どおり登録する。Copyrightには本人が権利を持つ表記を入力する。審査用連絡先には本人へ連絡可能な本名・電話・メールを入力する。これらの入力値をGitHubへ転記しない。
6. App Privacyで現行実装を確認し、「データを収集しない」を選ぶ。端末内の保存と本人のペアリング済みWatch間同期だけで、開発者・広告・解析サーバーへの送信はない。GitHubは利用者が外部ブラウザで開く窓口であり、試合データの自動送信はない。第三者SDKや送信機能を追加した場合は必ず回答を見直す。[Appleのデータ収集定義](https://developer.apple.com/app-store/app-privacy-details/)
7. 更新済みの年齢レーティング質問に実態どおり回答する。広告、チャット、ユーザー同士の投稿、ギャンブル、暴力表現などは実装していない。GitHubへの外部サポートリンクがあることも含めて画面の質問を確認し、年齢区分はシステムの判定に従う。
8. アクセシビリティ情報を掲載する場合は、実機で確認できた項目だけを申告する。暗号・コンテンツ権利などの質問にも本人が回答する。

## 6 スクリーンショットを登録する

1. 実際のアプリを起動し、架空のペア・選手名で試合作成、得点、履歴、集計を撮影する。実ユーザー名、デバッグ表示、個人の通知を含めない。
2. iPhone・iPad・Watchそれぞれ、App Store Connectで要求されるサイズの画像を登録する。現行アプリはiPadを含むUniversal設定なのでiPad素材も必要。
3. iPhoneは6.9インチ枠、iPadは13インチ枠に表示される対応サイズを使う。Watchでは例として416×496または312×390など、対応する実画面サイズを使用し、同じ言語内・全ローカライズでサイズを揃える。サイズの追加変更があるため、必ず[最新の仕様表](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)と照合する。
4. ストアアイコンはアーカイブから取得される。白いボールとコートの図案が表示されることを確認する。

## 7 TestFlightと審査提出を行う

1. TestFlightの内部テストへアップロードしたビルドを追加し、配布版で第3節の主要操作を再確認する。Watchコンパニオンもインストールする。
2. ベータテスト用の情報を入力する。外部テスターへ配る場合はBeta App Reviewを申請する。テスターのメールアドレスはGitHubに保存しない。
3. App Storeの提出バージョンに検証済みビルドを選ぶ。ログインは不要なので、審査情報のSign-in requiredは無効にする。
4. Review Notesには次の情報を入力する。

   ```text
   本アプリは個人選手向けのオフラインのソフトテニス記録アプリです。ログイン・課金はありません。
   「試合」タブでペア名と4名の選手名を入力し、ゲーム数・デュース有無・サービス設定を選んで開始します。
   得点ボタン、フォルト、取消から記録し、完了後は「履歴」「集計」で確認できます。
   「アプリ情報」からポリシー、サポート、ライセンスを確認できます。
   Apple WatchはiPhoneとペアリングして利用するコンパニオンです。
   iPhoneの得点画面にあるWatchアイコンから引き渡し、Watchアプリを開いて記録します。
   Watchで記録中はiPhoneは閲覧専用です。Watch単体での試合作成はありません。
   ```

5. 自動公開ではなく手動公開を選ぶと、承認後に公開日を本人が決められる。
6. Add for Reviewの後、提出一覧でSubmit to App Reviewまで操作する。審査の問い合わせにはApp Store Connectから回答する。[Appleの提出案内](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/)
7. 承認後に公開し、ストアからダウンロードしたアプリで起動・履歴保存・Watch連携を確認する。

## 完了の判定

- [ ] 公開URLを未ログイン状態で確認した
- [ ] 実機iPhone・iPad・Watchとバックアップ復元を確認した
- [ ] 本人署名のArchiveをValidateしアップロードした
- [ ] 価格・地域・プライバシー・年齢・審査連絡先を登録した
- [ ] スクリーンショットとTestFlightの確認が終わった
- [ ] 審査承認・手動公開・ストア配布版の確認が終わった

## 調査根拠

- [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)：完成度、サポート、プライバシーポリシー
- [Apple Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/)：提出SDK・年齢レーティング
- [Privacy Manifest](https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk)：自作・依存SDKのManifest同梱
- [Required Reason API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)：自前UserDefaultsの利用理由
