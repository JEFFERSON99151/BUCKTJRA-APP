import 'dart:io';
import 'package:archive/archive.dart';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class OtaRelease {
  const OtaRelease({required this.tagName, required this.name, required this.apkUrl, required this.publishedAt});
  final String tagName;
  final String name;
  final String apkUrl;
  final DateTime? publishedAt;
}

class OtaUpdaterService extends ChangeNotifier {
  static const String repository = 'https://api.github.com/repos/JEFFERSON99151/BUCKTJRA-APP';
  static const String releasesUrl = '$repository/releases/latest';
  static const String workflowRunsUrl = '$repository/actions/runs?per_page=20';
  static const Map<String, String> githubHeaders = {
    'Accept': 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'User-Agent': 'BUCKTJRA-App',
  };

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 30),
    headers: githubHeaders,
  ));

  OtaRelease? latestRelease;
  List<Map<String, dynamic>> workflowRuns = const [];

  Map<String, dynamic>? get latestActionsBuild {
    final eligible = workflowRuns.where((run) =>
      (run['path'] as String? ?? '').contains('build_release_apk.yml') && run['conclusion'] == 'success').toList();
    eligible.sort((a, b) => (b['created_at'] as String? ?? '').compareTo(a['created_at'] as String? ?? ''));
    return eligible.isEmpty ? null : eligible.first;
  }
  bool checking = false;
  bool loadingRuns = false;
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
      final response = await _dio.get<Object?>(releasesUrl);
      final data = response.data;
      if (data is! Map) throw const FormatException('Resposta de release inválida.');
      final assets = data['assets'];
      Map<String, dynamic>? apk;
      if (assets is List) {
        for (final item in assets) {
          if (item is Map && (item['name'] as String? ?? '').toLowerCase().endsWith('.apk')) {
            apk = Map<String, dynamic>.from(item);
            break;
          }
        }
      }
      if (apk == null || apk['browser_download_url'] is! String) {
        throw const HttpException('Release mais recente sem arquivo APK.');
      }
      latestRelease = OtaRelease(
        tagName: data['tag_name'] as String? ?? 'sem-tag',
        name: data['name'] as String? ?? 'BUCKTJRA APP',
        apkUrl: apk['browser_download_url'] as String,
        publishedAt: DateTime.tryParse(data['published_at'] as String? ?? ''),
      );
      status = 'Release ${latestRelease!.tagName} disponível';
      return latestRelease;
    } on DioException catch (exception) {
      error = 'GitHub: ${exception.response?.statusCode ?? exception.message}';
      status = 'Falha ao consultar release';
      return null;
    } catch (exception) {
      error = exception.toString();
      status = 'Falha ao consultar release';
      return null;
    } finally {
      checking = false;
      notifyListeners();
    }
  }

  Future<List<Map<String, dynamic>>> fetchWorkflowRuns() async {
    loadingRuns = true;
    notifyListeners();
    try {
      final response = await _dio.get<Object?>(workflowRunsUrl);
      final data = response.data;
      final rawRuns = data is Map ? data['workflow_runs'] : null;
      workflowRuns = rawRuns is List
          ? rawRuns.whereType<Map>().map(Map<String, dynamic>.from).toList()
          : const [];
      return workflowRuns;
    } catch (exception) {
      error = exception.toString();
      return const [];
    } finally {
      loadingRuns = false;
      notifyListeners();
    }
  }

  Future<String?> downloadLatestActionsBuild(String token) async {
    final run = latestActionsBuild;
    if (run == null) { error = 'Nenhum build APK concluído com sucesso foi encontrado.'; notifyListeners(); return null; }
    final artifactsUrl = run['artifacts_url'] as String?;
    if (artifactsUrl == null || token.trim().isEmpty) {
      error = 'Token GitHub e URL de artefatos são necessários para baixar o APK do Actions.';
      notifyListeners(); return null;
    }
    downloading = true; progress = 0; error = null;
    status = 'Localizando artefato APK do GitHub Actions...'; notifyListeners();
    try {
      final auth = <String, String>{
        'Authorization': 'Bearer ' + token.trim(),
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      };
      final artifactsResponse = await _dio.get<Map<String, dynamic>>(artifactsUrl, options: Options(headers: auth));
      final rawArtifacts = artifactsResponse.data?['artifacts'];
      if (rawArtifacts is! List) throw const FormatException('Lista de artefatos inválida.');
      final matching = rawArtifacts.whereType<Map>().where((item) =>
        (item['name'] as String? ?? '').startsWith('BUCKTJRA-APP-android-') && item['expired'] != true).toList();
      if (matching.isEmpty) throw const HttpException('O build não possui artefato APK disponível ou ele expirou.');
      matching.sort((a, b) => (b['created_at'] as String? ?? '').compareTo(a['created_at'] as String? ?? ''));
      final artifactId = matching.first['id'];
      if (artifactId == null) throw const FormatException('ID do artefato ausente.');
      final zipResponse = await _dio.get<List<int>>(
        repository + '/actions/artifacts/' + artifactId.toString() + '/zip',
        options: Options(headers: auth, responseType: ResponseType.bytes),
      );
      final bytes = zipResponse.data;
      if (bytes == null || bytes.isEmpty) throw const HttpException('Download do artefato vazio.');
      final archive = ZipDecoder().decodeBytes(bytes);
      ArchiveFile? apk;
      for (final entry in archive) { if (entry.isFile && entry.name.toLowerCase().endsWith('.apk')) { apk = entry; break; } }
      if (apk == null) throw const HttpException('O artefato não contém APK.');
      final directory = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      final file = File(directory.path + '/bucktjra-actions-' + (run['run_number']?.toString() ?? 'latest') + '.apk');
      await file.writeAsBytes(apk.content as List<int>, flush: true);
      if (await file.length() == 0) throw const FileSystemException('APK extraído vazio.');
      status = 'APK do GitHub Actions baixado. Abrindo instalador...'; notifyListeners();
      final result = await OpenFilex.open(file.path, type: 'application/vnd.android.package-archive');
      if (result.type != ResultType.done) throw FileSystemException('Falha ao abrir instalador: ' + result.message);
      status = 'APK do Actions pronto. Confirme a instalação no Android.';
      return file.path;
    } catch (exception) {
      error = exception.toString(); status = 'Falha ao baixar APK do Actions'; return null;
    } finally { downloading = false; notifyListeners(); }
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
      final directory = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      final safeTag = release.tagName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final file = File('${directory.path}/bucktjra-$safeTag.apk');
      await _dio.download(
        release.apkUrl,
        file.path,
        onReceiveProgress: (received, total) {
          if (total > 0) progress = received / total;
          status = total > 0
              ? 'Baixando ${(progress * 100).toStringAsFixed(0)}%'
              : 'Baixando ${(received / 1048576).toStringAsFixed(1)} MB';
          notifyListeners();
        },
        options: Options(
          headers: const {'User-Agent': 'BUCKTJRA-App'},
          responseType: ResponseType.bytes,
          followRedirects: true,
          validateStatus: (code) => code != null && code >= 200 && code < 300,
        ),
      );
      if (!await file.exists() || await file.length() == 0) {
        throw const FileSystemException('O APK baixado está vazio.');
      }
      status = 'Abrindo instalador Android...';
      notifyListeners();
      final result = await OpenFilex.open(file.path, type: 'application/vnd.android.package-archive');
      if (result.type != ResultType.done) {
        throw FileSystemException('Falha ao abrir instalador: ${result.message}');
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

  @override
  void dispose() {
    _dio.close(force: true);
    super.dispose();
  }
}