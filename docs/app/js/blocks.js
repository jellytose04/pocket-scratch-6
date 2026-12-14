/* Pocket Scratch 6 - block definitions and model helpers (ES5 only) */
(function (global) {
  'use strict';

  var PS = global.PS = global.PS || {};
  var U = PS.util;

  var KEYS = [
    { v: 'space', l: 'space' },
    { v: 'up', l: 'up arrow' },
    { v: 'down', l: 'down arrow' },
    { v: 'left', l: 'left arrow' },
    { v: 'right', l: 'right arrow' },
    { v: 'a', l: 'a' },
    { v: 'b', l: 'b' },
    { v: 'c', l: 'c' },
    { v: 's', l: 's' },
    { v: 'w', l: 'w' }
  ];

  var SOUNDS = [
    { v: 'beep', l: 'beep' },
    { v: 'pop', l: 'pop' }
  ];

  var STOP_MODES = [
    { v: 'all', l: 'all' },
    { v: 'this script', l: 'this script' }
  ];

  var CATEGORIES = [
    { id: 'events', name: 'Events', icon: '\u2691', color: '#FFBF00' },
    { id: 'motion', name: 'Motion', icon: '\u25B6', color: '#4C97FF' },
    { id: 'looks', name: 'Looks', icon: '\u270E', color: '#9966FF' },
    { id: 'sound', name: 'Sound', icon: '\u266A', color: '#CF63CF' },
    { id: 'control', name: 'Control', icon: '\u21BB', color: '#FFAB19' },
    { id: 'sensing', name: 'Sensing', icon: '\u25CE', color: '#5CB1D6' },
    { id: 'operators', name: 'Operators', icon: '\u00F7', color: '#59C059' },
    { id: 'variables', name: 'Variables', icon: 'x', color: '#FF8C1A' }
  ];

  var COLOR = {};
  for (var ci = 0; ci < CATEGORIES.length; ci++) { COLOR[CATEGORIES[ci].id] = CATEGORIES[ci].color; }

  var DEFS = {
    /* ------------------------------------------------------------ events */
    events_whenflag: {
      cat: 'events', shape: 'hat',
      parts: [{ t: 'label', s: 'when' }, { t: 'icon', s: 'flag' }, { t: 'label', s: 'clicked' }]
    },
    events_whenkey: {
      cat: 'events', shape: 'hat',
      parts: [
        { t: 'label', s: 'when' },
        { t: 'input', name: 'KEY', kind: 'select', options: 'keys', def: 'space' },
        { t: 'label', s: 'key pressed' }
      ]
    },
    events_whenclicked: {
      cat: 'events', shape: 'hat',
      parts: [{ t: 'label', s: 'when this sprite clicked' }]
    },

    /* ------------------------------------------------------------ motion */
    motion_move: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'move' },
        { t: 'input', name: 'STEPS', kind: 'num', def: '10' },
        { t: 'label', s: 'steps' }
      ]
    },
    motion_turnright: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'turn \u21BB' },
        { t: 'input', name: 'DEG', kind: 'num', def: '15' },
        { t: 'label', s: 'degrees' }
      ]
    },
    motion_turnleft: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'turn \u21BA' },
        { t: 'input', name: 'DEG', kind: 'num', def: '15' },
        { t: 'label', s: 'degrees' }
      ]
    },
    motion_point: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'point in direction' },
        { t: 'input', name: 'DIR', kind: 'num', def: '90' }
      ]
    },
    motion_gotoxy: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'go to x:' },
        { t: 'input', name: 'X', kind: 'num', def: '0' },
        { t: 'label', s: 'y:' },
        { t: 'input', name: 'Y', kind: 'num', def: '0' }
      ]
    },
    motion_changex: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'change x by' },
        { t: 'input', name: 'DX', kind: 'num', def: '10' }
      ]
    },
    motion_setx: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'set x to' },
        { t: 'input', name: 'X', kind: 'num', def: '0' }
      ]
    },
    motion_changey: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'change y by' },
        { t: 'input', name: 'DY', kind: 'num', def: '10' }
      ]
    },
    motion_sety: {
      cat: 'motion',
      parts: [
        { t: 'label', s: 'set y to' },
        { t: 'input', name: 'Y', kind: 'num', def: '0' }
      ]
    },
    motion_bounce: {
      cat: 'motion',
      parts: [{ t: 'label', s: 'if on edge, bounce' }]
    },
    motion_xpos: { cat: 'motion', shape: 'reporter', parts: [{ t: 'label', s: 'x position' }] },
    motion_ypos: { cat: 'motion', shape: 'reporter', parts: [{ t: 'label', s: 'y position' }] },
    motion_direction: { cat: 'motion', shape: 'reporter', parts: [{ t: 'label', s: 'direction' }] },

    /* ------------------------------------------------------------- looks */
    looks_say: {
      cat: 'looks',
      parts: [
        { t: 'label', s: 'say' },
        { t: 'input', name: 'MESSAGE', kind: 'text', def: 'Hello!' }
      ]
    },
    looks_think: {
      cat: 'looks',
      parts: [
        { t: 'label', s: 'think' },
        { t: 'input', name: 'MESSAGE', kind: 'text', def: 'Hmm...' }
      ]
    },
    looks_show: { cat: 'looks', parts: [{ t: 'label', s: 'show' }] },
    looks_hide: { cat: 'looks', parts: [{ t: 'label', s: 'hide' }] },
    looks_switchcostume: {
      cat: 'looks',
      parts: [
        { t: 'label', s: 'switch costume to' },
        { t: 'input', name: 'COSTUME', kind: 'select', options: 'costumes', def: 'cat' }
      ]
    },
    looks_nextcostume: { cat: 'looks', parts: [{ t: 'label', s: 'next costume' }] },
    looks_changesize: {
      cat: 'looks',
      parts: [
        { t: 'label', s: 'change size by' },
        { t: 'input', name: 'N', kind: 'num', def: '10' }
      ]
    },
    looks_setsize: {
      cat: 'looks',
      parts: [
        { t: 'label', s: 'set size to' },
        { t: 'input', name: 'N', kind: 'num', def: '100' },
        { t: 'label', s: '%' }
      ]
    },
    looks_size: { cat: 'looks', shape: 'reporter', parts: [{ t: 'label', s: 'size' }] },

    /* ------------------------------------------------------------- sound */
    sound_play: {
      cat: 'sound',
      parts: [
        { t: 'label', s: 'play sound' },
        { t: 'input', name: 'SOUND', kind: 'select', options: 'sounds', def: 'beep' }
      ]
    },

    /* ----------------------------------------------------------- control */
    control_wait: {
      cat: 'control',
      parts: [
        { t: 'label', s: 'wait' },
        { t: 'input', name: 'SECS', kind: 'num', def: '1' },
        { t: 'label', s: 'secs' }
      ]
    },
    control_repeat: {
      cat: 'control',
      parts: [
        { t: 'label', s: 'repeat' },
        { t: 'input', name: 'TIMES', kind: 'num', def: '10' }
      ],
      branches: ['SUBSTACK']
    },
    control_forever: {
      cat: 'control',
      parts: [{ t: 'label', s: 'forever' }],
      branches: ['SUBSTACK']
    },
    control_if: {
      cat: 'control',
      parts: [
        { t: 'label', s: 'if' },
        { t: 'input', name: 'COND', kind: 'bool' }
      ],
      branches: ['SUBSTACK']
    },
    control_ifelse: {
      cat: 'control',
      parts: [
        { t: 'label', s: 'if' },
        { t: 'input', name: 'COND', kind: 'bool' }
      ],
      branches: ['SUBSTACK', 'SUBSTACK2'],
      elseLabel: true
    },
    control_stop: {
      cat: 'control', shape: 'cap',
      parts: [
        { t: 'label', s: 'stop' },
        { t: 'input', name: 'MODE', kind: 'select', options: 'stop', def: 'all' }
      ]
    },

    /* ----------------------------------------------------------- sensing */
    sensing_keypressed: {
      cat: 'sensing', shape: 'bool',
      parts: [
        { t: 'label', s: 'key' },
        { t: 'input', name: 'KEY', kind: 'select', options: 'keys', def: 'space' },
        { t: 'label', s: 'pressed?' }
      ]
    },
    sensing_mousex: { cat: 'sensing', shape: 'reporter', parts: [{ t: 'label', s: 'mouse x' }] },
    sensing_mousey: { cat: 'sensing', shape: 'reporter', parts: [{ t: 'label', s: 'mouse y' }] },
    sensing_timer: { cat: 'sensing', shape: 'reporter', parts: [{ t: 'label', s: 'timer' }] },
    sensing_touchingedge: { cat: 'sensing', shape: 'bool', parts: [{ t: 'label', s: 'touching edge?' }] },

    /* --------------------------------------------------------- operators */
    operators_add: {
      cat: 'operators', shape: 'reporter',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'num', def: '1' },
        { t: 'label', s: '+' },
        { t: 'input', name: 'B', kind: 'num', def: '1' },
        { t: 'label', s: ')' }
      ]
    },
    operators_sub: {
      cat: 'operators', shape: 'reporter',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'num', def: '1' },
        { t: 'label', s: '-' },
        { t: 'input', name: 'B', kind: 'num', def: '1' },
        { t: 'label', s: ')' }
      ]
    },
    operators_mul: {
      cat: 'operators', shape: 'reporter',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'num', def: '1' },
        { t: 'label', s: '*' },
        { t: 'input', name: 'B', kind: 'num', def: '1' },
        { t: 'label', s: ')' }
      ]
    },
    operators_div: {
      cat: 'operators', shape: 'reporter',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'num', def: '1' },
        { t: 'label', s: '/' },
        { t: 'input', name: 'B', kind: 'num', def: '1' },
        { t: 'label', s: ')' }
      ]
    },
    operators_random: {
      cat: 'operators', shape: 'reporter',
      parts: [
        { t: 'label', s: 'pick random' },
        { t: 'input', name: 'FROM', kind: 'num', def: '1' },
        { t: 'label', s: 'to' },
        { t: 'input', name: 'TO', kind: 'num', def: '10' }
      ]
    },
    operators_lt: {
      cat: 'operators', shape: 'bool',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'num', def: '1' },
        { t: 'label', s: '<' },
        { t: 'input', name: 'B', kind: 'num', def: '2' },
        { t: 'label', s: ')' }
      ]
    },
    operators_gt: {
      cat: 'operators', shape: 'bool',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'num', def: '1' },
        { t: 'label', s: '>' },
        { t: 'input', name: 'B', kind: 'num', def: '2' },
        { t: 'label', s: ')' }
      ]
    },
    operators_eq: {
      cat: 'operators', shape: 'bool',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'num', def: '1' },
        { t: 'label', s: '=' },
        { t: 'input', name: 'B', kind: 'num', def: '1' },
        { t: 'label', s: ')' }
      ]
    },
    operators_and: {
      cat: 'operators', shape: 'bool',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'bool' },
        { t: 'label', s: 'and' },
        { t: 'input', name: 'B', kind: 'bool' },
        { t: 'label', s: ')' }
      ]
    },
    operators_or: {
      cat: 'operators', shape: 'bool',
      parts: [
        { t: 'label', s: '(' },
        { t: 'input', name: 'A', kind: 'bool' },
        { t: 'label', s: 'or' },
        { t: 'input', name: 'B', kind: 'bool' },
        { t: 'label', s: ')' }
      ]
    },
    operators_not: {
      cat: 'operators', shape: 'bool',
      parts: [
        { t: 'label', s: 'not' },
        { t: 'input', name: 'A', kind: 'bool' }
      ]
    },
    operators_join: {
      cat: 'operators', shape: 'reporter',
      parts: [
        { t: 'label', s: 'join' },
        { t: 'input', name: 'A', kind: 'text', def: 'apple' },
        { t: 'input', name: 'B', kind: 'text', def: 'banana' }
      ]
    },

    /* --------------------------------------------------------- variables */
    data_setvar: {
      cat: 'variables',
      parts: [
        { t: 'label', s: 'set' },
        { t: 'input', name: 'VAR', kind: 'select', options: 'vars', def: 'score' },
        { t: 'label', s: 'to' },
        { t: 'input', name: 'VALUE', kind: 'text', def: '0' }
      ]
    },
    data_changevar: {
      cat: 'variables',
      parts: [
        { t: 'label', s: 'change' },
        { t: 'input', name: 'VAR', kind: 'select', options: 'vars', def: 'score' },
        { t: 'label', s: 'by' },
        { t: 'input', name: 'VALUE', kind: 'num', def: '1' }
      ]
    },
    data_var: {
      cat: 'variables', shape: 'reporter',
      parts: [{ t: 'input', name: 'VAR', kind: 'select', options: 'vars', def: 'score' }]
    }
  };

  function firstVar(project) {
    if (!project || !project.vars) { return 'score'; }
    var keys = Object.keys(project.vars);
    return keys.length ? keys[0] : 'score';
  }

  function optionsFor(part, project, sprite) {
    var raw = part.options;
    var out = [];
    var i;
    if (raw === 'keys') { return KEYS.slice(); }
    if (raw === 'sounds') { return SOUNDS.slice(); }
    if (raw === 'stop') { return STOP_MODES.slice(); }
    if (raw === 'vars') {
      var vars = project && project.vars ? Object.keys(project.vars) : [];
      if (!vars.length) { return [{ v: '', l: 'no variables' }]; }
      for (i = 0; i < vars.length; i++) { out.push({ v: vars[i], l: vars[i] }); }
      return out;
    }
    if (raw === 'costumes') {
      var costumes = sprite && sprite.costumes && sprite.costumes.length ? sprite.costumes : ['cat'];
      for (i = 0; i < costumes.length; i++) { out.push({ v: costumes[i], l: costumes[i] }); }
      return out;
    }
    if (Object.prototype.toString.call(raw) === '[object Array]') {
      for (i = 0; i < raw.length; i++) {
        if (typeof raw[i] === 'string') { out.push({ v: raw[i], l: raw[i] }); }
        else if (raw[i] && raw[i].v !== undefined) { out.push({ v: raw[i].v, l: raw[i].l || raw[i].v }); }
      }
      return out;
    }
    return out;
  }

  function defaultValue(part, project, sprite) {
    if (part.kind === 'select') {
      var opts = optionsFor(part, project, sprite);
      var wanted = part.def;
      var found = false;
      var i;
      if (wanted !== undefined) {
        for (i = 0; i < opts.length; i++) {
          if (String(opts[i].v) === String(wanted)) { found = true; break; }
        }
      }
      if (!found && opts.length) { return opts[0].v; }
      if (!opts.length) { return ''; }
      return wanted !== undefined ? wanted : opts[0].v;
    }
    return part.def !== undefined ? part.def : '';
  }

  function makeBlock(type, project, sprite) {
    var def = DEFS[type];
    if (!def) { return null; }
    var block = { id: U.uid('b'), type: type, inputs: {}, branches: {} };
    var i;
    var parts = def.parts || [];
    for (i = 0; i < parts.length; i++) {
      var part = parts[i];
      if (part.t === 'input') {
        block.inputs[part.name] = { lit: String(defaultValue(part, project, sprite)) };
      }
    }
    if (def.branches) {
      for (i = 0; i < def.branches.length; i++) { block.branches[def.branches[i]] = []; }
    }
    return block;
  }

  function sanitizeList(rawList) {
    var list = [];
    var i;
    if (!rawList || Object.prototype.toString.call(rawList) !== '[object Array]') { return list; }
    for (i = 0; i < rawList.length; i++) {
      var b = sanitizeBlock(rawList[i]);
      if (b) { list.push(b); }
    }
    return list;
  }

  function sanitizeBlock(raw) {
    if (!raw || typeof raw !== 'object') { return null; }
    var def = DEFS[raw.type];
    if (!def) { return null; }
    var block = {
      id: typeof raw.id === 'string' && raw.id ? raw.id : U.uid('b'),
      type: raw.type,
      inputs: {},
      branches: {}
    };
    var i;
    var parts = def.parts || [];
    for (i = 0; i < parts.length; i++) {
      var part = parts[i];
      if (part.t !== 'input') { continue; }
      var rawValue = raw.inputs ? raw.inputs[part.name] : null;
      var value = null;
      if (rawValue && rawValue.rep) {
        var inner = sanitizeBlock(rawValue.rep);
        if (inner) {
          var innerDef = DEFS[inner.type];
          if (innerDef && (innerDef.shape === 'reporter' || innerDef.shape === 'bool') &&
            (part.kind !== 'bool' || innerDef.shape === 'bool')) {
            value = { rep: inner };
          }
        }
      }
      if (!value && rawValue && rawValue.lit !== undefined) {
        value = { lit: String(rawValue.lit) };
      }
      if (!value) { value = { lit: part.def !== undefined ? String(part.def) : '' }; }
      block.inputs[part.name] = value;
    }
    if (def.branches) {
      for (i = 0; i < def.branches.length; i++) {
        var key = def.branches[i];
        var rawBranch = raw.branches ? raw.branches[key] : null;
        block.branches[key] = sanitizeList(rawBranch);
      }
    }
    return block;
  }

  function sanitizeStack(raw) {
    if (!raw || typeof raw !== 'object') { return null; }
    var blocks = sanitizeList(raw.blocks);
    if (!blocks.length) { return null; }
    return {
      id: typeof raw.id === 'string' && raw.id ? raw.id : U.uid('st'),
      x: U.num(raw.x, 16),
      y: U.num(raw.y, 16),
      blocks: blocks
    };
  }

  function isReporterType(type) {
    var def = DEFS[type];
    return !!def && (def.shape === 'reporter' || def.shape === 'bool');
  }

  function categoryColor(cat) {
    return COLOR[cat] || '#888888';
  }

  PS.Blocks = {
    CATEGORIES: CATEGORIES,
    COLOR: COLOR,
    KEYS: KEYS,
    DEFS: DEFS,
    makeBlock: makeBlock,
    optionsFor: optionsFor,
    defaultValue: defaultValue,
    sanitizeBlock: sanitizeBlock,
    sanitizeStack: sanitizeStack,
    isReporterType: isReporterType,
    categoryColor: categoryColor,
    firstVar: firstVar
  };
})(window);
