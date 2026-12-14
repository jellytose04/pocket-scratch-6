/* Pocket Scratch 6 - small helpers (ES5 only) */
(function (global) {
  'use strict';

  var PS = global.PS = global.PS || {};
  var uidCount = 0;

  function hasClass(node, name) {
    return (' ' + node.className + ' ').indexOf(' ' + name + ' ') > -1;
  }

  function addClass(node, name) {
    if (node && !hasClass(node, name)) {
      node.className = node.className ? node.className + ' ' + name : name;
    }
  }

  function removeClass(node, name) {
    if (!node) { return; }
    var parts = node.className ? node.className.split(/\s+/) : [];
    var out = [];
    for (var i = 0; i < parts.length; i++) {
      if (parts[i] && parts[i] !== name) { out.push(parts[i]); }
    }
    node.className = out.join(' ');
  }

  function toggleClass(node, name, on) {
    if (on) { addClass(node, name); } else { removeClass(node, name); }
  }

  function el(tag, cls, text) {
    var node = document.createElement(tag);
    if (cls) { node.className = cls; }
    if (text !== undefined && text !== null) { node.textContent = String(text); }
    return node;
  }

  function on(node, evt, fn) {
    node.addEventListener(evt, fn, false);
  }

  function stop(e) {
    if (e.preventDefault) { e.preventDefault(); }
    if (e.stopPropagation) { e.stopPropagation(); }
  }

  function point(e) {
    if (e.touches && e.touches.length) { return { x: e.touches[0].clientX, y: e.touches[0].clientY }; }
    if (e.changedTouches && e.changedTouches.length) {
      return { x: e.changedTouches[0].clientX, y: e.changedTouches[0].clientY };
    }
    return { x: e.clientX, y: e.clientY };
  }

  function extend(target, src) {
    var key;
    for (key in src) {
      if (Object.prototype.hasOwnProperty.call(src, key)) { target[key] = src[key]; }
    }
    return target;
  }

  function clone(obj) {
    return JSON.parse(JSON.stringify(obj));
  }

  function uid(prefix) {
    uidCount += 1;
    return (prefix || 'b') + uidCount + '_' + Math.floor(Math.random() * 100000);
  }

  function num(value, fallback) {
    var n = parseFloat(value);
    if (isNaN(n)) { return fallback === undefined ? 0 : fallback; }
    return n;
  }

  function isNumeric(value) {
    if (typeof value === 'number') { return isFinite(value); }
    var s = String(value);
    if (s.trim() === '') { return false; }
    return !isNaN(parseFloat(s)) && isFinite(parseFloat(s));
  }

  function round2(n) {
    return Math.round(n * 100) / 100;
  }

  function truthy(value) {
    if (typeof value === 'number') { return !isNaN(value) && value !== 0; }
    if (value === true) { return true; }
    if (!value) { return false; }
    var s = String(value).toLowerCase();
    return s !== '' && s !== '0' && s !== 'false';
  }

  function normalizeAngle(deg) {
    var d = deg % 360;
    if (d > 180) { d -= 360; }
    if (d < -180) { d += 360; }
    return d;
  }

  function formatValue(value) {
    if (value === undefined || value === null) { return ''; }
    if (typeof value === 'number') {
      if (isFinite(value)) { return String(Math.round(value * 100) / 100); }
      return '0';
    }
    return String(value);
  }

  function debounce(fn, ms) {
    var timer = null;
    return function () {
      var args = arguments;
      var self = this;
      if (timer) { clearTimeout(timer); }
      timer = setTimeout(function () {
        timer = null;
        fn.apply(self, args);
      }, ms);
    };
  }

  function requestFrame(fn) {
    var raf = global.requestAnimationFrame || global.webkitRequestAnimationFrame ||
      global.mozRequestAnimationFrame || global.msRequestAnimationFrame;
    if (raf) { return raf(fn); }
    return setTimeout(function () { fn(Date.now()); }, 16);
  }

  function now() {
    if (global.performance && global.performance.now) { return global.performance.now(); }
    return Date.now();
  }

  function within(rect, x, y, pad) {
    pad = pad || 0;
    return x >= rect.left - pad && x <= rect.right + pad &&
      y >= rect.top - pad && y <= rect.bottom + pad;
  }

  function closestClass(node, name) {
    var n = node;
    while (n && n !== document) {
      if (n.nodeType === 1 && hasClass(n, name)) { return n; }
      n = n.parentNode;
    }
    return null;
  }

  function clearNode(node) {
    while (node.firstChild) { node.removeChild(node.firstChild); }
  }

  PS.util = {
    hasClass: hasClass,
    addClass: addClass,
    removeClass: removeClass,
    toggleClass: toggleClass,
    el: el,
    on: on,
    stop: stop,
    point: point,
    extend: extend,
    clone: clone,
    uid: uid,
    num: num,
    isNumeric: isNumeric,
    round2: round2,
    truthy: truthy,
    normalizeAngle: normalizeAngle,
    formatValue: formatValue,
    debounce: debounce,
    requestFrame: requestFrame,
    now: now,
    within: within,
    closestClass: closestClass,
    clearNode: clearNode
  };
})(window);
