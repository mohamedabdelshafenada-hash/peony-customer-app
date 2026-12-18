# Peony Customer App

تطبيق عملاء Flutter مبني بطبقة واجهة عربية وبيانات من لوحة تحكم Peony.

## التشغيل

```bash
flutter pub get
flutter run
```

## بناء APK

```bash
flutter pub get
flutter build apk --release
```

ملف النسخة الناتج:

```text
build/app/outputs/flutter-apk/app-release.apk
```

لبناء Android App Bundle للنشر:

```bash
flutter build appbundle --release
```