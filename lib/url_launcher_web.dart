import 'dart:html' as html;

Future<bool> launchUrlInBrowser(Uri uri) async {
  html.window.open(uri.toString(), '_blank');
  return true;
}
