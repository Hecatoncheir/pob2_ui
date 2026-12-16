import 'dart:io';

bool isWebLink(Uri uri) =>
    (uri.isScheme('https') || uri.isScheme('http')) &&
    uri.host.isNotEmpty &&
    uri.userInfo.isEmpty;

Future<void> openWebLink(Uri uri) async {
  if (!isWebLink(uri)) throw FormatException(uri.toString());
  final command = Platform.isWindows
      ? 'rundll32.exe'
      : Platform.isMacOS
      ? '/usr/bin/open'
      : 'xdg-open';
  await Process.start(command, [
    if (Platform.isWindows) 'url.dll,FileProtocolHandler',
    uri.toString(),
  ], mode: ProcessStartMode.detached);
}
