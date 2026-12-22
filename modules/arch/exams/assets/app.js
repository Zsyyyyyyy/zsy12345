/* 综合知识做题：作答判分、展开答案/解析、本地进度 */
(function () {
  var quiz = document.querySelector('.quiz');
  if (!quiz) return;
  var KEY = 'arch-exam:' + (document.body.getAttribute('data-slug') || location.pathname);
  var qs = Array.prototype.slice.call(quiz.querySelectorAll('.q'));
  var state = {};
  try { state = JSON.parse(localStorage.getItem(KEY) || '{}') || {}; } catch (e) { state = {}; }

  function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (e) {} }

  function apply(q) {
    var i = q.getAttribute('data-i');
    var st = state[i];
    var ans = (q.getAttribute('data-a') || '').split('').filter(Boolean);
    q.classList.toggle('revealed', !!st);
    var opts = Array.prototype.slice.call(q.querySelectorAll('.opt'));
    opts.forEach(function (b) {
      b.classList.remove('correct', 'wrong');
      b.disabled = !!st;
      if (st) {
        var k = b.getAttribute('data-k');
        if (ans.indexOf(k) > -1) b.classList.add('correct');
        if (st.pick && ans.length && ans.indexOf(st.pick) === -1 && st.pick === k) b.classList.add('wrong');
      }
    });
  }

  function progress() {
    var n = 0, right = 0, total = qs.filter(function (q) { return q.getAttribute('data-judge') === '1'; }).length;
    qs.forEach(function (q) {
      var st = state[q.getAttribute('data-i')];
      if (!st || !st.pick || q.getAttribute('data-judge') !== '1') return;
      n++;
      if (st.pick === q.getAttribute('data-a')) right++;
    });
    var el = document.getElementById('prog');
    if (el) el.textContent = '已答 ' + n + ' / ' + total + (n ? ' · 正确 ' + right + '（' + Math.round(right * 100 / n) + '%）' : '');
  }

  qs.forEach(function (q) {
    var i = q.getAttribute('data-i');
    Array.prototype.slice.call(q.querySelectorAll('.opt')).forEach(function (b) {
      b.addEventListener('click', function () {
        if (state[i]) return;
        state[i] = { pick: b.getAttribute('data-k') };
        save(); apply(q); progress();
      });
    });
    var rb = q.querySelector('.reveal-btn');
    if (rb) rb.addEventListener('click', function () {
      if (!state[i]) { state[i] = { pick: null, reveal: true }; save(); apply(q); progress(); }
    });
  });

  var showAll = document.getElementById('showAll');
  if (showAll) showAll.addEventListener('click', function () {
    qs.forEach(function (q) {
      var i = q.getAttribute('data-i');
      if (!state[i]) state[i] = { pick: null, reveal: true };
    });
    save(); qs.forEach(apply);
  });
  var hideAll = document.getElementById('hideAll');
  if (hideAll) hideAll.addEventListener('click', function () {
    Object.keys(state).forEach(function (k) { if (!state[k] || !state[k].pick) delete state[k]; });
    save(); qs.forEach(apply);
  });
  var resetBtn = document.getElementById('resetBtn');
  if (resetBtn) resetBtn.addEventListener('click', function () {
    state = {}; try { localStorage.removeItem(KEY); } catch (e) {}
    qs.forEach(apply); progress();
  });

  qs.forEach(apply);
  progress();
})();
