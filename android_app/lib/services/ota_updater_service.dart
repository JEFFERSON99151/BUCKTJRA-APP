import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class OtaRelease {
  const OtaRelease({required this.tagName, required this.name,
    required this.apkUrl, required this.publishedAt});
  final String tagName;
  final String name;
  final String apkUrl;
  final DateTime? publishedAt;
}

class OtaUpdaterService extends ChangeNotifier {
  static const releasesUrl =
      'https://api.github.com/repos/JEFFERSON99151/BUCKTJRA-APP/releases/latest';
  OtaRelease? latestRelease;
  bool checking = false;
  bool downloading = false;
  double progress = 0;
  String status = 'Aguardando verificação';
  String? error;

  Future<OtaRelease?> checkForUpdate() async {
    checking = true;
    error = null;
    status = 'Consultando GitHub Releases...';
    notifyListeners();
    try {
      final response = await http.get(Uri.parse(releasesUrl),
        headers: {'Accept': 'application/vnd.github+json'})
        .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw HttpException('GitHub respondeu HTTP \${response.statusCode}.');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final assets = data['assets'] as List<dynamic>? ?? const [];
      Map<String, dynamic>? apk;
      for (final item in assets) {
        if (item is Map<String, dynamic> &&
            (item['name'] as String? ?? '').toLowerCase().endsWith('.apk')) {
          apk = item;
          break;
        }
      }
      if (apk == null) throw const HttpException('Release sem arquivo APK.');
      latestRelease = OtaRelease(
        tagName: data['tag_name'] as String? ?? 'sem-tag',
        name: data['name'] as String? ?? 'BUCKTJRA',
        apkUrl: apk['browser_download_url'] as String,
        publishedAt: DateTime.tryParse(data['published_at'] as String? ?? ''),
      );
      status = 'Release \${latestRelease!.tagName} disponível';
      return latestRelease;
    } catch (exception) {
      error = exception.toString();
      status = 'Falha ao consultar release';
      return null;
    } finally {
      checking = false;
      notifyListeners();
    }
  }

  Future<String?> downloadAndInstall() async {
    final release = latestRelease ?? await checkForUpdate();
    if (release == null) return null;
    downloading = true;
    progress = 0;
    error = null;
    status = 'Preparando download...';
    notifyListeners();
    try {
      final directory = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final file = File('\${directory.path}/bucktjra-\${release.tagName}.apk');
      final client = http.Client();
      try {
        final response = await client.send(
          http.Request('GET', Uri.parse(release.apkUrl)),
        );
        if (response.statusCode != 200) {
          throw HttpException('Download respondeu HTTP \${response.statusCode}.');
        }
        final total = response.contentLength ?? 0;
        var received = 0;
        final sink = file.openWrite();
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) progress = received / total;
          status = total > 0
              ? 'Baixando \${(progress * 100).toStringAsFixed(0)}%'
              : 'Baixando \${(received / 1048576).toStringAsFixed(1)} MB';
          notifyListeners();
        }
        await sink.flush();
        await sink.close();
      } finally {
        client.close();
      }
      if (await file.length() == 0) {
        throw const FileSystemException('O APK baixado está vazio.');
      }
      status = 'Abrindo instalador Android...';
      notifyListeners();
      final result = await OpenFilex.open(file.path,
        type: 'application/vnd.android.package-archive');
      if (result.type != ResultType.done) {
        throw FileSystemException('Falha ao abrir instalador: \${result.message}');
      }
      status = 'Instalador aberto. Confirme no Android.';
      return file.path;
    } catch (exception) {
      error = exception.toString();
      status = 'Falha no download/instalação';
      return null;
    } finally {
      downloading = false;
      notifyListeners();
    }
  }
}
