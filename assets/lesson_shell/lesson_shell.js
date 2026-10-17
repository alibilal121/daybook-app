(function () {
  'use strict';

  var HANDLER = 'daybook';

  var dataNode = document.getElementById('db-lesson-data');
  var data = {};
  try {
    data = JSON.parse((dataNode && dataNode.textContent) || '{}');
  } catch (err) {
    console.error('[lesson] could not read lesson data', err);
  }

  var S = data.strings || {};
  var answered = data.answered || {};
  var blocks = Array.isArray(data.blocks) ? data.blocks : [];
  var isArabic = data.lang === 'ar' || data.lang === 'ku';
  var reduceMotion = !!(
    window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches
  );
  var bridge = createBridge();

  function svg(body) {
    return (
      '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" ' +
      'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + body + '</svg>'
    );
  }
  var ICON = {
    check: svg('<path d="M20 6 9 17l-5-5"/>'),
    x: svg('<path d="M18 6 6 18"/><path d="m6 6 12 12"/>'),
    info: svg('<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>'),
    circleCheck: svg('<circle cx="12" cy="12" r="10"/><path d="m9 12 2 2 4-4"/>'),
    circleX: svg('<circle cx="12" cy="12" r="10"/><path d="m15 9-6 6"/><path d="m9 9 6 6"/>'),
    circleAlert: svg('<circle cx="12" cy="12" r="10"/><path d="M12 8v4"/><path d="M12 16h.01"/>'),
    triangle: svg(
      '<path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3"/>' +
        '<path d="M12 9v4"/><path d="M12 17h.01"/>'
    ),
    bulb: svg(
      '<path d="M15 14c.2-1 .7-1.7 1.5-2.5 1-.9 1.5-2.2 1.5-3.5A6 6 0 0 0 6 8c0 1 .2 2.2 1.5 3.5.7.7 1.3 1.5 1.5 2.5"/>' +
        '<path d="M9 18h6"/><path d="M10 22h4"/>'
    ),
    sparkle: svg(
      '<path d="m12 3-1.9 5.8a2 2 0 0 1-1.3 1.3L3 12l5.8 1.9a2 2 0 0 1 1.3 1.3L12 21l1.9-5.8a2 2 0 0 1 1.3-1.3L21 12l-5.8-1.9a2 2 0 0 1-1.3-1.3Z"/>'
    ),
    chevron: svg('<path d="m9 18 6-6-6-6"/>'),
    play: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M7 4.5v15l12.5-7.5z" fill="currentColor"/></svg>',
  };

  function h(tag, attrs, children) {
    var node = document.createElement(tag);
    if (attrs) {
      Object.keys(attrs).forEach(function (k) {
        var v = attrs[k];
        if (v === null || v === undefined || v === false) return;
        if (k === 'class') node.className = v;
        else if (k === 'text') node.textContent = v;
        else if (k === 'html') node.innerHTML = v;
        else if (k.indexOf('on') === 0 && typeof v === 'function') node.addEventListener(k.slice(2), v);
        else node.setAttribute(k, v === true ? '' : String(v));
      });
    }
    (children || []).forEach(function (c) {
      if (c === null || c === undefined || c === false) return;
      node.appendChild(typeof c === 'string' ? document.createTextNode(c) : c);
    });
    return node;
  }

  function first() {
    for (var i = 0; i < arguments.length; i++) {
      if (arguments[i] !== undefined && arguments[i] !== null) return arguments[i];
    }
    return undefined;
  }

  function str(v) {
    if (v === undefined || v === null) return '';
    if (Array.isArray(v)) return v.map(str).join('');
    if (typeof v === 'object') return str(first(v.text, v.label, v.value, v.title));
    return String(v).trim();
  }

  function textOf(p) {
    if (Array.isArray(p.content)) return str(p.content);
    return str(first(p.text, p.body, p.content));
  }

  function toIndex(v) {
    if (typeof v === 'number' && isFinite(v) && Math.floor(v) === v) return v;
    if (typeof v === 'string' && /^\d+$/.test(v.trim())) return parseInt(v, 10);
    return null;
  }

  function toBool(v) {
    if (typeof v === 'boolean') return v;
    if (typeof v === 'number') return v === 1 ? true : v === 0 ? false : null;
    if (typeof v === 'string') {
      var s = v.trim().toLowerCase();
      if (s === 'true' || s === 't' || s === 'yes' || s === 'صح' || s === 'صحيح') return true;
      if (s === 'false' || s === 'f' || s === 'no' || s === 'خطأ' || s === 'خطا') return false;
    }
    return null;
  }

  function escapeHtml(s) {
    return String(s)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function rich(s) {
    return escapeHtml(s)
      .replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>')
      .replace(/(^|[\s(])_([^_\s](?:[^_]*[^_\s])?)_(?=$|[\s.,!?:;)،؛])/g, '$1<em>$2</em>')
      .replace(/\n/g, '<br>');
  }

  function resolveUrl(src) {
    if (!src) return '';
    if (/^(https?:|data:|blob:)/i.test(src)) return src;
    try {
      return new URL(src, (data.mediaBase || location.origin) + '/').href;
    } catch (_) {
      return src;
    }
  }

  function youTubeId(url) {
    var m = /(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:.*&)?v=|embed\/|shorts\/|live\/|v\/)|youtu\.be\/)([A-Za-z0-9_-]{11})/.exec(
      url || ''
    );
    return m ? m[1] : null;
  }

  function optionKey(i) {
    var ar = ['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح'];
    return isArabic ? ar[i] || String(i + 1) : String.fromCharCode(65 + i);
  }

  function hostForKey(key) {
    var hosts = document.querySelectorAll('[data-db-key]');
    for (var i = 0; i < hosts.length; i++) {
      if (hosts[i].getAttribute('data-db-key') === key) return hosts[i];
    }
    return null;
  }

  function setDone(host, isCorrect) {
    host.setAttribute('data-db-done', '1');
    host.setAttribute('data-db-correct', isCorrect ? '1' : '0');
  }

  function report(block, host, isCorrect, answer) {
    setDone(host, isCorrect);
    bridge.send({
      type: 'answer',
      key: block.key,
      isCorrect: isCorrect,
      score: isCorrect ? 1 : 0,
      answer: answer,
    });
  }

  function replay(node, className) {
    if (reduceMotion) return;
    node.classList.remove(className);
    void node.offsetWidth;
    node.classList.add(className);
  }

  // Escape authored text before adding a small, explicit formatting vocabulary.
  // Never interpret inline content as raw HTML or executable attributes.
  function inlineHtml(value) {
    if (value === null || value === undefined) return '';
    if (Array.isArray(value)) return value.map(inlineHtml).join('');
    if (typeof value !== 'object') return rich(String(value));
    if (value.type === 'hardBreak') return '<br>';
    var html = value.content !== undefined ? inlineHtml(value.content) : rich(String(value.text || ''));
    var styles = value.styles || {};
    if (styles.bold) html = '<strong>' + html + '</strong>';
    if (styles.italic) html = '<em>' + html + '</em>';
    if (styles.underline) html = '<u>' + html + '</u>';
    if (styles.strike) html = '<s>' + html + '</s>';
    if (styles.code) html = '<code>' + html + '</code>';
    if (value.type === 'link' && typeof value.href === 'string') {
      try {
        var url = new URL(value.href, document.baseURI);
        if (/^(https?|mailto|tel):$/.test(url.protocol)) {
          html = '<a href="' + escapeHtml(url.href) + '">' + html + '</a>';
        }
      } catch (_) { /* Keep the link text when the URL is invalid. */ }
    }
    return html;
  }

  function blockHtml(p) {
    return p.content !== undefined && p.content !== null ? inlineHtml(p.content) : rich(textOf(p));
  }

  function renderParagraph(block) {
    var p = block.props || {};
    var html = blockHtml(p);
    if (!html) return h('div', { class: 'db-empty' });
    if (p.islamicRole === 'verse') return renderRecitation(p);
    if (p.islamicRole === 'question' || p.islamicRole === 'notes') {
      return h('ul', { class: 'islamic-lines' }, html.split('<br>').filter(function (line) {
        return line.trim();
      }).map(function (line) { return h('li', { html: line }); }));
    }
    return h('p', { class: 'db-paragraph', html: html });
  }

  function renderHeading(block) {
    var p = block.props || {};
    var html = blockHtml(p);
    if (!html) return h('div', { class: 'db-empty' });
    var level = Math.min(6, Math.max(1, toIndex(p.level) || 2));
    return h('h' + level, { class: 'db-heading db-heading--' + level, html: html });
  }

  // Match the website's Quran verse/audio contract. Invalid timing data
  // disables highlighting, while the verse and recording remain usable.
  function renderRecitation(p) {
    var words = textOf(p).replace(/[﴿﴾]/g, '').trim().split(/\s+/).filter(Boolean).reduce(function (all, word) {
      if (/^[\u0610-\u061a\u06d6-\u06ed]+$/.test(word) && all.length) all[all.length - 1] += ' ' + word;
      else all.push(word);
      return all;
    }, []);
    var spans = words.map(function (word, i) {
      return h('span', { class: 'quran-word', text: word + (i < words.length - 1 ? ' ' : '') });
    });
    var section = h('section', { class: 'quran-recitation', dir: 'rtl' }, [
      h('p', { class: 'quran-recitation-text' }, ['﴿'].concat(spans, ['﴾']))
    ]);
    var src = '';
    try { var url = new URL(p.quranAudioUrl); if (url.protocol === 'https:') src = url.href; } catch (_) {}
    if (!src) return section;
    var rows = [];
    try {
      var parsed = typeof p.quranTimings === 'string' ? JSON.parse(p.quranTimings) : p.quranTimings;
      var previous = -1;
      if (Array.isArray(parsed) && parsed.every(function (r) {
        if (!Array.isArray(r) || r.length !== 3 || !Number.isInteger(r[0]) || r[0] < 1 || r[0] > words.length ||
            !Number.isFinite(r[1]) || !Number.isFinite(r[2]) || r[1] < 0 || r[2] <= r[1] || r[1] < previous) return false;
        previous = r[1];
        return true;
      })) rows = parsed;
    } catch (_) {}
    function normalized(word) {
      return String(word).normalize('NFKC').replace(/\u0670/g, 'ا')
        .replace(/[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640]/g, '')
        .replace(/ءا/g, 'ا').replace(/[أإآٱ]/g, 'ا').replace(/ى/g, 'ي').replace(/\s/g, '');
    }
    if (p.quranAlignedWords && (!Array.isArray(p.quranAlignedWords) || p.quranAlignedWords.length !== words.length ||
        !words.every(function (w, i) { return normalized(w) === normalized(p.quranAlignedWords[i]); }))) rows = [];
    var audio = h('audio', { src: src, controls: true, preload: 'none',
      'aria-label': isArabic ? 'تشغيل تلاوة القرآن' : 'Play Quran recitation' });
    var error = h('p', { role: 'alert', hidden: true,
      text: isArabic ? 'تعذر تحميل التسجيل، يرجى المحاولة مجددًا.' : 'The recording could not load. Please try again.' });
    var frame = null;
    function paint() {
      var ms = audio.currentTime * 1000;
      spans.forEach(function (span, i) {
        span.classList.toggle('is-active', rows.some(function (r) { return r[0] === i + 1 && r[1] <= ms && ms < r[2]; }));
      });
    }
    function stop() { if (frame !== null) cancelAnimationFrame(frame); frame = null; }
    function tick() {
      paint();
      if (!audio.paused && audio.isConnected) frame = requestAnimationFrame(tick);
      else frame = null;
    }
    audio.addEventListener('timeupdate', paint);
    audio.addEventListener('seeked', paint);
    audio.addEventListener('pause', stop);
    audio.addEventListener('play', function () {
      error.hidden = true;
      document.querySelectorAll('.quran-recitation audio').forEach(function (other) { if (other !== audio) other.pause(); });
      stop(); tick();
    });
    audio.addEventListener('ended', function () {
      stop(); spans.forEach(function (span) { span.classList.remove('is-active'); });
      if (p.quranAutoAdvance === true) {
        var tracks = Array.prototype.slice.call(document.querySelectorAll('.quran-recitation audio'));
        var next = tracks[tracks.indexOf(audio) + 1];
        if (next) next.play().catch(function () {});
      }
    });
    audio.addEventListener('error', function () { stop(); error.hidden = false; });
    window.addEventListener('pagehide', function () { audio.pause(); stop(); });
    section.appendChild(h('div', { class: 'quran-audio-card' }, [audio, error]));
    return section;
  }

  function renderDivider() {
    return h('hr', { class: 'db-divider' });
  }

  function renderCallout(block) {
    var p = block.props || {};
    var kind = String(first(p.kind, p.variant, p.tone, p.type) || 'info').toLowerCase();
    var tones = {
      info: 'info', note: 'info', tip: 'tip', hint: 'tip', success: 'success',
      warning: 'warning', warn: 'warning', caution: 'warning',
      error: 'danger', danger: 'danger', important: 'danger',
    };
    var tone = tones[kind] || 'info';
    var icons = {
      info: ICON.info, tip: ICON.bulb, success: ICON.circleCheck,
      warning: ICON.triangle, danger: ICON.circleAlert,
    };
    var title = str(p.title);
    var text = textOf(p);
    if (!title && !text) return h('div', { class: 'db-empty' });
    return h('aside', { class: 'db-callout db-callout--' + tone, role: 'note' }, [
      h('span', { class: 'db-callout__icon', html: icons[tone] }),
      h('div', { class: 'db-callout__body' }, [
        title ? h('div', { class: 'db-callout__title', html: rich(title) }) : null,
        text ? h('div', { class: 'db-callout__text', html: rich(text) }) : null,
      ]),
    ]);
  }

  function renderImage(block) {
    var p = block.props || {};
    var src = resolveUrl(str(first(p.url, p.src, p.image)));
    if (!src) return null;
    var caption = str(first(p.caption, p.title));
    return h('figure', { class: 'db-figure' }, [
      h('img', {
        src: src,
        alt: str(first(p.alt, p.caption, '')),
        loading: 'lazy',
        decoding: 'async',
      }),
      caption ? h('figcaption', { html: rich(caption) }) : null,
    ]);
  }

  function renderVideo(block) {
    var p = block.props || {};
    var url = str(first(p.url, p.src, p.youtube, p.videoUrl));
    if (!url) return null;
    var caption = str(first(p.caption, p.title));
    var frame = h('div', { class: 'db-video' });
    var id = youTubeId(url);

    if (id) {
      var poster = h('button', {
        type: 'button',
        class: 'db-video__poster',
        'aria-label': S.playVideo || 'Play video',
        style: "background-image:url('https://i.ytimg.com/vi/" + id + "/hqdefault.jpg')",
      }, [h('span', { class: 'db-video__play', html: ICON.play })]);
      poster.addEventListener('click', function () {
        frame.textContent = '';
        frame.appendChild(
          h('iframe', {
            src: 'https://www.youtube-nocookie.com/embed/' + id + '?autoplay=1&playsinline=1&rel=0&modestbranding=1',
            title: caption || 'YouTube',
            allow: 'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share',
            allowfullscreen: true,
            referrerpolicy: 'strict-origin-when-cross-origin',
          })
        );
      });
      frame.appendChild(poster);
    } else {
      frame.appendChild(
        h('video', { src: resolveUrl(url), controls: true, playsinline: true, preload: 'metadata' })
      );
    }
    return h('figure', { class: 'db-figure' }, [
      frame,
      caption ? h('figcaption', { html: rich(caption) }) : null,
    ]);
  }

  function renderAudio(block) {
    var p = block.props || {};
    var src = resolveUrl(str(first(p.url, p.src)));
    if (!src) return null;
    var title = str(first(p.title, p.caption));
    return h('div', { class: 'db-card db-audio' }, [
      title ? h('div', { class: 'db-audio__title', html: rich(title) }) : null,
      h('audio', { src: src, controls: true, preload: 'none' }),
    ]);
  }

  function renderChoice(block, host, saved, cfg) {
    var card = h('div', { class: 'db-card db-choice', role: 'group' });
    if (cfg.question) {
      var qId = 'q-' + String(block.key).replace(/[^A-Za-z0-9_-]/g, '_');
      card.setAttribute('aria-labelledby', qId);
      card.appendChild(h('p', { id: qId, class: 'db-question', html: rich(cfg.question) }));
    }
    var list = h('div', { class: 'db-options' + (cfg.row ? ' db-options--row' : '') });
    var feedback = h('div', { class: 'db-feedback', 'aria-live': 'polite' });
    feedback.hidden = true;
    var locked = false;

    var buttons = cfg.options.map(function (label, i) {
      var btn = h('button', { type: 'button', class: 'db-option' }, [
        cfg.keys ? h('span', { class: 'db-option__key', text: optionKey(i) }) : null,
        h('span', { class: 'db-option__text', html: rich(label) }),
        h('span', { class: 'db-option__mark', 'aria-hidden': 'true' }),
      ]);
      btn.addEventListener('click', function () {
        choose(i, true);
      });
      list.appendChild(btn);
      return btn;
    });
    card.appendChild(list);
    card.appendChild(feedback);

    function lock() {
      locked = true;
      card.classList.add('is-locked');
      buttons.forEach(function (b) {
        b.setAttribute('aria-disabled', 'true');
      });
    }

    function paint(i) {
      var isCorrect = i === cfg.correct;
      buttons.forEach(function (b, j) {
        var mark = b.querySelector('.db-option__mark');
        if (j === i) {
          b.classList.add(isCorrect ? 'is-correct' : 'is-wrong');
          b.setAttribute('aria-pressed', 'true');
          mark.innerHTML = isCorrect ? ICON.check : ICON.x;
        } else if (j === cfg.correct) {
          b.classList.add('is-answer');
          mark.innerHTML = ICON.check;
        } else {
          b.classList.add('is-dim');
        }
      });
      return isCorrect;
    }

    function showFeedback(isCorrect) {
      feedback.hidden = false;
      feedback.className = 'db-feedback ' + (isCorrect ? 'is-correct' : 'is-wrong');
      feedback.textContent = '';
      feedback.appendChild(
        h('div', { class: 'db-feedback__title' }, [
          h('span', { class: 'db-feedback__icon', html: isCorrect ? ICON.circleCheck : ICON.circleX }),
          h('span', { text: isCorrect ? S.correct : S.incorrect }),
        ])
      );
      if (cfg.explanation) {
        feedback.appendChild(h('p', { class: 'db-feedback__why', html: rich(cfg.explanation) }));
      }
    }

    function choose(i, byUser) {
      if (locked) return;
      lock();
      var isCorrect = paint(i);
      showFeedback(isCorrect);
      if (byUser) {
        replay(card, isCorrect ? 'db-pop' : 'db-shake');
        report(block, host, isCorrect, cfg.answerOf(i));
      }
    }

    if (saved) {
      var i = cfg.indexFromSaved(saved.answer);
      if (i !== null && i >= 0 && i < cfg.options.length) {
        choose(i, false);
      } else {
        lock();
        buttons.forEach(function (b, j) {
          if (j === cfg.correct) {
            b.classList.add('is-answer');
            b.querySelector('.db-option__mark').innerHTML = ICON.check;
          } else {
            b.classList.add('is-dim');
          }
        });
        showFeedback(saved.correct === true);
      }
    }
    return card;
  }

  function renderQuiz(block, host, saved) {
    var p = block.props || {};
    var raw = first(p.options, p.choices, p.answers);
    if (!Array.isArray(raw)) return null;
    var options = raw.map(str);
    var correct = toIndex(first(p.answerIndex, p.correctIndex, p.correct_index, p.answer_index));
    if (correct === null && typeof p.correct === 'number') correct = toIndex(p.correct);
    if (correct === null && typeof p.correct === 'string') {
      correct = toIndex(p.correct);
      if (correct === null && options.indexOf(p.correct.trim()) >= 0) correct = options.indexOf(p.correct.trim());
    }
    if (correct === null) {
      for (var k = 0; k < raw.length; k++) {
        var o = raw[k];
        if (o && typeof o === 'object' && (o.correct === true || o.isCorrect === true || o.is_correct === true)) {
          correct = k;
          break;
        }
      }
    }
    if (options.length < 2 || correct === null || correct >= options.length) return null;
    if (options.some(function (o) { return !o; })) return null;

    return renderChoice(block, host, saved, {
      question: str(first(p.question, p.prompt, p.text, p.title)),
      options: options,
      correct: correct,
      explanation: str(first(p.explanation, p.feedback)),
      keys: true,
      answerOf: function (i) {
        return { selected: i };
      },
      indexFromSaved: function (a) {
        if (typeof a === 'number') return toIndex(a);
        if (!a || typeof a !== 'object') return null;
        return toIndex(first(a.selected, a.selectedIndex, a.selected_index, a.index, a.choice));
      },
    });
  }

  function renderTrueFalse(block, host, saved) {
    var p = block.props || {};
    var truth = toBool(first(p.answer, p.correct, p.isTrue, p.is_true, p.value));
    if (truth === null) return null;
    return renderChoice(block, host, saved, {
      question: str(first(p.question, p.statement, p.prompt, p.text)),
      options: [S.true || 'True', S.false || 'False'],
      correct: truth ? 0 : 1,
      explanation: str(first(p.explanation, p.feedback)),
      keys: false,
      row: true,
      answerOf: function (i) {
        return { value: i === 0 };
      },
      indexFromSaved: function (a) {
        var v = toBool(a && typeof a === 'object' ? first(a.value, a.answer) : a);
        return v === null ? null : v ? 0 : 1;
      },
    });
  }

  function renderActivity(block, host, saved) {
    var sub = h('span', { class: 'db-activity__sub' });
    var icon = h('span', { class: 'db-activity__icon' });
    function paint(done) {
      icon.innerHTML = done ? ICON.check : ICON.sparkle;
      sub.textContent = done ? S.completed : block.interactive ? S.tapToStart : S.tapToOpen;
    }
    paint(!!saved);
    host.__dbPaintActivity = paint;
    return h(
      'button',
      {
        type: 'button',
        class: 'db-card db-activity',
        onclick: function () {
          bridge.send({ type: 'open', key: block.key });
        },
      },
      [
        icon,
        h('span', { class: 'db-activity__body' }, [
          h('span', { class: 'db-activity__title', text: block.label || S.activity }),
          sub,
        ]),
        h('span', { class: 'db-activity__chev', html: ICON.chevron }),
      ]
    );
  }

  var RENDERERS = {
    paragraph: renderParagraph,
    text: renderParagraph,
    heading: renderHeading,
    divider: renderDivider,
    callout: renderCallout,
    image: renderImage,
    video: renderVideo,
    audio: renderAudio,
    quiz: renderQuiz,
    mcq: renderQuiz,
    multiple_choice: renderQuiz,
    trueFalse: renderTrueFalse,
    true_false: renderTrueFalse,
  };

  function fillHost(host, block) {
    host.textContent = '';
    host.classList.add('db-host');
    host.setAttribute('data-db-key', block.key);
    host.setAttribute('data-block-render', block.id);
    host.setAttribute('data-db-type', block.type);
    if (block.interactive) host.setAttribute('data-db-interactive', '1');
    var saved = answered[block.key] || null;
    if (saved) setDone(host, saved.correct === true);

    var node = null;
    var render = RENDERERS[block.type];
    if (render) {
      try {
        node = render(block, host, saved);
      } catch (err) {
        console.error('[lesson] block "' + block.id + '" failed', err);
        node = null;
      }
    }
    host.appendChild(node || renderActivity(block, host, saved));
  }

  function mount() {
    var root = document.getElementById('db-lesson');
    if (!root) return { placed: 0, appended: 0 };
    root.innerHTML = typeof data.layoutHtml === 'string' ? data.layoutHtml : '';

    var byId = {};
    blocks.forEach(function (b) {
      byId[String(b.id)] = b;
    });
    var placed = {};
    var placedCount = 0;

    Array.prototype.forEach.call(root.querySelectorAll('[data-block]'), function (host) {
      var id = host.getAttribute('data-block');
      var block = byId[id];
      if (!block) {
        host.classList.add('db-host--missing');
        console.warn('[lesson] no block for placeholder "' + id + '"');
        return;
      }
      if (placed[id]) return;
      placed[id] = true;
      placedCount++;
      fillHost(host, block);
    });

    var leftovers = blocks.filter(function (b) {
      return !placed[String(b.id)];
    });
    if (leftovers.length) {
      var section = h('section', { class: 'db-extra' });
      leftovers.forEach(function (b) {
        var host = h('div', { 'data-block': b.id });
        section.appendChild(host);
        fillHost(host, b);
      });
      root.appendChild(section);
    }
    return { placed: placedCount, appended: leftovers.length };
  }

  function markAnswered(key, isCorrect) {
    var host = hostForKey(String(key));
    if (!host) return false;
    setDone(host, !!isCorrect);
    if (typeof host.__dbPaintActivity === 'function') host.__dbPaintActivity(true);
    return true;
  }

  function scrollToNext() {
    var next = document.querySelector('[data-db-interactive="1"]:not([data-db-done="1"])');
    if (!next) return false;
    if (next.scrollIntoView) {
      next.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'center' });
    }
    replay(next, 'db-flash');
    return true;
  }

  document.addEventListener(
    'click',
    function (e) {
      var a = e.target && e.target.closest ? e.target.closest('a[href]') : null;
      if (!a) return;
      var href = a.getAttribute('href') || '';

      if (href.charAt(0) === '#') {
        e.preventDefault();
        var target = href.length > 1 ? document.getElementById(decodeURIComponent(href.slice(1))) : null;
        if (target && target.scrollIntoView) {
          target.scrollIntoView({ behavior: reduceMotion ? 'auto' : 'smooth', block: 'start' });
        }
        return;
      }

      var url;
      try {
        url = new URL(href, document.baseURI);
      } catch (_) {
        return;
      }
      var lesson = /^\/school\/lessons\/([^/?#]+)\/?$/.exec(url.pathname);
      if (url.origin === location.origin && lesson) {
        e.preventDefault();
        bridge.send({ type: 'lesson', id: decodeURIComponent(lesson[1]) });
        return;
      }
      if (/^(https?|mailto|tel):$/.test(url.protocol)) {
        e.preventDefault();
        bridge.send({ type: 'link', url: url.href });
      }
    },
    true
  );

  window.addEventListener('error', function (e) {
    bridge.send({ type: 'error', message: String(e.message) + ' @' + e.lineno });
  });

  function createBridge() {
    var ready = false;
    var queue = [];
    function inApp() {
      return !!(window.DaybookBridge && typeof window.DaybookBridge.postMessage === 'function');
    }
    function post(msg) {
      try {
        window.DaybookBridge.postMessage(JSON.stringify(msg));
      } catch (err) {
        console.warn('[lesson] bridge failed', err);
      }
    }
    function open() {
      if (ready) return;
      ready = true;
      while (queue.length) post(queue.shift());
    }
    window.addEventListener('flutterInAppWebViewPlatformReady', open);
    var polls = 0;
    var timer = setInterval(function () {
      polls++;
      if (ready || polls > 40) {
        clearInterval(timer);
        return;
      }
      if (polls >= 5 && inApp()) open();
    }, 100);

    return {
      send: function (msg) {
        if (!inApp()) console.log('[lesson] →', JSON.stringify(msg));
        if (ready) post(msg);
        else queue.push(msg);
      },
    };
  }

  function whenSettled(cb) {
    var fired = false;
    function fire() {
      if (fired) return;
      fired = true;
      cb();
    }
    var raf = window.requestAnimationFrame || function (f) { return setTimeout(f, 16); };
    raf(function () {
      raf(function () {
        if (document.fonts && document.fonts.ready) document.fonts.ready.then(fire, fire);
        else fire();
        setTimeout(fire, 1200);
      });
    });
  }

  function boot() {
    var stats = mount();
    window.DaybookLesson = { markAnswered: markAnswered, scrollToNext: scrollToNext, version: 1 };
    whenSettled(function () {
      bridge.send({ type: 'ready', placed: stats.placed, appended: stats.appended });
    });
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();
})();
