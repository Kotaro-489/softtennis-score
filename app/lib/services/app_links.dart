import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class AppLinks {
  static final privacyPolicy = Uri.https(
    'github.com',
    '/Kotaro-489/softtennis-score/blob/develop/app/assets/legal/privacy_ja.txt',
  );
  static final support = Uri.https(
    'github.com',
    '/Kotaro-489/softtennis-score/issues',
  );
}

typedef ExternalLinkOpener = Future<bool> Function(Uri uri);

final externalLinkOpenerProvider = Provider<ExternalLinkOpener>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
