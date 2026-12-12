# 📱 Tontines - دليل البنية المعمارية والتحسينات

## 🎯 نظرة عامة

تطبيق Tontines هو نظام إدارة متقدم للتجمعات الادخارية (Rotating Savings and Credit Associations) يوفر:
- ✅ إدارة الدورات (Cycles) مع الانضمام والإنشاء
- ✅ نظام دفع متقدم مع حالات متعددة
- ✅ سحب آلي عادل مع قاعدة بيانات
- ✅ تصويت ديمقراطي بنسبة 51%+
- ✅ نظام إشعارات شامل
- ✅ تقارير تفصيلية مع رسوم بيانية

---

## 📊 هيكل النماذج (Models)

### 1. **Member Model**
```dart
- id: String (Firebase Auth UID)
- email: String
- displayName: String
- profileUrl: String?
- createdAt: DateTime
- cycles: List<String> (معرفات الدورات)
```

### 2. **Cycle Model** ✨
```dart
- id: String
- name: String
- description: String
- targetAmount: int (الهدف المالي)
- contributionAmount: int (حصة العضو الواحد)
- numberOfMembers: int (الحد الأقصى)
- startDate: DateTime
- status: String ('active', 'paused', 'completed')
- memberIds: List<String>
- createdBy: String (معرف المنشئ)
- createdAt: DateTime
```

### 3. **Payment Model** 🆕 (محدّث)
```dart
- id: String
- cycleId: String
- memberId: String
- amount: int
- status: String (NEW: 'pending', 'verified', 'paid', 'late', 'failed')
  • pending: في انتظار التحويل
  • verified: قيد التحقق من قبل المشرف
  • paid: تم التحويل بنجاح
  • late: تأخر الدفع
  • failed: فشل التحويل
- receiptUrl: String?
- notes: String?
- dueDate: DateTime? (NEW)
- verifiedAt: DateTime?
- paidAt: DateTime?
- verifiedBy: String? (معرف المشرف الذي تحقق)
- retryCount: int (NEW - عدد محاولات الإعادة)
```

### 4. **Withdrawal Model** 🆕 (جديد)
```dart
- id: String
- cycleId: String
- beneficiaryId: String (المستفيد)
- amount: int
- withdrawalOrder: int (ترتيب السحب: 1، 2، 3...)
- status: String ('pending', 'approved', 'completed', 'cancelled')
- scheduledDate: DateTime
- completedDate: DateTime? (تاريخ الإكمال)
- transactionId: String? (معرف تحويل Bankily)
- approversIds: List<String> (الموافقون)
- conditionsCheck: Map (التحقق من الشروط)
  {
    'hasPaid': bool (هل دفع المستخدم؟)
    'isNotExcluded': bool (هل ليس مستبعداً؟)
    'isValidOrder': bool (هل الترتيب صحيح؟)
  }
```

### 5. **Vote Model** 🆕 (محدّث)
```dart
- id: String
- cycleId: String
- topic: String (الموضوع)
- description: String
- options: List<String> (الخيارات)
- votes: Map<String, int> (الخيار -> العدد)
- voters: List<String> (من صوت بالفعل)
- status: String ('active', 'closed')
- votingThreshold: int (51+ بشكل افتراضي) (NEW)
- isEmergencyVote: bool (NEW - هل تصويت مستعجل؟)
- result: String (NEW - 'pending', 'approved', 'rejected')
- winningOption: String? (NEW - الخيار الفائز)
- startDate: DateTime
- endDate: DateTime?
- createdBy: String
- createdAt: DateTime
```

### 6. **Notification Model** 🆕 (جديد)
```dart
- id: String
- recipientId: String (المستقبل)
- type: String:
  • 'payment_fail': فشل الدفع
  • 'payment_late': تأخر الدفع
  • 'payment_received': استقبال الدفع
  • 'withdrawal_ready': استحقاق السحب
  • 'vote_result': نتيجة التصويت
  • 'system': رسالة نظام
- title: String
- message: String
- relatedCycleId: String?
- relatedPaymentId: String?
- relatedWithdrawalId: String?
- isRead: bool
- createdAt: DateTime
- readAt: DateTime?
- metadata: Map? (بيانات إضافية)
```

### 7. **Report Model**
```dart
- id: String
- cycleId: String
- totalContributions: int (إجمالي المدفوعات)
- totalMembers: int
- pendingPayments: int
- approvedPayments: int
- completionPercentage: double
- withdrawalsSummary: List<WithdrawalSummary>
- votes: List<VoteSummary>
- generatedAt: DateTime
- generatedBy: String
```

---

## 🔧 هيكل الخدمات (Services)

### 1. **AuthService**
```dart
Methods:
- signInWithEmailAndPassword()
- signUpWithEmailAndPassword() ✨ (الآن ينشئ default cycle)
- signOut()

Properties:
- currentUser: User?
- isAuthenticated: bool
- authStateChanges: Stream<User?>
```

### 2. **CycleService**
```dart
Methods:
- createCycle()
- createDefaultCycle() ✨ (جديد - dycle افتراضي)
- getCycle(id)
- getCyclesByUser(userId)
- getAvailableCycles(userId) ✨ (جديد)
- getActiveCycles()
- joinCycle(cycleId, userId) ✨ (جديد)
- updateCycleStatus()
- addMemberToCycle()
- removeMemberFromCycle()
```

### 3. **PaymentService** 🆕 (محدّث بالكامل)
```dart
Methods:
- recordPayment()
- getPayment(id)
- getPaymentsByCycle(cycleId)
- getPaymentsByMember(memberId)
- getPendingPayments(cycleId)
- approvePayment() ✨ (محدّث - ينرسل إشعار)
- markAsPaid() ✨ (جديد)
- markAsLate() ✨ (جديد - مع إشعار)
- rejectPayment() ✨ (محدّث - مع تتبع المحاولات)
- deletePayment()
- getTotalApprovedPayments()
```

### 4. **WithdrawalService** 🆕 (جديد تماماً)
```dart
Methods:
- generateWithdrawalSchedule(cycleId) (إنشاء جدول السحب)
- approveWithdrawal(withdrawalId, approverId)
- completeWithdrawal(withdrawalId) (إلكمال التحويل)
- getWithdrawalsByCycle(cycleId)
- getPendingWithdrawals(cycleId)
- getNextWithdrawalOrder(cycleId)
- cancelWithdrawal(withdrawalId, reason)

Private Methods:
- _hasUserPaid() (التحقق من الدفع)
- _isNotExcluded() (التحقق من الاستبعاد)
```

### 5. **VoteService**
```dart
Methods:
- createVote()
- castVote(voteId, memberId, selectedOption)
- closeVote(voteId)
- getVotesByCycle(cycleId)
- getVotesForMember()
- updateVoteStatus()

Validation:
- التحقق من أن التصويت لم يتكرر (1 صوت فقط)
- الحد الأقصى: تصويت واحد مستعجل فقط لكل دورة
- حساب النسبة تلقائياً عند 51%+
```

### 6. **NotificationService** 🆕 (جديد تماماً)
```dart
Methods:
- createNotification() (إنشاء إشعار عام)
- getUserNotifications(userId)
- getUnreadNotifications(userId)
- markAsRead(notificationId)
- deleteNotification(notificationId)

Convenience Methods:
- notifyPaymentFailed()
- notifyPaymentLate()
- notifyPaymentReceived()
- notifyWithdrawalReady()
- notifyVoteResult()
- sendBulkNotification() ✨ (إرسال جماعي)

Helpers:
- getUnreadCount(userId)
```

### 7. **ReportService**
```dart
Methods:
- generateReport(cycleId)
- getReportsByCycle(cycleId)
- getLatestReport(cycleId)
- exportAsJSON()
- exportAsPDF() (للمستقبل)
- exportAsExcel() (للمستقبل)

Aggregation:
- حساب إجمالي المدفوعات
- عدد السحوبات المكتملة
- نتائج التصويتات
```

---

## 🎨 الشاشات (Screens)

### 1. **SplashScreen**
- عرض شعار التطبيق
- التحقق من حالة الدخول

### 2. **AuthScreen** (Login/Register)
- تسجيل الدخول بـ Email/Password
- إنشاء حساب جديد
- التحقق من البيانات

### 3. **HomeScreen**
- لوحة التحكم الرئيسية
- بطاقات للميزات الأساسية:
  - Cycles (الدورات)
  - Payments (المدفوعات)
  - Votes (التصويتات)
  - Reports (التقارير)

### 4. **CycleManagementScreen** ✨ (محدّث)
**3 Tabs:**

**Tab 1: "Mes Cycles"**
- StreamBuilder يعرض دورات المستخدم
- معلومات: الاسم، الوصف، عدد الأعضاء
- عرض الحالة

**Tab 2: "Nouveaux"**
- نموذج لإنشاء دورة جديدة
- الحقول:
  - Nom du cycle
  - Description
  - Montant cible
  - Contribution par membre
  - Nombre de membres

**Tab 3: "Disponibles"** ✨ (جديد)
- قائمة الدورات المتاحة للانضمام
- عرض الأماكن الشاغرة
- زر "Rejoindre" للانضمام

### 5. **PaymentManagementScreen** ✨ (محدّث)
**Tab 1: "Mes Paiements"**
- عرض دفعات المستخدم
- الحالات الملونة:
  - 🟡 pending (قيد الانتظار)
  - 🟠 verified (قيد التحقق)
  - 🟢 paid (مدفوع)
  - 🔴 late/failed (متأخر/فشل)

**Tab 2: "Enregistrer"**
- نموذج تسجيل دفعة جديدة
- ربط Bankily (للمستقبل)

### 6. **WithdrawalManagementScreen** ✨ (سيتم إنشاؤه)
- عرض حالة السحب (ترتيبك في الدفعة)
- تاريخ السحب المتوقع
- تنبيهات عند اقتراب الموعد

### 7. **ReportScreen** ✨ (محدّث)
- رسوم بيانية:
  - 📊 نسبة المدفوعات
  - 📈 السحوبات المكتملة
  - 🗳️ نتائج التصويتات
- جدول كامل للعمليات
- زر التصدير (PDF, Excel, JSON)

### 8. **AdminDashboard** ✨ (سيتم إنشاؤه)
- قائمة بجميع الدورات والأعضاء
- مراقبة المدفوعات المتأخرة
- إرسال تنبيهات جماعية
- معلومات العمليات بشكل مبسط

### 9. **NotificationScreen** ✨ (جديد)
- قائمة الإشعارات
- تمييز الإشعارات المقروءة/غير المقروءة
- حذف الإشعارات
- عرض تفاصيل الإشعار

---

## 📱 سير التطبيق (Flow)

### 1️⃣ التسجيل والدخول
```
Registration
    ↓
Create Member in Firestore
    ↓
Create Default Cycle ✨ (جديد)
    ↓
Redirect to Home
```

### 2️⃣ إدارة الدورات
```
Home → Cycles
    ↓
Tab 1: View My Cycles (من getCyclesByUser)
Tab 2: Create New Cycle
Tab 3: Join Available Cycles ✨ (جديد)
    ↓
After Creation → Auto-switch to Tab 1
```

### 3️⃣ نظام الدفع المحسّن
```
Request Payment
    ↓
status: 'pending' ← awaiting payment
    ↓
User pays via Bankily
    ↓
Admin verifies
    ↓
status: 'verified' ← under verification
    ↓
Admin approves
    ↓
status: 'paid' ← payment complete
    ↓
🔔 Notification sent

[If failed/late:]
    ↓
status: 'failed' or 'late'
    ↓
⏰ Reminder Notification
```

### 4️⃣ السحب الآلي
```
All payments collected
    ↓
generateWithdrawalSchedule()
    ↓
For each member:
  - Check: hasPaid ✓
  - Check: isNotExcluded ✓
  - Assign withdrawalOrder
    ↓
    Create Withdrawal record
    ↓
On scheduled date:
  - Admin approves
  - Transfer via Bankily
  - status: 'completed'
  ↓
💰 Notification: "تم السحب بنجاح"
```

### 5️⃣ نظام التصويت المتقدم
```
Create Vote
    ↓
Set options
Set threshold (default: 51%)
    ↓
Members vote
    ↓
Real-time calculation:
  - Vote count per option
  - Percentage calculation
  - Prevent duplicate votes
    ↓
Check if threshold reached
    ↓
If approved (51%+):
  - Close vote
  - result: 'approved'
  - Execute decision (e.g., early withdrawal)
    ↓
If rejected:
  - result: 'rejected'
    ↓
🗳️ Notification: Vote results
```

---

## 🔔 نظام الإشعارات المتقدم

### أنواع الإشعارات:

| النوع | المحفز | الرسالة |
|-------|-------|--------|
| `payment_fail` | فشل التحويل | ❌ فشل الدفع، يرجى المحاولة مرة أخرى |
| `payment_late` | تأخر الدفع | ⏰ دفعتك متأخرة بـ X أيام |
| `payment_received` | استقبال ناجح | ✅ تم تأكيد دفعك |
| `withdrawal_ready` | استحقاق السحب | 💰 حان دورك! يمكنك السحب |
| `vote_result` | انتهاء التصويت | 🗳️ انتهى التصويت على... |
| `system` | إشعارات إدارية | 📢 إعلان من المشرف |

### ميزات الإشعارات:
- ✅ تتبع الإشعارات المقروءة
- ✅ إرسال جماعي من المشرف
- ✅ ربط الإشعار بالعملية (دفعة، سحب، تصويت)
- ✅ بيانات إضافية (metadata)
- ✅ عداد الإشعارات غير المقروءة

---

## 📊 التقارير المحسّنة

### المحتويات:
1. **ملخص المدفوعات**
   - إجمالي المدفوعات
   - عدد الدفعات المعلقة/المتأخرة
   - نسبة الاكتمال

2. **سجل السحوبات**
   - من استفاد (بالترتيب)
   - متى تم السحب
   - معرف العملية

3. **نتائج التصويتات**
   - موضوع التصويت
   - الخيار الفائز
   - نسبة المشاركة

4. **الرسوم البيانية**
   - 📊 بيانات الدفع (pie chart)
   - 📈 تطور السحب (line chart)
   - 🗳️ نتائج التصويت (bar chart)

5. **التصدير**
   - 📥 PDF (للطباعة والمشاركة)
   - 📥 Excel (للتحليل)
   - 📥 JSON (للنسخ الاحتياطية)

---

## 🔐 قواعد Firestore المقترحة

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users
    match /users/{userId} {
      allow read: if request.auth.uid == userId || request.auth != null;
      allow write: if request.auth.uid == userId;
    }

    // Cycles
    match /cycles/{cycleId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update: if isCreatorOrAdmin(resource.data.createdBy);
    }

    // Payments
    match /payments/{paymentId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update: if isCreatorOrAdmin(resource.data.memberId);
    }

    // Withdrawals
    match /withdrawals/{withdrawalId} {
      allow read: if request.auth != null;
      allow update: if isAdmin(); // فقط المشرفون
    }

    // Votes
    match /votes/{voteId} {
      allow read, write: if request.auth != null;
    }

    // Notifications
    match /notifications/{notificationId} {
      allow read: if request.auth.uid == resource.data.recipientId;
      allow update: if request.auth.uid == resource.data.recipientId;
    }

    // Reports
    match /reports/{reportId} {
      allow read: if request.auth != null;
      allow create: if isAdmin();
    }
  }

  function isAdmin() {
    return get(/databases/$(database)/documents/users/$(request.auth.uid)).data.isAdmin == true;
  }

  function isCreatorOrAdmin(creatorId) {
    return request.auth.uid == creatorId || isAdmin();
  }
}
```

---

## ✅ قائمة التحسينات المنفذة

- ✅ نموذج الدفع محدّث (حالات: pending, verified, paid, late, failed)
- ✅ نموذج السحب الجديد مع التحقق من الشروط
- ✅ نموذج الإشعارات الشامل
- ✅ نموذج التصويت محدّث (حد أقصى، نسبة، نتيجة)
- ✅ خدمة الإشعارات كاملة
- ✅ خدمة السحب كاملة
- ✅ خدمة الدفع محدّثة بالإشعارات
- ✅ إمكانية الانضمام لدورات موجودة
- ✅ دورة افتراضية عند التسجيل
- ✅ معمارية شاملة ومرنة

---

## 🚀 الخطوات القادمة

1. **لوحة تحكم المشرف** (AdminDashboard)
   - مراقبة جميع العمليات
   - إحصائيات شاملة
   - إدارة المستخدمين والدورات

2. **تكامل Bankily API**
   - معالجة الدفع الفعلية
   - التحويلات البنكية
   - تتبع المعاملات

3. **نشاط الإشعارات**
   - إشعارات فورية (Real-time)
   - دعم الإشعارات الفورية (Push Notifications)
   - تنبيهات صوتية

4. **تحسينات الأمان**
   - تحقق ثنائي المعامل (2FA)
   - تشفير البيانات الحساسة
   - تسجيل الأنشطة (Audit Log)

5. **ميزات متقدمة**
   - إعادة تعيين ترتيب السحب (عشوائي/ثابت)
   - تأمين التأخير (Penalty)
   - تقارير دورية تلقائية

---

## 📚 معايير الكود

- **Architecture**: Clean Architecture مع Separation of Concerns
- **State Management**: Provider 6.1.2
- **Database**: Firebase Firestore
- **Authentication**: Firebase Auth
- **Language**: Dart/Flutter 3.9.2
- **Localization**: French UI
- **Design**: Material Design 3

---

*آخر تحديث: فبراير 2026*
*الإصدار: 1.0.0 Enhanced*
