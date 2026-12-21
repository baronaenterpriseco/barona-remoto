// Barona Remoto: vistas previas de los equipos (una imagen pequena por equipo, solo en este equipo).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../common.dart';
import '../consts.dart';
import '../models/model.dart';
import '../models/platform_model.dart';

class BaronaPreview {
  static String? _dir;
  static final Map<String, (int, Uint8List)> _cache = {};

  static Future<void> init() async {
    if (_dir != null || kIsWeb) return;
    try {
      final base = await getApplicationSupportDirectory();
      final d = Directory('${base.path}${Platform.pathSeparator}previews');
      if (!d.existsSync()) d.createSync(recursive: true);
      _dir = d.path;
    } catch (e) {
      debugPrint('BaronaPreview init: $e');
    }
  }

  static String _name(String peerId) =>
      peerId.replaceAll(RegExp(r'[^0-9A-Za-z_-]'), '_');

  static Uint8List? bytes(String peerId) {
    final dir = _dir;
    if (dir == null) return null;
    try {
      final f = File('$dir${Platform.pathSeparator}${_name(peerId)}.png');
      if (!f.existsSync()) return null;
      final mtime = f.lastModifiedSync().millisecondsSinceEpoch;
      final hit = _cache[peerId];
      if (hit != null && hit.$1 == mtime) return hit.$2;
      final data = f.readAsBytesSync();
      _cache[peerId] = (mtime, data);
      return data;
    } catch (_) {
      return null;
    }
  }

  /// Pide una captura al equipo remoto poco despues de ver la primera imagen.
  static void schedule(FFI ffi) {
    if (kIsWeb) return;
    final sessionId = ffi.sessionId;
    Future.delayed(const Duration(seconds: 6), () {
      try {
        if (ffi.closed) return;
        final supported = bind.sessionGetCommonSync(
            sessionId: sessionId, key: 'is_screenshot_supported', param: '');
        final display = ffi.ffiModel.pi.currentDisplay;
        if (supported != 'true' || display < 0 || display == kAllDisplayValue) {
          return;
        }
        if (ffi.ffiModel.timerScreenshot != null) return;
        ffi.ffiModel.baronaPreviewPending = true;
        bind.sessionTakeScreenshot(sessionId: sessionId, display: display);
      } catch (e) {
        debugPrint('BaronaPreview schedule: $e');
      }
    });
  }

  /// Guarda la captura recibida como vista previa reducida (480 px de ancho).
  static Future<void> save(SessionID sessionId, String peerId) async {
    await init();
    final dir = _dir;
    if (dir == null) {
      bind.sessionHandleScreenshot(sessionId: sessionId, action: '2');
      return;
    }
    final sep = Platform.pathSeparator;
    final full = '$dir$sep${_name(peerId)}.full.png';
    try {
      final res = await bind.sessionHandleScreenshot(
          sessionId: sessionId, action: '0:$full');
      if (res.isNotEmpty) return;
      final f = File(full);
      if (!f.existsSync()) return;
      final codec =
          await ui.instantiateImageCodec(await f.readAsBytes(), targetWidth: 480);
      final frame = await codec.getNextFrame();
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      if (png != null) {
        await File('$dir$sep${_name(peerId)}.png')
            .writeAsBytes(png.buffer.asUint8List(), flush: true);
      }
    } catch (e) {
      debugPrint('BaronaPreview save: $e');
    } finally {
      try {
        final f = File(full);
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
  }
}
