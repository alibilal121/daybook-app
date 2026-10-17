// Evaluate in a rendered LessonDocument (Chromium or WKWebView).
// Returns JSON so failures are visible to a headless runner.
(function () {
  var failures = [], checks = 0;
  function check(value, label) { checks++; if (!value) failures.push(label); }
  var data = JSON.parse(document.getElementById('db-lesson-data').textContent);
  check(!!window.DaybookLesson, 'shell booted');
  data.blocks.forEach(function (block) {
    var host = Array.from(document.querySelectorAll('[data-block-render]'))
      .find(function (el) { return el.getAttribute('data-block-render') === block.id; });
    check(!!host, block.id + ': renderer wrapper');
    if (!host) return;
    var p = block.props || {};
    if (block.type === 'heading' || block.type === 'paragraph') {
      check(host.textContent.trim().length > 0, block.id + ': text is present');
      if (block.type === 'heading') {
        check(!!host.querySelector('h' + (p.level || 2)), block.id + ': heading level');
      }
      if (p.islamicRole === 'question' || p.islamicRole === 'notes') {
        check(!!host.querySelector('ul.islamic-lines > li'), block.id + ': themed list');
      }
      if (p.quranAudioUrl && p.quranAudioUrl.indexOf('https:') === 0) {
        var audio = host.querySelector('audio');
        check(!!audio, block.id + ': audio control');
        if (audio) {
          check(audio.getAttribute('src') === p.quranAudioUrl, block.id + ': original recording URL');
          check(audio.preload === 'none' && audio.controls, block.id + ': user-controlled playback');
          if (Array.isArray(p.quranTimings) && p.quranTimings.length && p.quranAlignedWords) {
            // Exercise time-to-word mapping without downloading or playing audio.
            var row = p.quranTimings[0];
            Object.defineProperty(audio, 'currentTime', { configurable: true, value: (row[1] + row[2]) / 2000 });
            audio.dispatchEvent(new Event('timeupdate'));
            check(!!host.querySelector('.quran-word.is-active'), block.id + ': word timing');
            audio.dispatchEvent(new Event('ended'));
            check(!host.querySelector('.quran-word.is-active'), block.id + ': reset at end');
          }
          audio.dispatchEvent(new Event('error'));
          check(!host.querySelector('[role="alert"]').hidden, block.id + ': visible recording error');
        }
      }
    }
  });
  document.querySelectorAll('.il .tg').forEach(function (toggle) {
    var label = document.querySelector('label[for="' + toggle.id + '"]');
    check(!!label, toggle.id + ': accordion label');
    if (label) {
      var before = toggle.checked;
      label.click();
      check(toggle.checked !== before, toggle.id + ': accordion toggles');
      label.click();
    }
  });
  check(!document.querySelector('.db-host--missing'), 'no unresolved placeholders');
  if (document.querySelector('[data-block-render="security"]')) {
    var host = document.querySelector('[data-block-render="security"]');
    check(!host.querySelector('img,script'), 'authored text cannot inject HTML');
    check(!host.querySelector('a[href^="javascript:"]'), 'script URLs rejected');
    check(!!host.querySelector('strong'), 'bold spans retained');
    check(host.textContent.indexOf('first second') >= 0, 'span spacing retained');
    var quiz = document.querySelector('[data-block-render="quiz"]');
    quiz.querySelectorAll('button.db-option')[1].click();
    check(quiz.getAttribute('data-db-correct') === '1', 'quiz still grades correctly');
    check(window.__answers.length === 1 && window.__answers[0].isCorrect, 'answer bridge called once');
    quiz.querySelectorAll('button.db-option')[0].click();
    check(window.__answers.length === 1, 'repeated answers remain locked');
  }
  return JSON.stringify({ checks: checks, failures: failures, width: window.innerWidth });
})()
