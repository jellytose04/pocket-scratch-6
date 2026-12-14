/* Pocket Scratch 6 - app shell, project storage and dialogs (ES5 only) */
(function (global) {
  'use strict';

  var PS = global.PS = global.PS || {};
  var U = PS.util;
  var B = PS.Blocks;

  var STORE_PROJECT = 'pocketscratch6.project';
  var STORE_THEME = 'pocketscratch6.theme';
  var COLORS = ['#f2a03d', '#4C97FF', '#9966FF', '#59C059', '#E05C5C', '#35B5C9'];
  var SHAPES = ['cat', 'ball', 'star', 'box'];

  var project = null;
  var theme = 'scratch';
  var view = 'stage';
  var frameQueued = false;
  var saveTimer = null;
  var toastTimer = null;
  var dialogOpen = false;
  var dialogOk = null;
  var dialogHasInput = false;
  var canvas = null;

  var App = PS.App = {};

  function newSprite(name, shape, color) {
    return {
      id: U.uid('sp'),
      name: name || 'Sprite',
      x: 0,
      y: 0,
      dir: 90,
      size: 100,
      visible: true,
      costume: shape || 'cat',
      costumes: SHAPES.slice(),
      color: color || COLORS[0],
      bubble: null,
      scripts: []
    };
  }

  function blankProject() {
    var cat = newSprite('Cat', 'cat', COLORS[0]);
    return {
      version: 1,
      title: 'Untitled',
      vars: { score: 0 },
      sprites: [cat],
      currentSpriteId: cat.id
    };
  }

  function demoProject() {
    var cat = newSprite('Cat', 'cat', COLORS[0]);
    var ball = newSprite('Ball', 'ball', COLORS[1]);
    ball.x = -120;
    ball.y = 80;
    var p = {
      version: 1,
      title: 'Hello, iOS 6',
      vars: { score: 0 },
      sprites: [cat, ball],
      currentSpriteId: cat.id
    };

    var flag = B.makeBlock('events_whenflag', p, cat);
    var goHome = B.makeBlock('motion_gotoxy', p, cat);
    var forever = B.makeBlock('control_forever', p, cat);
    var move = B.makeBlock('motion_move', p, cat);
    var turn = B.makeBlock('motion_turnright', p, cat);
    var bounce = B.makeBlock('motion_bounce', p, cat);
    forever.branches.SUBSTACK.push(move, turn, bounce);
    cat.scripts.push({ id: U.uid('st'), x: 24, y: 24, blocks: [flag, goHome, forever] });

    var catClick = B.makeBlock('events_whenclicked', p, cat);
    var catSay = B.makeBlock('looks_say', p, cat);
    catSay.inputs.MESSAGE = { lit: 'Meow! Tap the green flag.' };
    cat.scripts.push({ id: U.uid('st'), x: 24, y: 280, blocks: [catClick, catSay] });

    var ballClick = B.makeBlock('events_whenclicked', p, ball);
    var changeScore = B.makeBlock('data_changevar', p, ball);
    var ballSay = B.makeBlock('looks_say', p, ball);
    var join = B.makeBlock('operators_join', p, ball);
    var score = B.makeBlock('data_var', p, ball);
    join.inputs.A = { lit: 'Score: ' };
    join.inputs.B = { rep: score };
    ballSay.inputs.MESSAGE = { rep: join };
    ball.scripts.push({ id: U.uid('st'), x: 24, y: 24, blocks: [ballClick, changeScore, ballSay] });

    return p;
  }

  function normalizeProject(raw) {
    if (!raw || typeof raw !== 'object') { return null; }
    if (Object.prototype.toString.call(raw.sprites) !== '[object Array]') { return null; }
    var sprites = [];
    var i;
    var j;
    for (i = 0; i < raw.sprites.length; i++) {
      var rs = raw.sprites[i];
      if (!rs || typeof rs !== 'object') { continue; }
      var costumes = [];
      var rawCostumes = rs.costumes;
      if (Object.prototype.toString.call(rawCostumes) === '[object Array]') {
        for (j = 0; j < rawCostumes.length; j++) {
          if (SHAPES.indexOf(rawCostumes[j]) >= 0 && costumes.indexOf(rawCostumes[j]) < 0) {
            costumes.push(rawCostumes[j]);
          }
        }
      }
      if (!costumes.length) { costumes = SHAPES.slice(); }
      var color = typeof rs.color === 'string' && /^#[0-9a-fA-F]{6}$/.test(rs.color) ? rs.color : COLORS[i % COLORS.length];
      var sprite = {
        id: typeof rs.id === 'string' && rs.id ? rs.id : U.uid('sp'),
        name: typeof rs.name === 'string' && rs.name ? rs.name : 'Sprite ' + (i + 1),
        x: U.num(rs.x, 0),
        y: U.num(rs.y, 0),
        dir: U.num(rs.dir, 90),
        size: Math.max(10, Math.min(300, U.num(rs.size, 100))),
        visible: rs.visible !== false,
        costume: costumes.indexOf(rs.costume) >= 0 ? rs.costume : costumes[0],
        costumes: costumes,
        color: color,
        bubble: null,
        scripts: []
      };
      if (Object.prototype.toString.call(rs.scripts) === '[object Array]') {
        for (j = 0; j < rs.scripts.length; j++) {
          var stack = B.sanitizeStack(rs.scripts[j]);
          if (stack) { sprite.scripts.push(stack); }
        }
      }
      sprites.push(sprite);
    }
    if (!sprites.length) { return null; }
    var vars = {};
    if (raw.vars && typeof raw.vars === 'object') {
      var key;
      for (key in raw.vars) {
        if (Object.prototype.hasOwnProperty.call(raw.vars, key)) {
          var val = raw.vars[key];
          if (typeof val === 'number' || typeof val === 'string' || typeof val === 'boolean') {
            vars[key] = val;
          }
        }
      }
    }
    var current = raw.currentSpriteId;
    var found = false;
    for (i = 0; i < sprites.length; i++) { if (sprites[i].id === current) { found = true; } }
    if (!found) { current = sprites[0].id; }
    var title = typeof raw.title === 'string' && raw.title ? raw.title : 'Untitled';
    return {
      version: 1,
      title: title,
      vars: vars,
      sprites: sprites,
      currentSpriteId: current
    };
  }

  function loadProject() {
    try {
      var raw = global.localStorage ? global.localStorage.getItem(STORE_PROJECT) : null;
      if (!raw) { return null; }
      return normalizeProject(JSON.parse(raw));
    } catch (e) {
      return null;
    }
  }

  function loadTheme() {
    try {
      var t = global.localStorage ? global.localStorage.getItem(STORE_THEME) : null;
      return t === 'ios6' ? 'ios6' : 'scratch';
    } catch (e) {
      return 'scratch';
    }
  }

  function projectData() {
    return {
      version: 1,
      title: project.title,
      vars: project.vars,
      sprites: project.sprites,
      currentSpriteId: project.currentSpriteId
    };
  }

  function saveNow(announce) {
    try {
      if (!global.localStorage) { throw new Error('no storage'); }
      global.localStorage.setItem(STORE_PROJECT, JSON.stringify(projectData()));
      if (announce) { toast('Project saved on this device.'); }
    } catch (e) {
      if (announce) { toast('Could not save. Device storage may be full.'); }
    }
  }

  function markDirty() {
    if (saveTimer) { clearTimeout(saveTimer); }
    saveTimer = setTimeout(function () {
      saveTimer = null;
      saveNow(false);
    }, 500);
  }

  App.markDirty = markDirty;
  App.save = function (announce) { saveNow(!!announce); };
  App.getProject = function () { return project; };
  App.drawStage = function () { PS.Stage.render(project); };
  App.requestDraw = function () { drawStage(); };

  function toast(message) {
    var node = document.getElementById('toast');
    if (!node) { return; }
    node.textContent = message;
    node.className = 'toast show';
    if (toastTimer) { clearTimeout(toastTimer); }
    toastTimer = setTimeout(function () {
      node.className = 'toast';
      toastTimer = null;
    }, 2300);
  }
  App.toast = toast;

  function drawStage() {
    PS.Stage.render(project);
  }

  function ensureLoop() {
    if (frameQueued) { return; }
    frameQueued = true;
    U.requestFrame(frame);
  }

  function frame(timestamp) {
    frameQueued = false;
    var time = typeof timestamp === 'number' ? timestamp : U.now();
    if (PS.Runtime.isRunning()) { PS.Runtime.tick(time); }
    drawStage();
    if (PS.Runtime.isRunning()) {
      ensureLoop();
    } else {
      U.removeClass(document.body, 'running');
    }
  }

  function startProject() {
    PS.Runtime.start(project);
    U.addClass(document.body, 'running');
    drawStage();
    ensureLoop();
  }

  function stopProject() {
    PS.Runtime.stop();
    U.removeClass(document.body, 'running');
    drawStage();
  }

  function setTitle() {
    var titleEl = document.getElementById('stage-title');
    if (titleEl) { titleEl.textContent = project.title || 'Untitled'; }
  }

  function applyTheme(next) {
    theme = next === 'ios6' ? 'ios6' : 'scratch';
    U.removeClass(document.body, 'theme-ios6');
    U.removeClass(document.body, 'theme-scratch');
    U.addClass(document.body, 'theme-' + theme);
    var segs = document.querySelectorAll('#theme-switch .seg');
    var i;
    for (i = 0; i < segs.length; i++) {
      U.toggleClass(segs[i], 'active', segs[i].getAttribute('data-theme') === theme);
      segs[i].setAttribute('aria-pressed', segs[i].getAttribute('data-theme') === theme ? 'true' : 'false');
    }
    try {
      if (global.localStorage) { global.localStorage.setItem(STORE_THEME, theme); }
    } catch (e) { /* ignore */ }
    drawStage();
  }

  function setView(next) {
    view = next === 'code' ? 'code' : 'stage';
    var layout = document.querySelector('.layout');
    if (!layout) { return; }
    U.toggleClass(layout, 'show-stage', view === 'stage');
    U.toggleClass(layout, 'show-code', view === 'code');
    var items = document.querySelectorAll('#tabbar .tab-item');
    var i;
    for (i = 0; i < items.length; i++) {
      U.toggleClass(items[i], 'active', items[i].getAttribute('data-view') === view);
    }
    if (view === 'stage') { drawStage(); }
    if (global.scrollTo) { global.scrollTo(0, 0); }
  }

  function openDialog(options) {
    var backdrop = document.getElementById('dialog-backdrop');
    var titleEl = document.getElementById('dialog-title');
    var messageEl = document.getElementById('dialog-message');
    var field = document.getElementById('dialog-field');
    var buttons = document.getElementById('dialog-buttons');
    var input = null;
    if (!backdrop) { return; }
    closeDialog();

    titleEl.textContent = options.title || '';
    if (options.message) {
      messageEl.textContent = options.message;
      messageEl.style.display = 'block';
    } else {
      messageEl.textContent = '';
      messageEl.style.display = 'none';
    }

    dialogHasInput = options.type !== 'confirm';
    if (dialogHasInput) {
      field.style.display = 'block';
      U.clearNode(field);
      input = document.createElement('input');
      input.type = 'text';
      input.id = 'dialog-input';
      input.className = 'dialog-input';
      input.setAttribute('autocomplete', 'off');
      input.setAttribute('autocorrect', 'off');
      input.setAttribute('autocapitalize', 'off');
      input.value = options.value !== undefined && options.value !== null ? String(options.value) : '';
      field.appendChild(input);
    } else {
      field.style.display = 'none';
      U.clearNode(field);
    }

    U.clearNode(buttons);
    if (options.cancelText !== null) {
      var cancel = U.el('button', 'dialog-btn dialog-cancel', options.cancelText || 'Cancel');
      cancel.setAttribute('type', 'button');
      cancel.onclick = function () { closeDialog(); };
      buttons.appendChild(cancel);
    }
    var ok = U.el('button', 'dialog-btn dialog-ok' + (options.danger ? ' danger' : ''), options.okText || 'OK');
    ok.setAttribute('type', 'button');
    ok.onclick = function () { submitDialog(); };
    buttons.appendChild(ok);

    dialogOk = function () {
      var value = input ? input.value : '';
      if (options.required && !String(value).replace(/^\s+|\s+$/g, '')) {
        toast('Type a value first.');
        if (input) { input.focus(); }
        return;
      }
      closeDialog();
      if (options.onOk) { options.onOk(value); }
    };

    dialogOpen = true;
    backdrop.style.display = 'block';
    U.addClass(document.body, 'modal-open');
    if (input) {
      setTimeout(function () {
        try {
          input.focus();
          input.setSelectionRange(0, input.value.length);
        } catch (e) { /* ignore */ }
      }, 60);
      input.onkeydown = function (e) {
        if (e.keyCode === 13) { e.preventDefault(); submitDialog(); }
      };
    }
    setTimeout(function () {
      var d = document.getElementById('dialog');
      if (d && d.scrollIntoView) {
        try { d.scrollIntoView(true); } catch (e) { /* ignore */ }
      }
    }, 80);
  }

  function submitDialog() {
    if (dialogOpen && dialogOk) { dialogOk(); }
  }

  function closeDialog() {
    var backdrop = document.getElementById('dialog-backdrop');
    if (backdrop) { backdrop.style.display = 'none'; }
    dialogOpen = false;
    dialogOk = null;
    dialogHasInput = false;
    U.removeClass(document.body, 'modal-open');
  }

  App.prompt = function (options) {
    options = options || {};
    options.type = 'prompt';
    openDialog(options);
  };

  App.confirm = function (options) {
    options = options || {};
    options.type = 'confirm';
    openDialog(options);
  };

  function addSprite() {
    var n = project.sprites.length + 1;
    var name = 'Sprite' + n;
    var used = {};
    var i;
    for (i = 0; i < project.sprites.length; i++) { used[project.sprites[i].name] = true; }
    while (used[name]) { n += 1; name = 'Sprite' + n; }
    var sprite = newSprite(name, SHAPES[(project.sprites.length + 1) % SHAPES.length], COLORS[project.sprites.length % COLORS.length]);
    sprite.x = Math.round(-80 + Math.random() * 160);
    sprite.y = Math.round(-50 + Math.random() * 100);
    project.sprites.push(sprite);
    project.currentSpriteId = sprite.id;
    PS.Editor.renderAll();
    drawStage();
    markDirty();
    toast('Added ' + name + '.');
  }

  function deleteSprite() {
    if (project.sprites.length <= 1) {
      toast('Keep at least one sprite.');
      return;
    }
    var sprite = PS.Editor.currentSprite();
    App.confirm({
      title: 'Delete Sprite',
      message: 'Delete "' + sprite.name + '"? Its blocks will be removed.',
      okText: 'Delete',
      danger: true,
      onOk: function () {
        stopProject();
        var i;
        for (i = 0; i < project.sprites.length; i++) {
          if (project.sprites[i].id === sprite.id) {
            project.sprites.splice(i, 1);
            break;
          }
        }
        project.currentSpriteId = project.sprites[0].id;
        PS.Editor.renderAll();
        drawStage();
        markDirty();
        toast('Sprite deleted.');
      }
    });
  }

  function renameProject() {
    App.prompt({
      title: 'Project Name',
      value: project.title,
      okText: 'Rename',
      onOk: function (value) {
        var name = String(value).replace(/^\s+|\s+$/g, '');
        if (!name) { name = 'Untitled'; }
        project.title = name;
        setTitle();
        markDirty();
      }
    });
  }

  function newProject() {
    App.confirm({
      title: 'New Project',
      message: 'Start over with one cat and empty scripts? This replaces the project saved on this device.',
      okText: 'New',
      danger: true,
      onOk: function () {
        stopProject();
        project = blankProject();
        PS.Runtime.setProject(project);
        PS.Editor.setProject(project);
        setTitle();
        applyTheme(theme);
        setView('stage');
        drawStage();
        saveNow(false);
        toast('New project ready.');
      }
    });
  }

  function stagePoint(evt) {
    var rect = canvas.getBoundingClientRect();
    var p = U.point(evt);
    return {
      x: (p.x - rect.left) * PS.Stage.WIDTH / rect.width,
      y: (p.y - rect.top) * PS.Stage.HEIGHT / rect.height
    };
  }

  function keyName(e) {
    var k = e.key;
    var map = {
      ArrowUp: 'up', ArrowDown: 'down', ArrowLeft: 'left', ArrowRight: 'right',
      Up: 'up', Down: 'down', Left: 'left', Right: 'right'
    };
    if (k) {
      if (k === ' ' || k === 'Spacebar') { return 'space'; }
      if (map[k]) { return map[k]; }
      if (k.length === 1) { return k.toLowerCase(); }
    }
    var c = e.keyCode;
    if (c === 32) { return 'space'; }
    if (c === 37) { return 'left'; }
    if (c === 38) { return 'up'; }
    if (c === 39) { return 'right'; }
    if (c === 40) { return 'down'; }
    if (c >= 65 && c <= 90) { return String.fromCharCode(c).toLowerCase(); }
    return '';
  }

  function bindUI() {
    var flag = document.getElementById('btn-flag');
    var stop = document.getElementById('btn-stop');
    var save = document.getElementById('btn-save');
    var newBtn = document.getElementById('btn-new');
    var addSpriteBtn = document.getElementById('btn-add-sprite');
    var delSpriteBtn = document.getElementById('btn-del-sprite');
    var stageTitle = document.getElementById('stage-title');
    var backdrop = document.getElementById('dialog-backdrop');
    var themeSwitch = document.getElementById('theme-switch');
    var tabbar = document.getElementById('tabbar');

    flag.onclick = startProject;
    stop.onclick = stopProject;
    save.onclick = function () { saveNow(true); };
    newBtn.onclick = newProject;
    addSpriteBtn.onclick = addSprite;
    delSpriteBtn.onclick = deleteSprite;
    stageTitle.onclick = renameProject;

    if (themeSwitch) {
      U.on(themeSwitch, 'click', function (e) {
        var seg = U.closestClass(e.target, 'seg');
        if (!seg) { return; }
        applyTheme(seg.getAttribute('data-theme'));
      });
    }

    if (tabbar) {
      U.on(tabbar, 'click', function (e) {
        var item = U.closestClass(e.target, 'tab-item');
        if (!item) { return; }
        setView(item.getAttribute('data-view'));
      });
    }

    if (backdrop) {
      U.on(backdrop, 'click', function (e) {
        if (e.target === backdrop) { closeDialog(); }
      });
    }

    U.on(document, 'keydown', function (e) {
      if (!dialogOpen) { return; }
      if (e.keyCode === 27) { closeDialog(); return; }
      if (e.keyCode === 13 && !dialogHasInput) { submitDialog(); }
    });

    U.on(canvas, 'mousemove', function (e) {
      var p = stagePoint(e);
      PS.Runtime.setMouse(p.x - PS.Stage.WIDTH / 2, PS.Stage.HEIGHT / 2 - p.y);
    });
    U.on(canvas, 'touchstart', function (e) {
      var p = stagePoint(e);
      PS.Runtime.setMouse(p.x - PS.Stage.WIDTH / 2, PS.Stage.HEIGHT / 2 - p.y);
    });
    U.on(canvas, 'click', function (e) {
      var p = stagePoint(e);
      PS.Runtime.setMouse(p.x - PS.Stage.WIDTH / 2, PS.Stage.HEIGHT / 2 - p.y);
      var sprite = PS.Stage.hitTest(project, p.x, p.y);
      if (!sprite) { return; }
      PS.Editor.selectSprite(sprite.id);
      PS.Runtime.clickSprite(sprite.id);
      drawStage();
      ensureLoop();
    });

    U.on(document, 'keydown', function (e) {
      if (dialogOpen) { return; }
      var active = document.activeElement;
      var tag = active && active.tagName ? active.tagName.toLowerCase() : '';
      if (tag === 'input' || tag === 'textarea' || tag === 'select') { return; }
      var name = keyName(e);
      if (!name) { return; }
      if (e.preventDefault) { e.preventDefault(); }
      var started = PS.Runtime.pressKey(name);
      if (started) { ensureLoop(); }
    });
    U.on(document, 'keyup', function (e) {
      var name = keyName(e);
      if (name) { PS.Runtime.releaseKey(name); }
    });

    U.on(document, 'keydown', function (e) {
      if ((e.ctrlKey || e.metaKey) && (e.keyCode === 83 || e.keyCode === 115)) {
        if (e.preventDefault) { e.preventDefault(); }
        saveNow(true);
      }
    });

    U.on(global, 'pagehide', function () { saveNow(false); });
    U.on(global, 'beforeunload', function () { saveNow(false); });
    U.on(global, 'pageshow', function () { drawStage(); });
    U.on(global, 'blur', function () {
      if (dialogOpen && !dialogHasInput) { return; }
    });
  }

  function boot() {
    var loaded = loadProject();
    project = loaded || demoProject();
    theme = loadTheme();
    canvas = document.getElementById('stage');
    PS.Stage.init(canvas);
    applyTheme(theme);
    PS.Runtime.setProject(project);
    PS.Editor.init(project, {
      onChange: markDirty,
      onSelect: function () { drawStage(); }
    });
    bindUI();
    setTitle();
    setView('stage');
    drawStage();
    if (!loaded) {
      /* The demo starts idle; give one small hint without an alert. */
      setTimeout(function () { toast('Tap the green flag to run the demo.'); }, 700);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot, false);
  } else {
    boot();
  }
})(window);
