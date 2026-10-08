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
}
