# تطبيق العميل (Flutter): التشغيل

المتطلبات: Flutter 3.19+ (Dart 3.3+).

```
flutter create --org com.peony --project-name peony_customer peony_customer
```
انسخ فولدر `lib/` وملف `pubspec.yaml` من هنا فوق اللي اتعمل (استبدلهم)، وبعدين:
```
cd peony_customer
flutter pub get
flutter run
```

## أندرويد
في `android/app/src/main/AndroidManifest.xml` قبل `<application>`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
```
ولو السيرفر على http (تجربة بس): زوّد `android:usesCleartextTraffic="true"` في وسم `<application>`.

## الدخول
اكتب عنوان موقعك (مثال https://erp.example.com) ورقم تليفون المحل والباسورد.
الحساب بيتعمل من لوحة التحكم (العملاء > عميل جديد) أو من تطبيق المندوب عند إضافة عميل.

## بناء النسخة النهائية
```
flutter build apk --release
flutter build appbundle --release
```

## اللي فيه
- المنتجات بصورها وأسعارها وحجم الكرتونة، وبانر الرئيسية من لوحة التحكم.
- السلة وإرسال الطلب: بيروح تلقائي لمندوب منطقة المحل.
- طلباتي بحالتها (جديد، جاري التجهيز، تم التسليم، ملغي) وإعادة الطلب.
- حسابي: المديونية وحد الائتمان والفواتير بالتفاصيل والسدادات.
- الاسم واللون بييجوا من لوحة التحكم. آخر بيانات بتتخزن على الموبايل للعرض لو النت قطع (إرسال الطلب محتاج نت).

## الكاميرا والمعرض (تشخيص النبات)
- iOS: في `ios/Runner/Info.plist` زوّد:
```xml
<key>NSCameraUsageDescription</key><string>لتصوير النبات وتشخيص المشكلة</string>
<key>NSPhotoLibraryUsageDescription</key><string>لاختيار صورة النبات</string>
```
- أندرويد: مفيش صلاحيات إضافية مطلوبة (image_picker بيتعامل معاها).
- التشخيص والدعم الفني محتاجين إنترنت. التشخيص ممكن ياخد حتى دقيقة.
