import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:softtennis_score/main.dart';
import 'package:softtennis_score/providers/app_providers.dart';
import 'package:softtennis_score/services/app_links.dart';
import 'package:softtennis_score/views/app_info_view.dart';

import '../support/memory_match_repository.dart';

void main() {
  testWidgets('試合がなくても日本語でプライバシー本文とライセンスを確認できる', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          matchRepositoryProvider.overrideWithValue(MemoryMatchRepository()),
        ],
        child: const SoftTennisScoreApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('アプリ情報').last);
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(AppInfoView));
    expect(Localizations.localeOf(context), const Locale('ja'));
    await tester.tap(find.text('プライバシーポリシー'));
    await tester.pumpAndSettle();
    final policy = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(
      policy.data,
      await rootBundle.loadString('assets/legal/privacy_ja.txt'),
    );
    expect(policy.data, contains('アカウント登録の機能はありません'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    final license = find.text('オープンソースライセンス');
    await tester.ensureVisible(license);
    await tester.tap(license);
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('${platform.name}の文字2倍・ダーク表示でも確認後だけ問い合わせ先を開く', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue();
      });
      final opened = <Uri>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            externalLinkOpenerProvider.overrideWithValue((uri) async {
              opened.add(uri);
              return true;
            }),
          ],
          child: MaterialApp(
            darkTheme: ThemeData.dark(),
            themeMode: ThemeMode.system,
            home: const AppInfoView(),
          ),
        ),
      );
      final contact = find.text('お問い合わせ・不具合報告');
      await tester.scrollUntilVisible(contact, 200);
      await tester.pumpAndSettle();
      await tester.tap(contact);
      await tester.pumpAndSettle();
      expect(find.textContaining('投稿内容は公開されます'), findsOneWidget);
      expect(opened, isEmpty);
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();
      expect(opened, isEmpty);
      await tester.tap(contact);
      await tester.pumpAndSettle();
      final open = find.widgetWithText(FilledButton, '問い合わせ先を開く');
      expect(tester.getSize(open).height, greaterThanOrEqualTo(44));
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(opened, [AppLinks.support]);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant({platform}));
  }

  for (final throwsError in [false, true]) {
    testWidgets('外部リンクの${throwsError ? '例外' : '失敗'}時はURLをコピーできる', (
      tester,
    ) async {
      final clipboard = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          clipboard.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            externalLinkOpenerProvider.overrideWithValue((uri) async {
              if (throwsError) throw StateError('ブラウザなし');
              return false;
            }),
          ],
          child: const MaterialApp(home: AppInfoView()),
        ),
      );
      await tester.tap(find.text('公開中のプライバシーポリシー'));
      await tester.pumpAndSettle();
      expect(find.text('ブラウザを開けませんでした'), findsOneWidget);
      await tester.tap(find.text('URLをコピー'));
      await tester.pumpAndSettle();
      expect(
        clipboard
            .where((call) => call.method == 'Clipboard.setData')
            .single
            .arguments,
        {'text': AppLinks.privacyPolicy.toString()},
      );
      expect(tester.takeException(), isNull);
    });
  }
}
