import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart' hide Text;
import 'package:image_picker/image_picker.dart';
import 'text.dart';
import '../core/state.dart';
import '../core/util.dart';
import 'common.dart';

class ServicesTab extends StatelessWidget {
  const ServicesTab({super.key});

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.only(top: 8, bottom: 24), children: [
        Card(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: ListTile(
            leading: Badge(isLabelVisible: app.supportUnread > 0, label: Text('${app.supportUnread}'), child: const Icon(Icons.support_agent, size: 32)),
            title: const Text('الدعم الفني', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('كلّم فريق الدعم واسأل عن طلباتك وحسابك'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())).then((_) => app.refresh()),
          ),
        ),
        Card(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: ListTile(
            leading: const Icon(Icons.biotech, size: 32),
            title: const Text('تشخيص أمراض النبات بالذكاء الاصطناعي', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('صوّر الورقة أو الثمرة واعرف المشكلة والعلاج المقترح'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DiagnoseScreen())),
          ),
        ),
      ]);
}

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final List<J> msgs = [];
  int last = 0;
  Timer? timer;
  final ctl = TextEditingController();
  final scroll = ScrollController();
  bool sending = false, loaded = false;

  @override
  void initState() {
    super.initState();
    _poll();
    timer = Timer.periodic(const Duration(seconds: 8), (_) => _poll());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final r = await app.supportFetch(after: last);
      final list = (r['messages'] as List).map((e) => J.from(e as Map)).toList();
      if (!mounted) return;
      setState(() => loaded = true);
      if (list.isNotEmpty) {
        setState(() => msgs.addAll(list));
        last = list.last['id'] as int;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
        });
      }
    } catch (_) {
      // مفيش نت: هنحاول تاني في الدورة الجاية
    }
  }

  Future<void> _send() async {
    final t = ctl.text.trim();
    if (t.isEmpty || sending) return;
    setState(() => sending = true);
    final ok = await guard(context, () => app.supportSend(t));
    if (!mounted) return;
    setState(() => sending = false);
    if (ok) {
      ctl.clear();
      await _poll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final header = '${app.settings['ui.image.support_header'] ?? ''}';
    return Scaffold(
      appBar: AppBar(title: const Text('الدعم الفني')),
      body: Column(children: [
        if (header.isNotEmpty) imageFrom(header, height: 90),
        Expanded(
          child: !loaded
              ? const Center(child: CircularProgressIndicator())
              : msgs.isEmpty
                  ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('اكتب سؤالك وفريق الدعم هيرد عليك هنا.', textAlign: TextAlign.center)))
                  : ListView.builder(
                      controller: scroll,
                      padding: const EdgeInsets.all(12),
                      itemCount: msgs.length,
                      itemBuilder: (_, i) {
                        final m = msgs[i], mine = m['sender_kind'] == 'customer';
                        return Align(
                          alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .78),
                            decoration: BoxDecoration(color: mine ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(14)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              SelectableText('${m['body']}'),
                              const SizedBox(height: 2),
                              Text('${mine ? 'انت' : 'الدعم'} · ${hhmm('${m['created_at']}')}', style: const TextStyle(fontSize: 10)),
                            ]),
                          ),
                        );
                      },
                    ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Row(children: [
              Expanded(child: TextField(controller: ctl, minLines: 1, maxLines: 4, decoration: InputDecoration(hintText: tr('اكتب رسالتك...'), border: const OutlineInputBorder(), isDense: true), onSubmitted: (_) => _send())),
              const SizedBox(width: 6),
              IconButton.filled(onPressed: sending ? null : _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class DiagnoseScreen extends StatefulWidget {
  const DiagnoseScreen({super.key});
  @override
  State<DiagnoseScreen> createState() => _DiagnoseScreenState();
}

class _DiagnoseScreenState extends State<DiagnoseScreen> {
  final crop = TextEditingController(), notes = TextEditingController();
  List<int>? bytes;
  String mime = 'image/jpeg';
  bool busy = false;
  String? result;
  List<J> history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final h = await app.diagnoses();
      if (mounted) setState(() => history = h);
    } catch (_) {}
  }

  Future<void> _pick(ImageSource s) async {
    final x = await ImagePicker().pickImage(source: s, maxWidth: 1280, maxHeight: 1280, imageQuality: 80);
    if (x == null) return;
    final b = await x.readAsBytes();
    setState(() {
      bytes = b;
      mime = x.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      result = null;
    });
  }

  Future<void> _run() async {
    if (bytes == null) {
      snack(context, 'صوّر النبات أو اختار صورة الأول', bad: true);
      return;
    }
    setState(() => busy = true);
    final ok = await guard(context, () async {
      final r = await app.diagnose('data:$mime;base64,${base64Encode(bytes!)}', crop.text, notes.text);
      if (mounted) setState(() => result = '${r['text']}');
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (ok) _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    final header = '${app.settings['ui.image.diagnose_header'] ?? ''}';
    return Scaffold(
      appBar: AppBar(title: const Text('تشخيص أمراض النبات')),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        if (header.isNotEmpty) imageFrom(header, height: 110),
        const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('صوّر الجزء المصاب بوضوح وفي إضاءة كويسة (ورقة، ثمرة، ساق). التشخيص بالذكاء الاصطناعي استرشادي ومش بديل عن مهندس زراعي.', style: TextStyle(fontSize: 13))),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: FilledButton.tonalIcon(onPressed: () => _pick(ImageSource.camera), icon: const Icon(Icons.photo_camera), label: const Text('تصوير'))),
            const SizedBox(width: 8),
            Expanded(child: FilledButton.tonalIcon(onPressed: () => _pick(ImageSource.gallery), icon: const Icon(Icons.photo_library), label: const Text('من المعرض'))),
          ]),
        ),
        if (bytes != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(Uint8List.fromList(bytes!), height: 220, width: double.infinity, fit: BoxFit.cover))),
        Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 0), child: TextField(controller: crop, decoration: InputDecoration(labelText: tr('المحصول (اختياري)'), hintText: tr('طماطم، قمح، برتقال...'), border: const OutlineInputBorder()))),
        Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 0), child: TextField(controller: notes, maxLines: 3, decoration: InputDecoration(labelText: tr('ملاحظاتك (من إمتى ظهرت المشكلة؟ بتروي إزاي؟)'), border: const OutlineInputBorder()))),
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(onPressed: busy ? null : _run, icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.biotech), label: Padding(padding: const EdgeInsets.all(10), child: Text(busy ? 'جاري التحليل... (ممكن ياخد دقيقة)' : 'حلّل الصورة'))),
        ),
        if (result != null) Section('نتيجة التشخيص', SelectableText(result!)),
        if (history.isNotEmpty) ...[
          const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('تشخيصاتك السابقة', style: TextStyle(fontWeight: FontWeight.w700))),
          for (final h in history) Card(margin: const EdgeInsets.fromLTRB(12, 4, 12, 4), child: ExpansionTile(title: Text('${h['crop'] ?? 'تشخيص'} · ${dateTime('${h['created_at']}')}'), children: [Padding(padding: const EdgeInsets.all(12), child: SelectableText('${h['result']}'))])),
        ],
      ]),
    );
  }
}
