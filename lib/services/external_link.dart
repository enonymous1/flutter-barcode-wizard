import 'package:url_launcher/url_launcher.dart';

/// Opens [url] outside the app (browser / system handler).
/// External links never replace the app's own navigation.
/// The launcher is injectable so tests can prove the call without
/// a platform channel.
Future<bool> openExternalLink(
  String url, {
  Future<bool> Function(Uri uri)? launcher,
}) async {
  final uri = Uri.parse(url);
  if (launcher != null) {
    return launcher(uri);
  }
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
