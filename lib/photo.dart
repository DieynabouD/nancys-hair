import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'models.dart';
import 'painter.dart';
import 'theme.dart';

/// Renders the client's new look as a cute photo card (PNG bytes).
Future<Uint8List> makePhoto(ClientLook look) async {
  const scale = 3.0;
  final recorder = ui.PictureRecorder();
  final c = Canvas(recorder);
  c.scale(scale);
  const area = Rect.fromLTWH(0, 0, 400, 520);
  c.clipRect(area);
  c.drawRect(area, shaderP(lin([const RGB.hex(0xFFD6E8).color, const RGB.hex(0xD9CCFF).color], Offset.zero, const Offset(0, 520))));
  for (var i = 0; i < 16; i++) {
    Painter.drawTwinkle(c, Offset(((i * 73 + 20) % 400).toDouble(), ((i * 131) % 300 + 16).toDouble()), 5.0 + (i * 7) % 10);
  }
  Painter.draw(c, look, fx: FX(mood: Mood.happy, now: 0));
  Painter.drawAccessories(c, look.accessories);
  final title = TextPainter(
    text: TextSpan(
      text: "Nancy's Hair",
      style: bubbly(28, color: Colors.white).copyWith(shadows: [Shadow(color: Palette.bubblegum.color, offset: const Offset(2, 3))]),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  title.paint(c, Offset((400 - title.width) / 2, 520 - title.height - 14));
  final image = await recorder.endRecording().toImage((400 * scale).round(), (520 * scale).round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

/// Opens the share sheet so the photo can be saved to Photos or sent.
Future<void> sharePhoto(Uint8List png, String name, Rect origin) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/${name.toLowerCase()}_new_look.png');
  await file.writeAsBytes(png);
  await SharePlus.instance.share(ShareParams(
    files: [XFile(file.path, mimeType: 'image/png')],
    title: "$name at Nancy's Hair",
    sharePositionOrigin: origin,
  ));
}
