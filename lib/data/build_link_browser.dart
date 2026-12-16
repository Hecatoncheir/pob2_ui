import '../domain/build_import_link.dart';
import 'web_link.dart';

class BuildLinkBrowser {
  Future<void> open(Uri uri) async {
    if (!BuildImportLink.parse(uri.toString()).needsExport)
      throw const FormatException('Нужна страница персонажа poe.ninja.');
    await openWebLink(uri);
  }
}
