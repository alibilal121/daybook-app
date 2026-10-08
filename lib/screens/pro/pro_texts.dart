import 'package:flutter/widgets.dart';

/// Short bilingual copy for the Pro screens (same wording as the web app).
class ProTexts {
  ProTexts(this.ar);
  final bool ar;

  factory ProTexts.of(BuildContext context) =>
      ProTexts(Localizations.localeOf(context).languageCode == 'ar');

  String get title => ar ? 'إيريدو برو' : 'Erydu Pro';
  String get subtitle => ar ? 'تعلّم بلا حدود يومية.' : 'Learn without daily limits.';
  String get freePlan => ar ? 'الخطة المجانية' : 'Free plan';
  String get youArePro => ar ? 'أنت مشترك في برو' : 'You are Pro';
  String proUntil(String date) => ar ? 'برو حتى $date' : 'Pro until $date';
  String endsOn(String date) => ar ? 'ينتهي في $date (لن يتجدد)' : 'Ends on $date (will not renew)';
  String get pastDue => ar
      ? 'فشلت آخر عملية دفع. حدّث بطاقتك للاحتفاظ ببرو.'
      : 'Your last payment failed. Update your card to keep Pro.';
  String get manage => ar ? 'إدارة الفوترة' : 'Manage billing';
  String get subscribe => ar ? 'اشترك في برو' : 'Go Pro';
  String get oneYear => ar ? 'دفعة واحدة لسنة كاملة' : 'one payment for a full year';
  String get month => ar ? 'شهر' : 'month';
  String get year => ar ? 'سنة' : 'year';
  String get none => ar ? 'برو غير متاح بعد. عد قريبًا.' : 'Pro is not open yet. Please check back soon.';
  String get failed => ar ? 'تعذّر بدء الدفع. حاول مرة أخرى.' : 'Could not start checkout. Please try again.';
  String usedToday(int used, int limit) => ar
      ? 'استخدمت $used من $limit درس مجاني اليوم'
      : '$used of $limit free lesson(s) used today';
  String get limitTitle => ar ? 'انتهى درسك المجاني لليوم' : 'Your free lesson for today is done';
  String limitBody(String time) => ar
      ? 'عد بعد $time لدرسك المجاني التالي، أو اشترك في برو وواصل التعلّم الآن.'
      : 'Come back after $time for your next free lesson, or go Pro and keep learning now.';
  String get back => ar ? 'رجوع' : 'Back';
  String get payTitle => ar ? 'ادفع عبر محفظة عراقية أو بنك أو واتساب' : 'Pay with an Iraqi wallet, bank or WhatsApp';
  String get payPick => ar ? 'اختر طريقة الدفع' : 'Choose how to pay';
  String get payNone => ar ? 'لا توجد طرق دفع أخرى متاحة حاليًا.' : 'No other payment methods are open yet.';
  String get payAmount => ar ? 'المبلغ المطلوب إرساله' : 'Amount to send';
  String get paySendTo => ar ? 'أرسل إلى' : 'Send to';
  String get payHolder => ar ? 'اسم صاحب الحساب' : 'Account name';
  String get payRef => ar ? 'رقم الحوالة أو اسم المرسل' : 'Transfer number or sender name';
  String get paySubmit => ar ? 'دفعت، أرسل للمراجعة' : 'I have paid, send for review';
  String get paySent => ar ? 'شكرًا لك! سنراجع الدفع ونفعّل طلبك قريبًا.' : 'Thank you! We will check your payment and activate it soon.';
  String get payWhatsApp => ar ? 'افتح واتساب مع تفاصيل طلبي' : 'Open WhatsApp with my order';
  String get payTalk => ar ? 'تحدث معنا على واتساب' : 'Talk to us on WhatsApp';
  String get payCode => ar ? 'رمز الدفع الخاص بك' : 'Your payment code';
  String get payBack => ar ? 'اختر طريقة أخرى' : 'Choose another method';
  String get payError => ar ? 'حدث خطأ. حاول مرة أخرى.' : 'Something went wrong. Please try again.';

  // Pro screen (tabs, plan cards, manage, members, refund)
  String get goPro => ar ? 'اشترك في برو' : 'GO PRO';
  String get unlock => ar ? 'اكشف إمكاناتك' : 'Unlock Your Potential';
  String get unlockMore => ar ? 'افتح الميزات المميزة' : 'Unlock premium features';
  String get tabUpgrade => ar ? 'الترقية' : 'Upgrade';
  String get tabMembers => ar ? 'أعضاء برو' : 'Pro members';
  String get tabManage => ar ? 'إدارة' : 'Manage';
  String get activePlan => ar ? 'الخطة الحالية' : 'ACTIVE PLAN';
  String get current => ar ? 'الحالية' : 'CURRENT';
  String get currentPlan => ar ? 'خطتك الحالية' : 'Current plan';
  String get quickActions => ar ? 'إجراءات سريعة' : 'Quick Actions';
  String get requestRefund => ar ? 'طلب استرداد' : 'Request refund';
  String get showMe => ar ? 'أظهرني بين أعضاء برو' : 'Show me in Pro members';
  String get showMeHint => ar ? 'يظهر اسمك وصورتك فقط، ويمكنك الإيقاف في أي وقت.' : 'Only your name and photo show. You can turn it off any time.';
  String get noMembers => ar ? 'لا يوجد أعضاء ظاهرون بعد.' : 'No members to show yet.';
  String get refundTitle => ar ? 'طلب استرداد' : 'Refund request';
  String get refundInfoTitle => ar ? 'كيف يعمل الاسترداد' : 'How refunds work';
  String get refundInfo => ar
      ? 'أخبرنا بالسبب وسنراجع طلبك ونرد عليك. عند الموافقة نعيد المبلغ بنفس طريقة الدفع.'
      : 'Tell us why and we will review your request and reply. If approved, we return the money the way you paid.';
  String get refundReason => ar ? 'سبب الاسترداد' : 'Reason for refund';
  String get refundHint => ar ? 'اشرح لنا باختصار…' : 'Tell us briefly…';
  String get refundSubmit => ar ? 'إرسال الطلب' : 'Submit request';
  String get refundNote => ar ? 'يتم الرد عادةً خلال أيام قليلة.' : 'We usually reply within a few days.';
  String get refundSent => ar ? 'تم إرسال طلبك. سنراجعه قريبًا.' : 'Your request was sent. We will review it soon.';
  String get refundNeedReason => ar ? 'اكتب سبب الاسترداد.' : 'Please write the reason.';
  String get refundPending => ar ? 'طلبك قيد المراجعة' : 'Your request is being reviewed';
  String get refundPendingDesc => ar ? 'لديك طلب استرداد مفتوح. سنخبرك عند صدور القرار.' : 'You have an open refund request. We will let you know when it is decided.';
  String get refundApproved => ar ? 'تمت الموافقة على الاسترداد' : 'Refund approved';
  String get refundRejected => ar ? 'لم تتم الموافقة على الاسترداد' : 'Refund not approved';
  String get appleBuy => ar ? 'اشترك عبر آبل' : 'Subscribe with Apple';
  String get appleRestore => ar ? 'استعادة المشتريات' : 'Restore purchases';
  String get appleFailed => ar ? 'تعذّر إكمال الشراء. حاول مرة أخرى.' : 'The purchase could not be completed. Please try again.';
  String get appleNotReady => ar ? 'الشراء غير متاح حاليًا. عد قريبًا.' : 'Purchases are not available right now. Please check back soon.';
}
