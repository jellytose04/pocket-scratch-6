/* Pocket Scratch 6 - block editor and drag/drop (ES5 only) */
(function (global) {
  'use strict';

  var PS = global.PS = global.PS || {};
  var U = PS.util;
  var B = PS.Blocks;
  var DEFS = B.DEFS;
  var CATEGORIES = B.CATEGORIES;

  var project = null;
  var category = 'motion';
  var paletteEl = null;
  var scriptsEl = null;
  var wrapEl = null;
  var hintEl = null;
  var tabsEl = null;
  var spritesEl = null;
  var dragLayer = null;

  var candidate = null;
  var drag = null;
  var hoverSlot = null;
  var hoverTarget = null;
  var dropLine = null;
  var lastTouch = 0;
  var suppressUntil = 0;
  var changeCallback = null;
  var selectCallback = null;
  var pendingPoint = null;
  var moveRaf = 0;
  var moveOptions = false;

  function toast(message) {
    if (PS.App && PS.App.toast) { PS.App.toast(message); }
  }

  function indexOf(list, item) {
    var i;
    for (i = 0; i < list.length; i++) { if (list[i] === item) { return i; } }
    return -1;
  }

  function contains(parent, node) {
    return parent === node || (parent.contains && parent.contains(node));
  }

  function detectPassive() {
    try {
      var opts = Object.defineProperty({}, 'passive', {
        get: function () { moveOptions = { passive: false }; return false; }
      });
      global.addEventListener('test-passive', null, opts);
      global.removeEventListener('test-passive', null, opts);
    } catch (e) {
      moveOptions = false;
    }
  }

  function currentSprite() {
    if (!project || !project.sprites || !project.sprites.length) { return null; }
    var i;
    for (i = 0; i < project.sprites.length; i++) {
      if (project.sprites[i].id === project.currentSpriteId) { return project.sprites[i]; }
    }
    return project.sprites[0];
  }

  function notifyChange() {
    if (changeCallback) { changeCallback(); }
  }

  function renderSprites() {
    if (!spritesEl || !project) { return; }
    U.clearNode(spritesEl);
    var i;
    for (i = 0; i < project.sprites.length; i++) {
      var sprite = project.sprites[i];
      var chip = U.el('div', 'sprite-chip' + (sprite.id === project.currentSpriteId ? ' active' : ''));
      chip.setAttribute('data-sprite', sprite.id);
      var thumbWrap = U.el('div', 'sprite-thumb-wrap');
      thumbWrap.appendChild(PS.Stage.thumb(sprite));
      chip.appendChild(thumbWrap);
      chip.appendChild(U.el('span', 'sprite-name', sprite.name));
      chip.appendChild(U.el('span', 'sprite-chip-color')).style.background = sprite.color || '#f2a03d';
      chip._spriteId = sprite.id;
      chip.onclick = (function (id) {
        return function () { PS.Editor.selectSprite(id); };
      })(sprite.id);
      spritesEl.appendChild(chip);
    }
  }

  function renderTabs() {
    if (!tabsEl) { return; }
    U.clearNode(tabsEl);
    var i;
    for (i = 0; i < CATEGORIES.length; i++) {
      var cat = CATEGORIES[i];
      var tab = U.el('button', 'cat-tab' + (cat.id === category ? ' active' : ''));
      tab.setAttribute('type', 'button');
      tab.setAttribute('data-cat', cat.id);
      var dot = U.el('span', 'cat-dot');
      dot.style.background = B.categoryColor(cat.id);
      tab.appendChild(dot);
      tab.appendChild(U.el('span', 'cat-name', cat.name));
      tab.appendChild(U.el('span', 'cat-icon', cat.icon));
      tab._cat = cat.id;
      tab.onclick = (function (id) {
        return function () {
          category = id;
          renderTabs();
          renderPalette();
        };
      })(cat.id);
      tabsEl.appendChild(tab);
    }
  }

  function findCategory(id) {
    var i;
    for (i = 0; i < CATEGORIES.length; i++) {
      if (CATEGORIES[i].id === id) { return CATEGORIES[i]; }
    }
    return CATEGORIES[0];
  }

  function optionLabel(part, value, sprite) {
    var opts = B.optionsFor(part, project, sprite);
    var i;
    for (i = 0; i < opts.length; i++) {
      if (String(opts[i].v) === String(value)) { return opts[i].l; }
    }
    return value === undefined ? '' : String(value);
  }

  function renderPalette() {
    if (!paletteEl) { return; }
    U.clearNode(paletteEl);
    var sprite = currentSprite();
    if (!sprite) { return; }
    var cat = findCategory(category);
    var section = U.el('div', 'palette-section');
    var title = U.el('div', 'palette-title');
    var dot = U.el('span', 'palette-title-dot');
    dot.style.background = B.categoryColor(cat.id);
    title.appendChild(dot);
    title.appendChild(U.el('span', 'palette-title-text', cat.name));
    section.appendChild(title);

    if (cat.id === 'variables') {
      var makeBtn = U.el('button', 'make-var', '+ Make a Variable');
      makeBtn.setAttribute('type', 'button');
      makeBtn.onclick = makeVariable;
      section.appendChild(makeBtn);
    }

    var type;
    var count = 0;
    for (type in DEFS) {
      if (!Object.prototype.hasOwnProperty.call(DEFS, type)) { continue; }
      var def = DEFS[type];
      if (def.cat !== cat.id) { continue; }
      count += 1;
      var template = B.makeBlock(type, project, sprite);
      if (!template) { continue; }
      var node = renderBlock(template, sprite, true);
      if (!node) { continue; }
      var row = U.el('div', 'block-row palette-row');
      row.appendChild(node);
      section.appendChild(row);
    }

    if (!count) {
      section.appendChild(U.el('div', 'palette-empty', 'No blocks here yet.'));
    }

    if (cat.id === 'variables' && (!project.vars || !Object.keys(project.vars).length)) {
      section.appendChild(U.el('div', 'palette-note', 'Make a variable to keep score or save a value.'));
    }

    var note = U.el('div', 'palette-note');
    if (cat.id === 'operators' || cat.id === 'sensing' || cat.id === 'variables') {
      note.appendChild(U.el('span', '', 'Round blocks go inside round slots. Drag a stack here to delete it.'));
    } else {
      note.appendChild(U.el('span', '', 'Tap a block to add it. Drag it to place it.'));
    }
    section.appendChild(note);
    paletteEl.appendChild(section);
  }

  function makeVariable() {
    PS.App.prompt({
      title: 'New Variable',
      message: 'Use a word for the variable name.',
      value: 'my variable',
      okText: 'Make',
      onOk: function (value) {
        var name = String(value).replace(/\s+/g, ' ').replace(/^\s+|\s+$/g, '');
        if (!name) { toast('Type a name for the variable.'); return; }
        if (project.vars[name] !== undefined) { toast('That name is already used.'); return; }
        project.vars[name] = 0;
        renderPalette();
        renderScripts();
        notifyChange();
      }
    });
  }

  function iconNode(name) {
    if (name === 'flag') {
      var flag = U.el('span', 'flag-ico');
      flag.appendChild(U.el('span', 'flag-cloth'));
      return flag;
    }
    return U.el('span', 'block-icon', name);
  }

  function renderBlock(block, sprite, paletteMode) {
    if (!block || !DEFS[block.type]) { return null; }
    var def = DEFS[block.type];
    var shape = def.shape || 'stack';
    var node = U.el('div', 'block cat-' + def.cat + ' shape-' + shape);
    node._block = block;
    if (shape === 'reporter' || shape === 'bool') {
      node._isReporter = true;
      U.addClass(node, 'reporter');
    }
    if (shape === 'bool') { U.addClass(node, 'bool'); }
    if (def.branches) { U.addClass(node, 'c-block'); }

    var head = U.el('div', 'block-head');
    var parts = def.parts || [];
    var i;
    for (i = 0; i < parts.length; i++) {
      var part = parts[i];
      if (part.t === 'label') {
        head.appendChild(U.el('span', 'label', part.s));
      } else if (part.t === 'icon') {
        head.appendChild(iconNode(part.s));
      } else if (part.t === 'input') {
        head.appendChild(renderSlot(block, part, sprite, paletteMode));
      }
    }
    node.appendChild(head);

    if (def.branches) {
      for (i = 0; i < def.branches.length; i++) {
        if (i === 1 && def.elseLabel) {
          node.appendChild(U.el('div', 'block-else', 'else'));
        }
        var key = def.branches[i];
        if (!block.branches[key]) { block.branches[key] = []; }
        var list = block.branches[key];
        var branch = U.el('div', 'block-branch');
        var inner = U.el('div', 'branch-inner');
        inner._branchList = list;
        if (!list.length) {
          var placeholder = U.el('div', 'empty-branch');
          placeholder.appendChild(U.el('span', 'empty-branch-text', 'drop blocks here'));
          placeholder._emptyBranch = list;
          inner.appendChild(placeholder);
        } else {
          for (var j = 0; j < list.length; j++) {
            var row = U.el('div', 'block-row');
            var child = renderBlock(list[j], sprite, paletteMode);
            if (child) {
              child._list = list;
              child._listIndex = j;
              row.appendChild(child);
              inner.appendChild(row);
            }
          }
        }
        branch.appendChild(inner);
        node.appendChild(branch);
      }
      node.appendChild(U.el('div', 'block-foot'));
    }

    return node;
  }

  function renderSlot(block, part, sprite, paletteMode) {
    var raw = block.inputs ? block.inputs[part.name] : null;
    var wrap;

    if (part.kind === 'select') {
      wrap = U.el('span', 'slot sel');
      var current = raw && raw.lit !== undefined ? String(raw.lit) : '';
      var opts = B.optionsFor(part, project, sprite);
      if (paletteMode) {
        wrap.appendChild(U.el('span', 'slot-sel-text', optionLabel(part, current, sprite)));
        wrap.appendChild(U.el('span', 'slot-sel-arrow', '\u25BE'));
        return wrap;
      }
      var sel = document.createElement('select');
      sel.className = 'slot-select';
      var found = false;
      var i;
      for (i = 0; i < opts.length; i++) {
        var opt = document.createElement('option');
        opt.value = String(opts[i].v);
        opt.textContent = opts[i].l;
        if (String(opts[i].v) === current) { opt.selected = true; found = true; }
        sel.appendChild(opt);
      }
      if (!found && current !== '') {
        var stale = document.createElement('option');
        stale.value = current;
        stale.textContent = current;
        stale.selected = true;
        sel.appendChild(stale);
      }
      sel._owner = block;
      sel._input = part.name;
      sel.onchange = (function (owner, name, selectNode) {
        return function () {
          owner.inputs[name] = { lit: selectNode.value };
          notifyChange();
        };
      })(block, part.name, sel);
      wrap.appendChild(sel);
      return wrap;
    }

    if (part.kind === 'bool') {
      var hasBoolRep = raw && raw.rep;
      wrap = U.el('span', 'slot bool' + (hasBoolRep ? ' has-rep' : ' empty'));
      if (hasBoolRep) {
        var boolNode = renderBlock(raw.rep, sprite, paletteMode);
        if (boolNode) {
          boolNode._inSlot = {
            owner: block,
            name: part.name,
            defaultLit: part.def !== undefined ? String(part.def) : ''
          };
          wrap.appendChild(boolNode);
        }
      } else if (!paletteMode) {
        wrap._owner = block;
        wrap._input = part.name;
        wrap._kind = 'bool';
        wrap._hasRep = false;
        wrap._editable = false;
      }
      return wrap;
    }

    var hasRep = raw && raw.rep;
    wrap = U.el('span', 'slot ' + (part.kind === 'num' ? 'num' : 'text') + (hasRep ? ' has-rep' : ''));
    if (hasRep) {
      var rep = renderBlock(raw.rep, sprite, paletteMode);
      if (rep) {
        rep._inSlot = {
          owner: block,
          name: part.name,
          defaultLit: part.def !== undefined ? String(part.def) : ''
        };
        wrap.appendChild(rep);
      }
    } else {
      wrap.textContent = raw ? U.formatValue(raw.lit) : '';
      if (!paletteMode) {
        wrap._owner = block;
        wrap._input = part.name;
        wrap._kind = part.kind;
        wrap._hasRep = false;
        wrap._editable = true;
      }
    }
    return wrap;
  }

  function renderScripts() {
    if (!scriptsEl) { return; }
    var sprite = currentSprite();
    var scrollTop = wrapEl ? wrapEl.scrollTop : 0;
    var scrollLeft = wrapEl ? wrapEl.scrollLeft : 0;
    U.clearNode(scriptsEl);
    if (!sprite) { return; }

    var stacks = sprite.scripts || [];
    var i;
    var j;
    for (i = 0; i < stacks.length; i++) {
      var stack = stacks[i];
      if (!stack || !stack.blocks || !stack.blocks.length) { continue; }
      var stackEl = U.el('div', 'stack');
      stackEl.style.left = Math.round(U.num(stack.x, 16)) + 'px';
      stackEl.style.top = Math.round(U.num(stack.y, 16)) + 'px';
      stackEl._stack = stack;
      for (j = 0; j < stack.blocks.length; j++) {
        var row = U.el('div', 'block-row');
        var blockEl = renderBlock(stack.blocks[j], sprite, false);
        if (!blockEl) { continue; }
        blockEl._list = stack.blocks;
        blockEl._listIndex = j;
        row.appendChild(blockEl);
        stackEl.appendChild(row);
      }
      scriptsEl.appendChild(stackEl);
    }

    if (hintEl) {
      hintEl.style.display = stacks.length ? 'none' : 'block';
    }

    var bottom = 520;
    var right = 0;
    var allStacks = scriptsEl.getElementsByClassName('stack');
    for (i = 0; i < allStacks.length; i++) {
      bottom = Math.max(bottom, allStacks[i].offsetTop + allStacks[i].offsetHeight + 120);
      right = Math.max(right, allStacks[i].offsetLeft + allStacks[i].offsetWidth + 140);
    }
    scriptsEl.style.minHeight = bottom + 'px';
    var visibleWidth = wrapEl ? wrapEl.clientWidth : 0;
    scriptsEl.style.minWidth = Math.max(320, visibleWidth, right) + 'px';

    if (wrapEl) {
      wrapEl.scrollTop = scrollTop;
      wrapEl.scrollLeft = scrollLeft;
    }
  }

  function openSlotDialog(slot) {
    var owner = slot._owner;
    var name = slot._input;
    var kind = slot._kind;
    if (!owner) { return; }
    var value = owner.inputs[name] && owner.inputs[name].lit !== undefined ? String(owner.inputs[name].lit) : '';
    PS.App.prompt({
      title: kind === 'num' ? 'Change Number' : 'Change Text',
      message: '',
      value: value,
      onOk: function (newValue) {
        var text = String(newValue);
        if (kind === 'num' && text.replace(/\s/g, '') === '') { text = '0'; }
        owner.inputs[name] = { lit: text };
        renderScripts();
        notifyChange();
      }
    });
  }

  function isInside(node, parent) {
    return typeof parent.contains === 'function' && contains(parent, node);
  }

  function onPointerDown(e) {
    if (!project) { return; }
    var isTouch = e.type === 'touchstart';
    if (!isTouch && Date.now() - lastTouch < 800) { return; }
    if (isTouch) { lastTouch = Date.now(); }
    var target = e.target;
    if (!target) { return; }
    var tag = target.tagName ? target.tagName.toLowerCase() : '';
    if (tag === 'select' || tag === 'option' || tag === 'input' || tag === 'textarea' || tag === 'button') { return; }

    var blockEl = U.closestClass(target, 'block');
    if (!blockEl || !blockEl._block) { return; }
    var source = null;
    if (isInside(blockEl, paletteEl)) { source = 'palette'; }
    else if (isInside(blockEl, scriptsEl)) { source = 'scripts'; }
    if (!source) { return; }

    var slot = U.closestClass(target, 'slot');
    if (slot && source === 'scripts') {
      var nested = null;
      if (blockEl && blockEl._inSlot && contains(slot, blockEl)) { nested = blockEl; }
      if (!nested) { return; }
    }

    if (source === 'scripts' && isTouch && e.preventDefault) { e.preventDefault(); }

    var p = U.point(e);
    var rect = blockEl.getBoundingClientRect();
    candidate = {
      source: source,
      blockEl: blockEl,
      block: blockEl._block,
      startX: p.x,
      startY: p.y,
      grabX: p.x - rect.left,
      grabY: p.y - rect.top,
      isTouch: isTouch
    };
  }

  function onPointerMove(e) {
    if (!candidate && !drag) { return; }
    var p = U.point(e);
    if (!drag) {
      var dx = p.x - candidate.startX;
      var dy = p.y - candidate.startY;
      if (dx * dx + dy * dy < 64) { return; }
      if (candidate.isTouch && candidate.source === 'palette' && Math.abs(dy) > Math.abs(dx) * 1.15) {
        candidate = null;
        return;
      }
      if (e.preventDefault && e.cancelable !== false) { e.preventDefault(); }
      beginDrag(p);
      if (!drag) { return; }
    }
    if (e.preventDefault && e.cancelable !== false) { e.preventDefault(); }
    moveDrag(p);
  }

  function onPointerUp(e) {
    if (drag) {
      finishDrag(U.point(e));
      return;
    }
    if (candidate) {
      if (candidate.source === 'palette') {
        var def = DEFS[candidate.block.type];
        if (def && (def.shape === 'reporter' || def.shape === 'bool')) {
          toast('Drag a round block into a round slot.');
        } else {
          addFromPalette(candidate.block.type);
        }
        suppressUntil = Date.now() + 120;
      }
      candidate = null;
    }
  }

  function onPointerCancel() {
    if (drag) {
      var p = drag.lastPoint || { x: 0, y: 0 };
      finishDrag(p);
    } else {
      candidate = null;
    }
  }

  function beginDrag(p) {
    var sprite = currentSprite();
    if (!candidate || !sprite) { return; }
    var sourceEl = candidate.blockEl;
    var block = sourceEl._block;
    var def = DEFS[block.type];
    if (!def) { candidate = null; return; }
    var isReporter = def.shape === 'reporter' || def.shape === 'bool';
    var d = {
      kind: isReporter ? 'reporter' : 'stack',
      source: candidate.source,
      sprite: sprite,
      blocks: [],
      block: null,
      grabX: candidate.grabX,
      grabY: candidate.grabY,
      hasHat: false,
      el: null,
      lastPoint: p,
      deleted: false
    };

    if (isReporter) {
      if (candidate.source === 'palette') {
        d.block = B.makeBlock(block.type, project, sprite);
      } else {
        var info = sourceEl._inSlot;
        if (!info || !info.owner) { candidate = null; return; }
        info.owner.inputs[info.name] = { lit: info.defaultLit || '' };
        d.block = block;
      }
    } else if (candidate.source === 'palette') {
      d.blocks = [B.makeBlock(block.type, project, sprite)];
    } else {
      var list = sourceEl._list;
      if (!list) { candidate = null; return; }
      var idx = indexOf(list, block);
      if (idx < 0) { candidate = null; return; }
      d.blocks = list.splice(idx);
      cleanupEmptyStacks(sprite);
    }

    if (d.kind === 'stack') {
      if (!d.blocks.length || !d.blocks[0]) { candidate = null; return; }
      var firstDef = DEFS[d.blocks[0].type];
      d.hasHat = !!firstDef && firstDef.shape === 'hat';
    } else if (!d.block) {
      candidate = null;
      return;
    }

    candidate = null;
    drag = d;
    U.addClass(document.body, 'dragging');
    if (d.source === 'scripts') { renderScripts(); }

    var wrap = U.el('div', 'floating');
    if (d.kind === 'reporter') {
      var repNode = renderBlock(d.block, d.sprite, false);
      if (repNode) {
        U.addClass(repNode, 'drag-block');
        wrap.appendChild(repNode);
      }
    } else {
      var i;
      for (i = 0; i < d.blocks.length; i++) {
        var row = U.el('div', 'block-row');
        var node = renderBlock(d.blocks[i], d.sprite, false);
        if (node) {
          U.addClass(node, 'drag-block');
          row.appendChild(node);
          wrap.appendChild(row);
        }
      }
    }
    wrap._ownerDrag = d;
    dragLayer.appendChild(wrap);
    d.el = wrap;
    moveFloating(p);
  }

  function moveDrag(p) {
    if (!drag) { return; }
    drag.lastPoint = p;
    moveFloating(p);
    if (drag.kind === 'stack') {
      pendingPoint = p;
      if (!moveRaf) {
        moveRaf = U.requestFrame(function () {
          moveRaf = 0;
          if (!drag || !pendingPoint) { return; }
          updateStackHover(pendingPoint);
        });
      }
    } else {
      updateSlotHover(p);
    }
    updateTrashHover(p, drag.kind === 'stack');
  }

  function moveFloating(p) {
    if (!drag || !drag.el) { return; }
    drag.el.style.left = Math.round(p.x - drag.grabX) + 'px';
    drag.el.style.top = Math.round(p.y - drag.grabY) + 'px';
  }

  function updateTrashHover(p, active) {
    var over = active && U.within(paletteEl.getBoundingClientRect(), p.x, p.y);
    U.toggleClass(paletteEl, 'trash-hover', !!over);
  }

  function updateStackHover(p) {
    if (!drag) { return; }
    var target = null;
    var overPalette = U.within(paletteEl.getBoundingClientRect(), p.x, p.y);
    if (!overPalette) { target = findStackTarget(p.x, p.y); }
    hoverTarget = target;
    if (target) { showDropLine(target); } else { hideDropLine(); }
  }

  function updateSlotHover(p) {
    if (!drag || !drag.block) { return; }
    var best = findSlot(p.x, p.y, drag.block);
    if (best !== hoverSlot) {
      if (hoverSlot) { U.removeClass(hoverSlot, 'slot-drop'); }
      hoverSlot = best;
      if (hoverSlot) { U.addClass(hoverSlot, 'slot-drop'); }
    }
  }

  function findSlot(px, py, reporterBlock) {
    var slots = scriptsEl.getElementsByClassName('slot');
    var best = null;
    var bestD = 46 * 46;
    var def = DEFS[reporterBlock.type];
    var reporterIsBool = def && def.shape === 'bool';
    var i;
    for (i = 0; i < slots.length; i++) {
      var slot = slots[i];
      if (!slot._owner) { continue; }
      var kind = slot._kind;
      if (!kind) { continue; }
      if (slot._hasRep) { continue; }
      if (kind !== 'bool' && kind !== 'num' && kind !== 'text') { continue; }
      if (kind === 'bool' && !reporterIsBool) { continue; }
      var r = slot.getBoundingClientRect();
      var cx = Math.max(r.left, Math.min(px, r.right));
      var cy = Math.max(r.top, Math.min(py, r.bottom));
      var dx = px - cx;
      var dy = py - cy;
      var d = dx * dx + dy * dy;
      if (U.within(r, px, py, 12) && d < bestD) {
        best = slot;
        bestD = d;
      }
    }
    return best;
  }

  function directBlock(child, list) {
    if (!child) { return null; }
    if (U.hasClass(child, 'block-row')) { child = child.firstChild; }
    if (child && U.hasClass(child, 'block') && child._list === list) { return child; }
    return null;
  }

  function collectListTargets(container, list, allowTop, out) {
    var nodes = [];
    var i;
    var j;
    for (i = 0; i < container.children.length; i++) {
      var b = directBlock(container.children[i], list);
      if (b) { nodes.push(b); }
    }
    if (!nodes.length) {
      var placeholder = container.getElementsByClassName('empty-branch')[0] || container;
      addGapTarget(out, list, 0, placeholder, true);
      return;
    }
    if (allowTop) { addGapTarget(out, list, 0, nodes[0], true); }
    for (i = 0; i < nodes.length; i++) {
      addGapTarget(out, list, i + 1, nodes[i], false);
      for (j = 0; j < nodes[i].children.length; j++) {
        var child = nodes[i].children[j];
        if (U.hasClass(child, 'block-branch') && child.firstChild) {
          collectListTargets(child.firstChild, child.firstChild._branchList || [], true, out);
        }
      }
    }
  }

  function addGapTarget(out, list, index, refEl, isTop) {
    var r = refEl.getBoundingClientRect();
    out.push({
      list: list,
      index: index,
      x: r.left,
      y: isTop ? r.top - 2 : r.bottom + 1,
      width: Math.max(60, r.width)
    });
  }

  function collectTargets() {
    var out = [];
    var stacks = scriptsEl.getElementsByClassName('stack');
    var i;
    for (i = 0; i < stacks.length; i++) {
      var stackEl = stacks[i];
      if (!stackEl._stack) { continue; }
      var list = stackEl._stack.blocks;
      var firstDef = list && list[0] ? DEFS[list[0].type] : null;
      collectListTargets(stackEl, list, !(firstDef && firstDef.shape === 'hat'), out);
    }
    return out;
  }

  function findStackTarget(px, py) {
    if (!drag || drag.hasHat) { return null; }
    var targets = collectTargets();
    var best = null;
    var bestD = 130;
    var i;
    for (i = 0; i < targets.length; i++) {
      var t = targets[i];
      var dx = px - (t.x + Math.min(t.width, 200) * 0.32);
      var dy = py - t.y;
      var d = Math.sqrt(dx * dx * 0.6 + dy * dy);
      if (d < bestD) {
        best = t;
        bestD = d;
      }
    }
    return best;
  }

  function showDropLine(target) {
    if (!dropLine) {
      dropLine = U.el('div', 'drop-line');
      scriptsEl.appendChild(dropLine);
    }
    var r = scriptsEl.getBoundingClientRect();
    dropLine.style.display = 'block';
    dropLine.style.left = Math.max(0, target.x - r.left) + 'px';
    dropLine.style.top = Math.max(0, target.y - r.top) + 'px';
    dropLine.style.width = Math.max(70, target.width) + 'px';
  }

  function hideDropLine() {
    if (dropLine) { dropLine.style.display = 'none'; }
  }

  function finishDrag(p) {
    if (!drag) { return; }
    var d = drag;
    var overPalette = U.within(paletteEl.getBoundingClientRect(), p.x, p.y);
    var removed = false;

    if (d.kind === 'stack') {
      var target = overPalette ? null : findStackTarget(p.x, p.y);
      if (overPalette) {
        removed = d.source === 'scripts';
      } else if (target) {
        var args = [target.index, 0];
        var i;
        for (i = 0; i < d.blocks.length; i++) { args.push(d.blocks[i]); }
        target.list.splice.apply(target.list, args);
      } else {
        var lr = scriptsEl.getBoundingClientRect();
        var x = p.x - d.grabX - lr.left;
        var y = p.y - d.grabY - lr.top;
        x = Math.max(6, Math.round(x));
        y = Math.max(6, Math.round(y));
        d.sprite.scripts.push({ id: U.uid('st'), x: x, y: y, blocks: d.blocks });
      }
    } else {
      var slot = overPalette ? null : findSlot(p.x, p.y, d.block);
      if (slot) {
        slot._owner.inputs[slot._input] = { rep: d.block };
      } else if (d.source === 'palette') {
        toast('Drop a round block into a slot.');
      }
    }

    cleanupDrag();
    renderScripts();
    notifyChange();
    if (removed) { toast('Blocks removed.'); }
  }

  function cleanupDrag() {
    if (hoverSlot) { U.removeClass(hoverSlot, 'slot-drop'); }
    hoverSlot = null;
    hoverTarget = null;
    if (dropLine && dropLine.parentNode) { dropLine.parentNode.removeChild(dropLine); }
    dropLine = null;
    U.clearNode(dragLayer);
    U.removeClass(document.body, 'dragging');
    U.removeClass(paletteEl, 'trash-hover');
    drag = null;
    pendingPoint = null;
    if (moveRaf) {
      if (global.cancelAnimationFrame) { global.cancelAnimationFrame(moveRaf); }
      moveRaf = 0;
    }
    suppressUntil = Date.now() + 120;
  }

  function cleanupEmptyStacks(sprite) {
    if (!sprite || !sprite.scripts) { return; }
    var i;
    for (i = sprite.scripts.length - 1; i >= 0; i--) {
      if (!sprite.scripts[i].blocks || !sprite.scripts[i].blocks.length) {
        sprite.scripts.splice(i, 1);
      }
    }
  }

  function nextSpot() {
    var max = 14;
    var stacks = scriptsEl.getElementsByClassName('stack');
    var i;
    for (i = 0; i < stacks.length; i++) {
      max = Math.max(max, stacks[i].offsetTop + stacks[i].offsetHeight + 20);
    }
    return { x: 16, y: Math.round(max) };
  }

  function addFromPalette(type) {
    var sprite = currentSprite();
    if (!sprite) { return; }
    var def = DEFS[type];
    if (!def) { return; }
    var block = B.makeBlock(type, project, sprite);
    if (!block) { return; }
    if (def.shape === 'reporter' || def.shape === 'bool') {
      toast('Drag a round block into a round slot.');
      return;
    }
    var stacks = sprite.scripts || (sprite.scripts = []);
    var last = stacks.length ? stacks[stacks.length - 1] : null;
    var append = false;
    if (def.shape !== 'hat' && last && last.blocks.length) {
      var lastBlock = last.blocks[last.blocks.length - 1];
      var lastDef = DEFS[lastBlock.type];
      append = !lastDef || lastDef.shape !== 'cap';
    }
    if (append) {
      last.blocks.push(block);
    } else {
      var spot = nextSpot();
      stacks.push({ id: U.uid('st'), x: spot.x, y: spot.y, blocks: [block] });
    }
    renderScripts();
    var allStacks = scriptsEl.getElementsByClassName('stack');
    if (allStacks.length && !append) {
      wrapEl.scrollTop = Math.max(0, allStacks[allStacks.length - 1].offsetTop - 8);
    }
    notifyChange();
  }

  function onWorkspaceClick(e) {
    if (Date.now() < suppressUntil) { return; }
    var slot = U.closestClass(e.target, 'slot');
    if (!slot || !slot._editable || !slot._owner) { return; }
    if (e.preventDefault) { e.preventDefault(); }
    openSlotDialog(slot);
  }

  function onKeyDown(e) {
    if (e.keyCode === 27 && drag) {
      onPointerCancel();
    }
  }

  function init(proj, options) {
    project = proj;
    changeCallback = options && options.onChange;
    selectCallback = options && options.onSelect;
    paletteEl = document.getElementById('palette');
    scriptsEl = document.getElementById('scripts');
    wrapEl = document.getElementById('scripts-wrap');
    hintEl = document.getElementById('scripts-hint');
    tabsEl = document.getElementById('categories');
    spritesEl = document.getElementById('sprites');
    dragLayer = document.getElementById('drag-layer');
    detectPassive();
    PS.util.on(paletteEl, 'touchstart', onPointerDown);
    PS.util.on(paletteEl, 'mousedown', onPointerDown);
    PS.util.on(scriptsEl, 'touchstart', onPointerDown);
    PS.util.on(scriptsEl, 'mousedown', onPointerDown);
    PS.util.on(scriptsEl, 'click', onWorkspaceClick);
    PS.util.on(document, 'touchmove', onPointerMove, moveOptions);
    PS.util.on(document, 'mousemove', onPointerMove);
    PS.util.on(document, 'touchend', onPointerUp);
    PS.util.on(document, 'mouseup', onPointerUp);
    PS.util.on(document, 'touchcancel', onPointerCancel);
    PS.util.on(document, 'keydown', onKeyDown);
    U.on(global, 'blur', function () { if (drag) { finishDrag(drag.lastPoint || { x: 0, y: 0 }); } });
    setProject(proj);
  }

  function setProject(p) {
    project = p;
    if (!project.vars) { project.vars = {}; }
    var sprite = currentSprite();
    if (!sprite) {
      project.sprites = project.sprites || [];
    }
    if (!sprite && project.sprites.length) { project.currentSpriteId = project.sprites[0].id; }
    if (sprite) {
      var i;
      for (i = 0; i < project.sprites.length; i++) {
        if (!project.sprites[i].scripts) { project.sprites[i].scripts = []; }
      }
    }
    renderAll();
  }

  function renderAll() {
    if (!project) { return; }
    renderSprites();
    renderTabs();
    renderPalette();
    renderScripts();
  }

  function selectSprite(id) {
    if (!project) { return; }
    var i;
    for (i = 0; i < project.sprites.length; i++) {
      if (project.sprites[i].id === id) {
        project.currentSpriteId = id;
        renderSprites();
        renderScripts();
        renderPalette();
        if (selectCallback) { selectCallback(id); }
        notifyChange();
        return;
      }
    }
  }

  PS.Editor = {
    init: init,
    setProject: setProject,
    renderAll: renderAll,
    renderPalette: renderPalette,
    renderScripts: renderScripts,
    renderSprites: renderSprites,
    selectSprite: selectSprite,
    currentSprite: currentSprite,
    addFromPalette: addFromPalette,
    getCategory: function () { return category; }
  };
})(window);
