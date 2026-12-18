import 'package:flutter/material.dart' hide Text;
import 'ui/text.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/state.dart';
import 'core/util.dart';
import 'ui/common.dart';
import 'ui/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.init();
  runApp(const PeonyCustomerApp());
}

class PeonyCustomerApp extends StatelessWidget {
  const PeonyCustomerApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          // اللون والاسم بييجوا من إعدادات لوحة التحكم
          final seed = hexColor(app.settings['theme.primary']) ?? const Color(0xFF7ED321);
          return MaterialApp(
            title: app.brandName,
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
            theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: seed)),
            darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark)),
            home: !app.ready
                ? const Scaffold(body: Center(child: CircularProgressIndicator()))
                : app.loggedIn
                    ? const HomeScreen()
                    : const LoginScreen(),
          );
        },
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final url = TextEditingController(text: app.baseUrl);
  final phone = TextEditingController();
  final pass = TextEditingController();
  bool busy = false;

  Future<void> _go() async {
    setState(() => busy = true);
    await guard(context, () => app.login(url.text, phone.text, pass.text));
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  brandMark(context),
                  const SizedBox(height: 8),
                  Text(app.brandName, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                  Text('${app.settings['brand.tagline'] ?? 'تطبيق العملاء'}', textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  TextField(controller: url, keyboardType: TextInputType.url, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('عنوان السيرفر'), hintText: tr('https://erp.example.com'), border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: tr('رقم التليفون'), border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: pass, obscureText: true, decoration: InputDecoration(labelText: tr('الباسورد'), border: OutlineInputBorder()), onSubmitted: (_) => _go()),
                  const SizedBox(height: 8),
                  const Text('اليوزر والباسورد بتاخدهم من الشركة أو من المندوب.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: busy ? null : _go, child: Padding(padding: const EdgeInsets.all(12), child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('دخول'))),
                ]),
              ),
            ),
          ),
        ),
      );
}
