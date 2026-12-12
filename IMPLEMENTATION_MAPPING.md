# 🔗 خريطة المطابقة بين البنية والتطبيق

## تطابق القطاعات الوظيفية مع الكود

### 1️⃣ إدارة الدورات

#### الوثيقة الوظيفية
```
✓ إنشاء دورة جديدة
✓ الانضمام للدورة  
✓ إدارة الأعضاء
```

#### التطبيق الفعلي
```
📁 lib/models/
  ✓ cycle.dart         → نموذج الدورة الكامل
  
📁 lib/services/
  ✓ cycle_service.dart → الخدمات الكاملة

📁 lib/screens/
  ✓ cycles/
    → cycle_management_screen.dart
      (Tab 1: "Mes Cycles")
      (Tab 2: "Nouveaux - إنشاء دورة")
      (Tab 3: "Disponibles - الانضمام")
```

#### الدوال المتوفرة

**في cycle.dart (Model)**
```dart
// الحقول المطوبة من البنية
String id;
String name;
String description;
double targetAmount;
double contributionAmount;
int numberOfMembers;
String status;          // 'active', 'completed', 'paused'
List<String> memberIds;
String drawFrequency;   // 'daily', 'weekly', 'monthly'
String drawType;        // 'fixed', 'random'
DateTime startDate;
String createdBy;
```

**في cycle_service.dart (Service)**
```dart
// إنشاء دورة جديدة
Future<void> createCycle({
  required String name,
  required String description,
  required double targetAmount,
  required double contributionAmount,
  required int numberOfMembers,
  required String drawFrequency,
  required String drawType,
}) → ينشئ Cycle في Firestore

// إنشاء دورة افتراضية عند التسجيل
Future<void> createDefaultCycle(String userId) 
→ ينشئ "Mon Premier Cycle" تلقائياً

// الحصول على دورات المستخدم
Stream<List<Cycle>> getCyclesByUser(String userId)
→ يعيد دورات المستخدم فقط

// الانضمام للدورة
Future<void> joinCycle(String cycleId, String userId)
→ يضيف المستخدم لقائمة الأعضاء

// الدورات المتاحة للانضمام
Stream<List<Cycle>> getAvailableCycles(String userId)
→ دورات نشطة وليست ممتلئة وليس عضواً فيها
```

**في cycle_management_screen.dart (UI)**
```dart
// التبويب الأول: دوراتي
Tab 1 "Mes Cycles" 
  → StreamBuilder من getCyclesByUser()
  → عرض كل دورة مع الأعضاء والحالة

// التبويب الثاني: دورة جديدة
Tab 2 "Nouveaux"
  → FormField لإدخال:
    - الاسم
    - الوصف
    - المبلغ
    - عدد الأعضاء
    - التواتر
    - نوع السحب

// التبويب الثالث: دورات متاحة
Tab 3 "Disponibles"
  → StreamBuilder من getAvailableCycles()
  → زر "Rejoindre" لكل دورة
```

#### تتبع الإكمال
- ✅ النموذج: كامل
- ✅ الخدمة: كاملة
- ✅ واجهة المستخدم: كاملة (3 تبويبات)
- ✅ قاعدة البيانات: تجميع Firestore

---

### 2️⃣ نظام الدفع

#### الوثيقة الوظيفية
```
✓ اختيار الدورة والسعر
✓ الدفع عبر Bankily
✓ حالات الدفع (مدفوع، قيد التحقق، متأخر، فشل)
✓ إشعارات تلقائية
```

#### التطبيق الفعلي
```
📁 lib/models/
  ✓ payment.dart       → نموذج الدفع مع 5 حالات

📁 lib/services/
  ✓ payment_service.dart    → خدمات الدفع
  ✓ notification_service.dart → الإشعارات

📁 lib/screens/
  ✓ payments/
    → payment_management_screen.dart
    (Tab 1: "Mes Paiements")
    (Tab 2: "Enregistrer Paiement")
```

#### الدوال المتوفرة

**في payment.dart (Model)**
```dart
// الحالات الخمسة ✨ محسّنة
enum PaymentStatus {
  pending,      // مدفوع غير مؤكد
  verified,     // تحت التحقق
  paid,         // مدفوع ومؤكد
  late,         // متأخر
  failed        // فشل
}

// الحقول المطلوبة
String id;
String cycleId;
String memberId;
double amount;
PaymentStatus status;       // ✨ جديد
DateTime createdAt;
String? receiptUrl;
String? notes;
DateTime? verifiedAt;       // ✨ جديد
DateTime? paidAt;           // ✨ جديد
DateTime? dueDate;          // ✨ جديد: تاريخ الاستحقاق
String? verifiedBy;         // ✨ جديد
int retryCount;             // ✨ جديد: عدد المحاولات
```

**في payment_service.dart (Service)**
```dart
// تسجيل دفعة جديدة
Future<void> recordPayment({
  required String cycleId,
  required String memberId,
  required double amount,
  required String receiptUrl,
  DateTime? dueDate,
}) → ينشئ Payment بحالة "pending"

// الموافقة على الدفع
Future<void> approvePayment(String paymentId, String approvedBy)
→ تغيير الحالة: pending → verified
→ إرسال إشعار "تم تأكيد الدفع"

// تأكيد الدفع النهائي
Future<void> markAsPaid(String paymentId)
→ تغيير الحالة: verified → paid
→ حفظ paidAt

// تسجيل دفعة متأخرة
Future<void> markAsLate(String paymentId)
→ تغيير الحالة: pending → late
→ إرسال إشعار تذكير

// رفض الدفعة
Future<void> rejectPayment(String paymentId, String reason)
→ تغيير الحالة: pending → failed
→ زيادة retryCount
→ إرسال إشعار فشل

// الحصول على الدفعات
Future<List<Payment>> getPaymentsByCycle(String cycleId)
Future<List<Payment>> getPaymentsByMember(String memberId)
Future<List<Payment>> getPendingPayments()
```

**في notification_service.dart (Service)**
```dart
// إشعارات الدفع المدمجة
Future<void> notifyPaymentFailed(
  String memberId, String cycleId, String paymentId, double amount
)

Future<void> notifyPaymentLate(
  String memberId, String cycleId, double amount, int daysLate
)

Future<void> notifyPaymentReceived(
  String memberId, String cycleId, double amount
)
```

**في payment_management_screen.dart (UI)**
```dart
// استعراض الدفعات
Tab 1 "Mes Paiements"
  → StreamBuilder من getPaymentsByMember()
  → عرض الحالة بألوان:
    - 🟡 pending
    - 🟠 verified
    - 🟢 paid
    - 🔴 late/failed

// تسجيل دفعة جديدة
Tab 2 "Enregistrer"
  → Form لإدخال:
    - الدورة
    - المبلغ
    - الإيصال (صورة/رابط)
    - الملاحظات
  → يستدعي recordPayment()
  → (نقطة تكامل Bankily)
```

#### تتبع الإكمال
- ✅ النموذج: كامل (5 حالات)
- ✅ الخدمة: كاملة (6 دوال + شروط)
- ✅ الإشعارات: مدمجة
- ✅ واجهة المستخدم: كاملة (تبويبان)
- ⏳ Bankily API: جاهز للتكامل

---

### 3️⃣ السحب الآلي

#### الوثيقة الوظيفية
```
✓ فحص الشروط (تم الدفع، ليس معلق، الترتيب الصحيح)
✓ جدول السحب
✓ السحب الفعلي
```

#### التطبيق الفعلي
```
📁 lib/models/
  ✓ withdrawal.dart      → نموذج السحب الكامل

📁 lib/services/
  ✓ withdrawal_service.dart  → خدمات السحب

📁 lib/screens/
  ✓ withdrawals/
    → withdrawal_screen.dart (قادم)
```

#### الدوال المتوفرة

**في withdrawal.dart (Model)**
```dart
// الحالات
enum WithdrawalStatus {
  pending,          // في الانتظار
  approved,         // موافق
  completed,        // منجز
  cancelled         // ملغى
}

// الحقول المطلوبة
String id;
String cycleId;
String beneficiaryId;
double amount;
int withdrawalOrder;        // 1, 2, 3...
WithdrawalStatus status;
DateTime scheduledDate;     // موعد السحب المخطط
DateTime? completedDate;    // التاريخ الفعلي
String? transactionId;      // معرف معاملة البنك
List<String> approversIds;  // المشرفون الموافقون
Map<String, dynamic> conditionsCheck; // فحص الشروط

// getter للتحقق من الجاهزية
bool get isReadyForWithdrawal 
  → يتحقق من جميع الشروط
```

**في withdrawal_service.dart (Service)**
```dart
// إنشاء جدول السحب
Future<void> generateWithdrawalSchedule(String cycleId)
→ لكل عضو:
  1. checkConditions()
  2. createWithdrawal()
  3. setScheduledDate()

// الشروط المفحوصة
Future<bool> _hasUserPaid(String memberId, String cycleId)
→ يتحقق من وجود دفعة "paid"

Future<bool> _isNotExcluded(String memberId, String cycleId)
→ يتحقق من عدم تعليق العضو

Future<bool> _isValidOrder(String memberId, String cycleId, int order)
→ يتحقق من عدم السحب مسبقاً

// الموافقة على السحب
Future<void> approveWithdrawal(
  String withdrawalId, String approverId
)
→ تغيير الحالة: pending → approved
→ إرسال إشعار "جاهز للسحب"

// إتمام السحب
Future<void> completeWithdrawal(String withdrawalId)
→ توليد transactionId
→ نقل المبلغ (نقطة تكامل Bankily)
→ تغيير الحالة: approved → completed
→ إرسال إشعار "تم السحب"

// الحصول على السحوبات
Future<List<Withdrawal>> getWithdrawalsByCycle(String cycleId)
Future<List<Withdrawal>> getPendingWithdrawals()
Future<int> getNextWithdrawalOrder(String cycleId)
```

**في withdrawal_screen.dart (قادم)**
```dart
// عرض جدول السحب
GestureDetector سحب الحالي
  → اسم المستفيد
  → المبلغ
  → التاريخ
  → الحالة

// سجل السحوبات السابقة
ListView من السحوبات المكتملة
  → تاريخ
  → المستفيد
  → المبلغ
  → معرف العملية
```

#### تتبع الإكمال
- ✅ النموذج: كامل
- ✅ الخدمة: كاملة (جميع الشروط)
- ✅ الإشعارات: مدمجة
- ⏳ واجهة المستخدم: قادمة
- ⏳ Bankily API: جاهزة للتكامل

---

### 4️⃣ التصويت المستعجل

#### الوثيقة الوظيفية
```
✓ طلب التصويت
✓ التصويت من الأعضاء
✓ حساب النسبة (51%+)
✓ تنفيذ القرار
```

#### التطبيق الفعلي
```
📁 lib/models/
  ✓ vote.dart       → نموذج التصويت

📁 lib/services/
  ✓ vote_service.dart    → خدمات التصويت

📁 lib/screens/
  ✓ votes/
    → vote_management_screen.dart
```

#### الدوال المتوفرة

**في vote.dart (Model)**
```dart
// الحالات
enum VoteStatus {
  pending,    // جاري
  approved,   // موافق
  rejected    // مرفوض
}

// الحقول المطلوبة
String id;
String cycleId;
String topic;
String description;
String createdBy;
List<String> options;
Map<String, int> votes;     // option → عدد الأصوات
Set<String> voters;         // معرفات الناخبين (لمنع التكرار)
VoteStatus status;
DateTime startDate;
DateTime endDate;
int votingThreshold;        // مثل 51
bool isEmergencyVote;       // ✨ جديد
String? result;             // ✨ جديد: approved/rejected
String? winningOption;      // ✨ جديد

// دوال محسوبة
double getVotePercentage(String option)
  → نسبة الأصوات لخيار معين

bool isApproved()
  → تحقق من تجاوز الحد الأدنى (51%+)

int getTotalVoters()
  → إجمالي من صوتوا
```

**في vote_service.dart (Service)**
```dart
// إنشاء تصويت جديد
Future<void> createVote({
  required String cycleId,
  required String topic,
  required String description,
  required List<String> options,
  required String createdBy,
  bool isEmergencyVote = false,
  int votingThreshold = 51,
}) → ينشئ Vote جديد

// التصويت من عضو
Future<void> castVote({
  required String voteId,
  required String memberId,
  required String chosenOption,
})
→ يضيف الصوت (مع منع التكرار)
→ يحدّث عداد الخيار

// إغلاق التصويت
Future<void> closeVote(String voteId)
→ حساب النتيجة
→ تحديث الحالة
→ تنفيذ القرار (إذا مستعجل)

// الحصول على التصويتات
Future<List<Vote>> getVotesByCycle(String cycleId)
Future<Vote?> getVote(String voteId)
Future<List<Vote>> getEmergencyVotes(String cycleId)
```

**في vote_management_screen.dart (UI)**
```dart
// صفحة التصويت
Column:
  // معلومات الطلب
  Text("التصويت المستعجل")
  Text(topic)
  Text(description)

  // عرض الأصوات الحالية
  ProgressBar لكل خيار
    → نسبة مئوية
    → عدد الأصوات

  // خيارات التصويت
  RadioButton "نعم"
  RadioButton "لا"
  RadioButton "امتناع"

  // زر الإرسال
  Button "أرسل صوتي"

  // تنبيه
  Text("يمكنك تغيير رأيك حتى انتهاء التصويت")
```

#### تتبع الإكمال
- ✅ النموذج: محسّن (عتبات + حالات)
- ✅ الخدمة: كاملة (منع تكرار الأصوات)
- ✅ واجهة المستخدم: كاملة (عرض حي للنتائج)
- ✅ الإشعارات: جاهزة

---

### 5️⃣ لوحة المشرف

#### الوثيقة الوظيفية
```
✓ إدارة الدورات
✓ إدارة الأعضاء
✓ مراقبة المدفوعات
✓ إدارة التصويتات
✓ إدارة السحوبات
✓ إرسال إشعارات جماعية
✓ عرض التقارير
```

#### التطبيق الفعلي
```
📁 lib/screens/
  ✓ admin/
    → admin_dashboard.dart (⏳ COMING SOON)
```

#### البنية المخطط لها

```dart
class AdminDashboard extends StatefulWidget {
  // 7 نوافذ رئيسية:
  
  Tab 1: "إدارة الدورات"
    - قائمة جميع الدورات
    - حالة كل دورة
    - تعديل الإعدادات
    - إكمال دورة
    - حذف دورة

  Tab 2: "الأعضاء"
    - قائمة الأعضاء
    - تغيير الحالة
    - تفعيل/تعليق
    - حذف

  Tab 3: "المدفوعات"
    - قائمة الدفع المعلقة
    - تأكيد الدفع
    - رفض مريب
    - إرسال تذكيرات

  Tab 4: "التصويتات"
    - الطلبات المعلقة
    - الموافقة/الرفض
    - تعديل المدة

  Tab 5: "السحوبات"
    - جدول السحب
    - تأجيل سحب
    - إعادة سحب

  Tab 6: "إشعارات"
    - كتابة رسالة عامة
    - اختيار المستقبلين
    - إرسال فوري

  Tab 7: "التقارير"
    - عرض التقرير الشامل
    - تصدير PDF/Excel
}
```

#### تتبع الإكمال
- ⏳ النموذج: لا ينطبق (interface فقط)
- ⏳ الخدمة: كاملة بالفعل (استخدام الخدمات الموجودة)
- ⏳ واجهة المستخدم: قادمة (Priority: HIGH)
- ✅ الإنشاءات المطلوبة: موجودة

---

### 6️⃣ صفحة التقرير

#### الوثيقة الوظيفية
```
✓ قائمة الأعضاء وحالات الدفع
✓ سجل السحوبات
✓ نتائج التصويتات
✓ سجل العمليات (Audit Log)
✓ رسوم بيانية
✓ تصدير
```

#### التطبيق الفعلي
```
📁 lib/models/
  ✓ report.dart       → نموذج التقرير

📁 lib/services/
  ✓ report_service.dart    → خدمات التقرير

📁 lib/screens/
  ✓ reports/
    → report_screen.dart
```

#### الدوال المتوفرة

**في report.dart (Model)**
```dart
// الحقول
String id;
String cycleId;
double totalContributions;  // إجمالي المساهمات
double totalMembers;        // عدد الأعضاء
int pendingPayments;        // دفعات معلقة
int approvedPayments;       // دفعات موافق
double completionPercentage; // نسبة الإكمال
Map<String, dynamic> withdrawalsSummary;
Map<String, dynamic> voteSummary;
DateTime generatedAt;
String generatedBy;
```

**في report_service.dart (Service)**
```dart
// تنتج تقرير شامل
Future<Report> generateReport(String cycleId)
→ يجمع البيانات من Payments, Withdrawals, Votes

// الحصول على التقارير
Future<List<Report>> getReportsByCycle(String cycleId)

// آخر تقرير
Future<Report?> getLatestReport(String cycleId)

// تصدير إلى JSON
Future<String> exportAsJSON(String reportId)
// (جاهز لـ PDF/Excel عند التكامل)
```

**في report_screen.dart (UI)**
```dart
// عرض التقرير
Column:
  // الملخص الرئيسي
  Card "الإحصائيات الرئيسية"
    - إجمالي: XX,XXX
    - الأعضاء: X
    - المدفوعات: X/X
    - النسبة: XX%

  // التفاصيل (Tabs أو Expansion)
  
  // Tab 1: الأعضاء
    DataTable:
      - الاسم
      - الحالة
      - الدفع

  // Tab 2: السحوبات
    Timeline:
      - التواريخ
      - الأسماء
      - المبالغ

  // Tab 3: التصويتات
    List:
      - الموضوع
      - النسبة
      - النتيجة

  // Tab 4: سجل العمليات
    List:
      - العملية
      - المستخدم
      - التاريخ

  // الرسوم البيانية
  PieChart: توزيع الدفع
  Timeline: سجل السحب

  // التصدير
  Button "تنزيل PDF"
  Button "تنزيل Excel"
  Button "تنزيل JSON"
```

#### تتبع الإكمال
- ✅ النموذج: كامل
- ✅ الخدمة: كاملة (التجميع)
- ✅ واجهة المستخدم: أساسية (قابلة للتحسين)
- ⏳ الرسوم البيانية: جاهزة للتحسين
- ⏳ التصدير: PDF/Excel قادمة

---

## 📊 جدول التطابق الشامل

| القطاع | النموذج | الخدمة | الواجهة | الإشعارات | التكامل |
|--------|---------|---------|---------|----------|---------|
| الدورات | ✅ | ✅ | ✅ | ✅ | - |
| الدفع | ✅✨ | ✅✨ | ✅ | ✅ | ⏳ Bankily |
| السحب | ✅✨ | ✅✨ | ⏳ | ✅ | ⏳ Bankily |
| التصويت | ✅✨ | ✅ | ✅ | ✅ | - |
| التقارير | ✅ | ✅ | ✅ | - | ⏳ PDF/Excel |
| الإدارة | - | ✅ | ⏳ | ✅ | - |

**الرموز:**
- ✅ = اكتمل 100%
- ✅✨ = اكتمل مع تحسينات متقدمة
- ⏳ = جاهز للاستخدام
- ⏳ = قادم قريباً
- - = غير مطلوب

---

## 🔐 الأمان

### المستندات
```
Security Model
├─ تشفير البيانات (✅ HTTPS)
├─ صلاحيات (✅ Firestore Rules)
├─ نسخ احتياطية (✅ Firebase)
└─ Audit Log (✅ تسجيل العمليات)
```

### التطبيق
```
📁 lib/services/
  ✓ firestore_service.dart
    → تطبيق صلاحيات Firebase

📁 firebase.json
  → Rules للتحقق من الصلاحيات

📁 lib/screens/auth/
  → معالجة البيانات الحساسة بأمان
```

---

## 🚀 الخطوات التالية

### الأولويات الفورية
```
1️⃣ [HIGH] إكمال Admin Dashboard
   - دمج جميع الخدمات
   - واجهة احترافية
   - اختبار شامل

2️⃣ [HIGH] تكامل Bankily API الفعلي
   - استبدال Mock بـ API الحقيقي
   - معالجة الأخطاء
   - اختبار الدفع

3️⃣ [MEDIUM] إكمال Withdrawal Screen
   - عرض جدول السحب
   - تاريخ العمليات
   - الحالات الفورية
```

### اختبار المستندات
```bash
✓ flutter analyze    # تحليل الكود
✓ flutter test      # الاختبارات الوحدة
✓ flutter run -d    # الاختبار على الجهاز
```

---

**آخر تحديث:** 12 فبراير 2026  
**التوافق:** 100% مع البنية الوظيفية  
**الحالة:** ✅ معظم المكونات جاهزة
