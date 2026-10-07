/// Library strings (English / Arabic). Kept next to the library screens so the reader works even before the
/// shared translation tables list these keys. Kurdish falls back to Arabic like the rest of the marketplace.
class LibText {
  LibText(String lang) : _ar = lang == 'ar' || lang == 'ku';
  final bool _ar;

  String _p(String en, String ar) => _ar ? ar : en;

  String get myBooks => _p('My own books', 'كتبي الخاصة');
  String get myBooksSub => _p('Add a PDF, EPUB or text file and read it here.', 'أضف ملف PDF أو EPUB أو نصًا واقرأه هنا.');
  String get addBook => _p('Add a book', 'أضف كتابًا');
  String get noMine => _p('You have not added any books yet.', 'لم تضف أي كتاب بعد.');
  String get bookTitle => _p('Title', 'العنوان');
  String get upload => _p('Upload', 'رفع');
  String get cancel => _p('Cancel', 'إلغاء');
  String get rightsNote => _p('Only add files you are allowed to read. They stay private to your account (up to 60 MB each).',
      'أضف فقط ملفات يحق لك قراءتها. تبقى خاصة بحسابك (حتى 60 ميغابايت لكل ملف).');
  String get upBadFile => _p('Only valid PDF, EPUB and TXT files can be added.', 'يمكن إضافة ملفات PDF وEPUB وTXT السليمة فقط.');
  String get upTooBig => _p('This file is larger than 60 MB.', 'حجم الملف أكبر من 60 ميغابايت.');
  String get upFull => _p('Your personal library is full. Remove a book first.', 'مكتبتك الشخصية ممتلئة. احذف كتابًا أولًا.');
  String get upFailed => _p('Upload failed. Please try again.', 'فشل الرفع. حاول مرة أخرى.');
  String get remove => _p('Remove', 'حذف');
  String get confirmRemove => _p('Remove this book and your reading progress?', 'حذف هذا الكتاب وتقدّم قراءتك؟');
  String get startReading => _p('Start reading', 'ابدأ القراءة');
  String percentRead(int n) => _p('$n% read', 'تمّت قراءة $n٪');
  String get resumed => _p('Back where you stopped', 'عدت إلى حيث توقفت');
  String get studyMode => _p('Study mode', 'وضع الدراسة');
  String get studyOn => _p('Soft light on', 'الإضاءة الهادئة مفعّلة');
  String get studyLevel => _p('Light level', 'مستوى الإضاءة');
  String get breakTitle => _p('Time to rest your eyes', 'حان وقت راحة عينيك');
  String get breakBody => _p('Look at something far away for 20 seconds.', 'انظر إلى شيء بعيد لمدة 20 ثانية.');
  String get breakStart => _p('Start 20-second rest', 'ابدأ راحة 20 ثانية');
  String get breakKeep => _p('Keep reading', 'تابع القراءة');
  String get contents => _p('Contents', 'المحتويات');
  String get previous => _p('Previous', 'السابق');
  String get next => _p('Next', 'التالي');
  String get loadFailed => _p('Could not open this book.', 'تعذّر فتح هذا الكتاب.');
  String get epubBroken => _p('This EPUB could not be read.', 'تعذّرت قراءة ملف EPUB هذا.');
  String get pdfWeb => _p('PDF books open in the mobile app and on erydu.com.', 'تُفتح كتب PDF في تطبيق الجوال وعلى erydu.com.');
  String get page => _p('Page', 'صفحة');
  String get lockedChapter => _p('Get this book to read this chapter.', 'احصل على هذا الكتاب لقراءة هذا الفصل.');
  String get speed => _p('Speed', 'السرعة');
  String get back15 => _p('Back 15 seconds', 'رجوع 15 ثانية');
  String get fwd30 => _p('Forward 30 seconds', 'تقدم 30 ثانية');
  String get play => _p('Play', 'تشغيل');
  String get pause => _p('Pause', 'إيقاف مؤقت');
  String get chaptersTitle => _p('Chapters', 'الفصول');
  String get audioBy => _p('Read by volunteers of LibriVox (public domain recording).', 'قراءة متطوعي LibriVox (تسجيل في الملك العام).');
  String get audioFail => _p('This recording could not be played right now.', 'تعذّر تشغيل هذا التسجيل الآن.');
  String get removeBook => _p('Remove from my library', 'إزالة من مكتبتي');
  String get confirmHide => _p('Remove this book from your library? You keep it and your reading progress, and can bring it back from "Removed books".', 'إزالة هذا الكتاب من مكتبتك؟ يبقى ملكك ويُحفظ تقدّمك، ويمكنك إعادته من «الكتب المزالة».');
  String get removedBooks => _p('Removed books', 'الكتب المزالة');
  String get restore => _p('Bring back', 'إعادة');
  String get noRemoved => _p('No removed books.', 'لا توجد كتب مزالة.');
  String get fAll => _p('All', 'الكل');
  String get fLanguage => _p('Language', 'اللغة');
  String get fType => _p('Type', 'النوع');
  String get fStage => _p('Stage', 'المرحلة');
  String get fAudio => _p('Audiobooks', 'كتب مسموعة');
  String get fText => _p('Text (PDF / EPUB)', 'نص (PDF / EPUB)');
  String get stKg => _p('Kindergarten', 'روضة');
  String get stPrimary => _p('Primary', 'ابتدائي');
  String get stMiddle => _p('Middle', 'متوسط');
  String get stSecondary => _p('Secondary', 'إعدادي');
  String get stAdult => _p('Adult / university', 'بالغون / جامعي');
  String langName(String c) {
    const n = {'ar': ['Arabic', 'العربية'], 'en': ['English', 'الإنكليزية'], 'fr': ['French', 'الفرنسية'], 'es': ['Spanish', 'الإسبانية'], 'de': ['German', 'الألمانية'], 'tr': ['Turkish', 'التركية'], 'zh': ['Chinese', 'الصينية'], 'ja': ['Japanese', 'اليابانية'], 'ko': ['Korean', 'الكورية'], 'ku': ['Kurdish', 'الكردية'], 'it': ['Italian', 'الإيطالية']};
    final e = n[c];
    return e == null ? c : e[_ar ? 1 : 0];
  }
}
