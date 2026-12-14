/* Pocket Scratch 6 - stage renderer (ES5 only) */
(function (global) {
  'use strict';

  var PS = global.PS = global.PS || {};
  var U = PS.util;
  var W = 480;
  var H = 360;
  var canvas = null;
  var ctx = null;
  var dpr = 1;

  function init(c) {
    canvas = c;
    dpr = global.devicePixelRatio || 1;
    if (dpr > 2) { dpr = 2; }
    if (dpr < 1) { dpr = 1; }
    canvas.width = Math.round(W * dpr);
    canvas.height = Math.round(H * dpr);
    ctx = canvas.getContext('2d');
  }

  function isIOS6Theme() {
    return typeof document !== 'undefined' && document.body &&
      U.hasClass(document.body, 'theme-ios6');
  }

  function render(project) {
    if (!ctx || !project) { return; }
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    var grad = ctx.createLinearGradient(0, 0, 0, H);
    if (isIOS6Theme()) {
      grad.addColorStop(0, '#fdfbf4');
      grad.addColorStop(1, '#f3ecdc');
    } else {
      grad.addColorStop(0, '#ffffff');
      grad.addColorStop(1, '#f4f8ff');
    }
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, W, H);

    var sprites = project.sprites || [];
    var i;
    for (i = 0; i < sprites.length; i++) {
      if (sprites[i].visible !== false) { drawSprite(sprites[i]); }
    }
    for (i = 0; i < sprites.length; i++) {
      if (sprites[i].visible !== false && sprites[i].bubble) { drawBubble(sprites[i]); }
    }
  }

  function drawSprite(sprite) {
    var scale = U.num(sprite.size, 100) / 100;
    if (scale <= 0) { return; }
    ctx.save();
    ctx.translate(W / 2 + U.num(sprite.x, 0), H / 2 - U.num(sprite.y, 0));
    ctx.rotate((U.num(sprite.dir, 90) - 90) * Math.PI / 180);
    ctx.scale(scale * 1.2, scale * 1.2);
    drawShape(ctx, sprite.costume || 'cat', sprite.color || '#f2a03d');
    ctx.restore();
  }

  function shapeStarPath(g, outer, inner) {
    var i;
    g.beginPath();
    for (i = 0; i < 10; i++) {
      var r = i % 2 === 0 ? outer : inner;
      var a = -Math.PI / 2 + i * Math.PI / 5;
      var x = Math.cos(a) * r;
      var y = Math.sin(a) * r;
      if (i === 0) { g.moveTo(x, y); } else { g.lineTo(x, y); }
    }
    g.closePath();
  }

  function drawCat(g, color) {
    var dark = shade(color, -0.22);
    var light = shade(color, 0.28);
    var pink = '#f2a0ac';

    /* tail */
    g.strokeStyle = dark;
    g.lineWidth = 8;
    g.lineCap = 'round';
    g.beginPath();
    g.moveTo(-16, 12);
    g.quadraticCurveTo(-44, 16, -38, -10);
    g.stroke();

    /* back legs and body */
    g.fillStyle = color;
    ellipse(g, -2, 17, 20, 10);
    g.fill();
    ellipse(g, -6, 7, 17, 18);
    g.fill();

    /* chest patch */
    g.fillStyle = light;
    ellipse(g, 5, 9, 9, 12);
    g.fill();

    /* head */
    g.fillStyle = color;
    circle(g, 14, -12, 16);
    g.fill();

    /* ears */
    g.beginPath();
    g.moveTo(2, -22);
    g.lineTo(3, -36);
    g.lineTo(13, -27);
    g.closePath();
    g.fill();
    g.beginPath();
    g.moveTo(19, -28);
    g.lineTo(28, -36);
    g.lineTo(29, -21);
    g.closePath();
    g.fill();

    /* inner ears */
    g.fillStyle = pink;
    g.beginPath();
    g.moveTo(5, -25);
    g.lineTo(5.5, -32);
    g.lineTo(10, -27.5);
    g.closePath();
    g.fill();
    g.fillStyle = pink;
    g.beginPath();
    g.moveTo(22, -28);
    g.lineTo(26.5, -31.5);
    g.lineTo(26.5, -24);
    g.closePath();
    g.fill();

    /* muzzle */
    g.fillStyle = '#fff6ec';
    ellipse(g, 16, -4, 9, 6);
    g.fill();

    /* eyes */
    g.fillStyle = '#ffffff';
    ellipse(g, 8.5, -14, 4.2, 5);
    g.fill();
    ellipse(g, 20, -14, 4.2, 5);
    g.fill();
    g.fillStyle = '#2b2b2b';
    ellipse(g, 9.6, -14, 1.7, 3.2);
    g.fill();
    ellipse(g, 21.1, -14, 1.7, 3.2);
    g.fill();
    g.fillStyle = '#ffffff';
    circle(g, 10.3, -15.4, 0.9);
    g.fill();
    circle(g, 21.8, -15.4, 0.9);
    g.fill();

    /* nose */
    g.fillStyle = pink;
    g.beginPath();
    g.moveTo(13.2, -5.4);
    g.lineTo(17.6, -5.4);
    g.lineTo(15.4, -2.4);
    g.closePath();
    g.fill();

    /* mouth */
    g.strokeStyle = '#8b5a3c';
    g.lineWidth = 1.2;
    g.lineCap = 'round';
    g.beginPath();
    g.moveTo(15.4, -2.3);
    g.lineTo(15.4, -0.8);
    g.quadraticCurveTo(12.8, 1.5, 11.2, -0.2);
    g.moveTo(15.4, -0.8);
    g.quadraticCurveTo(18, 1.5, 19.6, -0.2);
    g.stroke();

    /* whiskers */
    g.strokeStyle = '#5f4635';
    g.lineWidth = 0.9;
    g.beginPath();
    g.moveTo(9, -5);
    g.lineTo(-2, -7);
    g.moveTo(9, -3);
    g.lineTo(-1, -1);
    g.moveTo(22, -5);
    g.lineTo(32, -8);
    g.moveTo(22, -3);
    g.lineTo(32, -1);
    g.stroke();

    /* front paws */
    g.fillStyle = light;
    ellipse(g, 1, 22, 9, 6);
    g.fill();
    ellipse(g, 10, 22, 8, 6);
    g.fill();
    g.strokeStyle = dark;
    g.lineWidth = 1;
    g.beginPath();
    g.moveTo(3, 19);
    g.lineTo(3, 23);
    g.moveTo(7, 19);
    g.lineTo(7, 23);
    g.moveTo(12, 19);
    g.lineTo(12, 23);
    g.stroke();
  }

  function drawShape(g, shape, color) {
    var grad;
    if (shape === 'ball') {
      grad = g.createRadialGradient(-9, -11, 2, 0, 0, 30);
      grad.addColorStop(0, shade(color, 0.5));
      grad.addColorStop(0.65, color);
      grad.addColorStop(1, shade(color, -0.25));
      g.fillStyle = grad;
      circle(g, 0, 0, 26);
      g.fill();
      g.strokeStyle = shade(color, -0.32);
      g.lineWidth = 1.5;
      g.stroke();
      g.fillStyle = 'rgba(255,255,255,.55)';
      ellipse(g, -9, -12, 7, 4);
      g.fill();
      g.strokeStyle = 'rgba(255,255,255,.55)';
      g.lineWidth = 2.5;
      g.beginPath();
      g.arc(0, 0, 18, -2.4, -1.2, false);
      g.stroke();
    } else if (shape === 'box') {
      grad = g.createLinearGradient(0, -26, 0, 26);
      grad.addColorStop(0, shade(color, 0.35));
      grad.addColorStop(1, shade(color, -0.15));
      g.fillStyle = grad;
      roundRect(g, -23, -23, 46, 46, 8);
      g.fill();
      g.strokeStyle = shade(color, -0.4);
      g.lineWidth = 1.5;
      g.stroke();
      g.strokeStyle = 'rgba(255,255,255,.6)';
      g.lineWidth = 2;
      g.beginPath();
      g.moveTo(-20, -19);
      g.lineTo(20, -19);
      g.stroke();
      g.fillStyle = 'rgba(255,255,255,.35)';
      g.fillRect(-6, -23, 12, 46);
      g.strokeStyle = 'rgba(0,0,0,.18)';
      g.lineWidth = 1;
      g.beginPath();
      g.moveTo(-6, -23);
      g.lineTo(-6, 23);
      g.moveTo(6, -23);
      g.lineTo(6, 23);
      g.stroke();
    } else if (shape === 'star') {
      grad = g.createLinearGradient(0, -28, 0, 28);
      grad.addColorStop(0, shade(color, 0.4));
      grad.addColorStop(1, shade(color, -0.1));
      g.fillStyle = grad;
      shapeStarPath(g, 28, 12);
      g.fill();
      g.strokeStyle = shade(color, -0.35);
      g.lineWidth = 1.5;
      g.stroke();
      g.fillStyle = 'rgba(255,255,255,.35)';
      shapeStarPath(g, 13, 5.5);
      g.fill();
    } else {
      drawCat(g, color);
    }
  }

  function drawBubble(sprite) {
    var text = String(sprite.bubble.text === undefined ? '' : sprite.bubble.text);
    if (!text) { return; }
    var scale = Math.max(0.1, U.num(sprite.size, 100) / 100);
    var cx = W / 2 + U.num(sprite.x, 0);
    var baseY = H / 2 - U.num(sprite.y, 0) - 36 * scale - 8;
    ctx.save();
    ctx.font = 'bold 12px "Helvetica Neue", Helvetica, Arial, sans-serif';
    var lines = wrapText(text, 180);
    var i;
    var lineW = 0;
    for (i = 0; i < lines.length; i++) { lineW = Math.max(lineW, ctx.measureText(lines[i]).width); }
    var bw = Math.max(48, Math.min(200, lineW + 24));
    var bh = lines.length * 15 + 14;
    var bx = Math.max(4, Math.min(W - bw - 4, cx - bw / 2));
    var by = Math.max(4, baseY - bh);
    var tailX = Math.max(bx + 16, Math.min(bx + bw - 16, cx));
    var tailY = by + bh;

    ctx.shadowColor = 'rgba(0,0,0,.18)';
    ctx.shadowBlur = 4;
    ctx.shadowOffsetY = 2;
    ctx.fillStyle = '#ffffff';
    roundRect(ctx, bx, by, bw, bh, 10);
    ctx.fill();
    ctx.shadowColor = 'transparent';
    ctx.shadowBlur = 0;
    ctx.shadowOffsetY = 0;
    ctx.strokeStyle = '#c8c8c8';
    ctx.lineWidth = 1;
    roundRect(ctx, bx, by, bw, bh, 10);
    ctx.stroke();

    if (sprite.bubble.kind === 'think') {
      ctx.fillStyle = '#ffffff';
      ctx.strokeStyle = '#c8c8c8';
      circle(ctx, tailX, tailY + 5, 4);
      ctx.fill();
      ctx.stroke();
      circle(ctx, tailX - 4, Math.min(tailY + 13, H - 4), 2.4);
      ctx.fill();
    } else {
      ctx.fillStyle = '#ffffff';
      ctx.strokeStyle = '#c8c8c8';
      ctx.beginPath();
      ctx.moveTo(tailX - 6, tailY - 1);
      ctx.lineTo(tailX + 7, tailY - 1);
      ctx.lineTo(tailX, Math.min(tailY + 9, H - 2));
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
    }

    ctx.fillStyle = '#303030';
    ctx.textAlign = 'left';
    ctx.textBaseline = 'top';
    for (i = 0; i < lines.length; i++) {
      ctx.fillText(lines[i], bx + 12, by + 7 + i * 15);
    }
    ctx.restore();
  }

  function wrapText(text, maxWidth) {
    var words = text.replace(/\s+/g, ' ').split(' ');
    var lines = [];
    var line = '';
    var i;
    for (i = 0; i < words.length; i++) {
      var word = words[i];
      var test = line ? line + ' ' + word : word;
      if (ctx.measureText(test).width > maxWidth && line) {
        lines.push(line);
        line = word;
      } else {
        line = test;
      }
      if (ctx.measureText(line).width > maxWidth * 1.6) {
        lines.push(line.substring(0, 26) + '\u2026');
        line = '';
      }
      if (lines.length >= 4) { break; }
    }
    if (line && lines.length < 4) { lines.push(line); }
    if (!lines.length) { lines.push(''); }
    return lines;
  }

  function drawThumb(sprite) {
    var c = document.createElement('canvas');
    var tDpr = 2;
    c.width = 96;
    c.height = 72;
    c.className = 'sprite-thumb';
    var g = c.getContext('2d');
    g.scale(tDpr, tDpr);
    g.save();
    g.translate(24, 20);
    g.rotate((U.num(sprite.dir, 90) - 90) * Math.PI / 180);
    g.scale(0.48, 0.48);
    drawShape(g, sprite.costume || 'cat', sprite.color || '#f2a03d');
    g.restore();
    return c;
  }

  function hitTest(project, px, py) {
    var sprites = project.sprites || [];
    var i;
    for (i = sprites.length - 1; i >= 0; i--) {
      var sp = sprites[i];
      if (sp.visible === false) { continue; }
      var cx = W / 2 + U.num(sp.x, 0);
      var cy = H / 2 - U.num(sp.y, 0);
      var r = radius(sp);
      var dx = px - cx;
      var dy = py - cy;
      if (dx * dx + dy * dy <= r * r) { return sp; }
    }
    return null;
  }

  function radius(sprite) {
    return 36 * Math.max(10, U.num(sprite.size, 100)) / 100;
  }

  function ellipse(g, x, y, rx, ry) {
    g.save();
    g.translate(x, y);
    g.scale(rx, ry);
    g.beginPath();
    g.arc(0, 0, 1, 0, Math.PI * 2, false);
    g.restore();
  }

  function circle(g, x, y, r) {
    g.beginPath();
    g.arc(x, y, r, 0, Math.PI * 2, false);
  }

  function roundRect(g, x, y, w, h, r) {
    g.beginPath();
    g.moveTo(x + r, y);
    g.lineTo(x + w - r, y);
    g.quadraticCurveTo(x + w, y, x + w, y + r);
    g.lineTo(x + w, y + h - r);
    g.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
    g.lineTo(x + r, y + h);
    g.quadraticCurveTo(x, y + h, x, y + h - r);
    g.lineTo(x, y + r);
    g.quadraticCurveTo(x, y, x + r, y);
    g.closePath();
  }

  function shade(hex, amount) {
    var h = String(hex || '#888888').replace('#', '');
    if (h.length === 3) { h = h.charAt(0) + h.charAt(0) + h.charAt(1) + h.charAt(1) + h.charAt(2) + h.charAt(2); }
    var r = parseInt(h.substring(0, 2), 16);
    var g = parseInt(h.substring(2, 4), 16);
    var b = parseInt(h.substring(4, 6), 16);
    if (isNaN(r) || isNaN(g) || isNaN(b)) { r = g = b = 136; }
    var target = amount < 0 ? 0 : 255;
    var pct = Math.abs(amount);
    r = Math.round(r + (target - r) * pct);
    g = Math.round(g + (target - g) * pct);
    b = Math.round(b + (target - b) * pct);
    function toHex(n) { var s = n.toString(16); return s.length < 2 ? '0' + s : s; }
    return '#' + toHex(r) + toHex(g) + toHex(b);
  }

  PS.Stage = {
    WIDTH: W,
    HEIGHT: H,
    init: init,
    render: render,
    hitTest: hitTest,
    radius: radius,
    thumb: drawThumb,
    drawShape: drawShape
  };
})(window);
