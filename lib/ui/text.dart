import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import '../core/state.dart';

/// بديل Text بيدعم تعديل النصوص من لوحة التحكم من غير ما نغيّر الكود.
/// بيحافظ على const وعلى نفس واجهة Text الأصلية.
String tr(String s) => app.t(s);

class Text extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final TextDirection? textDirection;
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.softWrap, this.textDirection});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) => m.Text(app.t(data), style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, softWrap: softWrap, textDirection: textDirection),
      );
}
