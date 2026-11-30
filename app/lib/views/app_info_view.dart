import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/app_links.dart';

class AppInfoView extends ConsumerWidget {
  const AppInfoView({super.key});

  /// ブラウザを開けない場合も、URLをコピーして問い合わせできるようにする。
  Future<void> _openLink(BuildContext context, WidgetRef ref, Uri uri) async {
    var opened = false;
    try {
      opened = await ref.read(externalLinkOpenerProvider)(uri);
    } catch (_) {}
    if (opened || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ブラウザを開けませんでした'),
        content: SelectableText('通信状態を確認するか、URLをコピーしてください。\n$uri'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('閉じる'),
          ),
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: uri.toString()));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('URLをコピー'),
          ),
        ],
      ),
    );
  }

  /// 公開される問い合わせ窓口へ移る前に、個人情報の投稿を避ける案内を出す。
  Future<void> _contactSupport(BuildContext context, WidgetRef ref) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('お問い合わせ'),
        content: const Text(
          'GitHub Issuesをブラウザで開きます。投稿にはGitHubアカウントが必要です。\n\n'
          '投稿内容は公開されます。実名・メールアドレス・試合データ・'
          '個人情報の写った画像は投稿しないでください。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('問い合わせ先を開く'),
          ),
        ],
      ),
    );
    if (accepted == true && context.mounted) {
      await _openLink(context, ref, AppLinks.support);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('アプリ情報')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'SoftTennis Score',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          const Text(
            '試合記録は端末内に保存します。広告・アクセス解析・アカウント登録はありません。'
            'Apple Watchでの記録は、iPhoneから試合を引き渡して利用できます。',
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('プライバシーポリシー'),
            subtitle: const Text('通信なしでも確認できます'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PrivacyPolicyView(),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.open_in_new),
            title: const Text('公開中のプライバシーポリシー'),
            onTap: () => _openLink(context, ref, AppLinks.privacyPolicy),
          ),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('お問い合わせ・不具合報告'),
            subtitle: const Text('GitHub Issues（投稿は公開されます）'),
            onTap: () => _contactSupport(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('オープンソースライセンス'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'SoftTennis Score',
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'データの削除・機種変更\n'
            '完了試合は「履歴」の詳細から1件ずつ削除できます。'
            '進行中の試合やペア初期値を含む全データの削除はアプリを削除してください。'
            'Watchに未同期の記録がある場合は先に同期し、必要に応じてWatchのアプリも削除してください。'
            'OSのバックアップが有効な場合はデータがバックアップされることがあります。'
            '機種変更前にOSのバックアップ設定を確認してください。'
            'アプリ独自のクラウド同期・ファイル書き出し機能はありません。',
          ),
        ],
      ),
    ),
  );
}

class PrivacyPolicyView extends StatefulWidget {
  const PrivacyPolicyView({super.key});

  @override
  State<PrivacyPolicyView> createState() => _PrivacyPolicyViewState();
}

class _PrivacyPolicyViewState extends State<PrivacyPolicyView> {
  final _policy = rootBundle.loadString('assets/legal/privacy_ja.txt');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('プライバシーポリシー')),
    body: SafeArea(
      child: FutureBuilder<String>(
        future: _policy,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('読み込めませんでした。画面を開き直してください。'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: SelectableText(snapshot.data!),
          );
        },
      ),
    ),
  );
}
