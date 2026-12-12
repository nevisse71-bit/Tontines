# Tontines

تطبيق Flutter لإدارة جمعيات الادخار الدورية (التونتاين): دورات ادخار، مدفوعات، سحب عادل، تصويت، وتقارير. البيانات تُحفظ في Firebase (Auth + Firestore).

## المتطلبات

- Flutter 3.9.2 أو أحدث (Dart 3.9.2)
- حساب Firebase ومشروع `tontines-12bf9`
- Android Studio أو Xcode حسب المنصة الهدف

## التثبيت

```bash
git clone <repository-url>
cd Tontines
flutter pub get
```

## الإعداد

إعداد Firebase موجود في `lib/firebase_options.dart` و `android/app/google-services.json`. لتجديده:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

## التشغيل

```bash
flutter run                     # الجهاز أو المحاكي المتصل
flutter run -d chrome           # الويب
```

## الفحوصات

```bash
flutter analyze
flutter test
```

## متغيرات البيئة

التطبيق لا يقرأ أي متغيرات بيئة الآن. إعداد Firebase مضمّن في الملفات أعلاه. القالب `.env.example` يعرض الأسماء المتوقعة إذا نقلت الإعداد إلى ملف `.env` لاحقاً. لا ترفع ملف `.env` الحقيقي.

مفاتيح Firebase في `firebase_options.dart` معرّفات عامة لتطبيقك، وليست كلمات سر. الأمان يعتمد على قواعد Firestore في وحدة تحكم Firebase، لا على إخفاء هذه المفاتيح.

## بنية المشروع

```
lib/
├── main.dart          # نقطة الدخول
├── config/            # الثيم
├── models/            # النماذج (دورة، عضو، دفعة، سحب، تصويت، إشعار، تقرير)
├── services/          # Firebase Auth و Firestore والخدمات
├── screens/           # الشاشات
└── widgets/           # مكونات مشتركة
```

## الرخصة

[MIT](LICENSE)
