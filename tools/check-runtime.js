/* Headless checks for the block engine. Run with: node tools/check-runtime.js */
'use strict';

var fs = require('fs');
var vm = require('vm');
var path = require('path');

var root = path.resolve(__dirname, '..');
var failures = 0;

function assert(condition, message) {
  if (condition) {
    console.log('ok   ' + message);
  } else {
    failures += 1;
    console.log('FAIL ' + message);
  }
}

var sandbox = {
  console: console,
  performance: { now: function () { return 0; } }
};
sandbox.window = sandbox;
vm.createContext(sandbox);

function load(name) {
  var file = path.join(root, 'js', name);
  vm.runInContext(fs.readFileSync(file, 'utf8'), sandbox, { filename: file });
}

load('util.js');
load('blocks.js');
sandbox.PS.Stage = {
  radius: function (sprite) {
    return 30 * Math.max(10, sprite.size || 100) / 100;
  }
};
load('runtime.js');

var PS = sandbox.PS;
var B = PS.Blocks;
var RT = PS.Runtime;
var scriptCount = 0;

function makeSprite(name) {
  return {
    id: 'sp_' + name,
    name: name,
    x: 0,
    y: 0,
    dir: 90,
    size: 100,
    visible: true,
    costume: 'cat',
    costumes: ['cat', 'ball', 'star', 'box'],
    color: '#f2a03d',
    bubble: null,
    scripts: []
  };
}

function makeProject(sprite) {
  return {
    title: 'test',
    vars: { score: 0 },
    sprites: [sprite],
    currentSpriteId: sprite.id
  };
}

function addScript(sprite, blocks) {
  scriptCount += 1;
  sprite.scripts.push({ id: 'st_' + scriptCount, x: 20, y: 20, blocks: blocks });
}

function runProject(project) {
  RT.start(project, 0);
  RT.tick(0);
}

/* 1. repeat + move */
(function () {
  var sp = makeSprite('repeat');
  var p = makeProject(sp);
  var flag = B.makeBlock('events_whenflag', p, sp);
  var repeat = B.makeBlock('control_repeat', p, sp);
  var move = B.makeBlock('motion_move', p, sp);
  move.inputs.STEPS = { lit: '5' };
  repeat.inputs.TIMES = { lit: '3' };
  repeat.branches.SUBSTACK.push(move);
  addScript(sp, [flag, repeat]);
  runProject(p);
  assert(sp.x === 15, 'repeat 3 [move 5] moves x to 15');
  assert(!RT.isRunning(), 'engine stops when all threads finish');
})();

/* 2. point and move */
(function () {
  var sp = makeSprite('point');
  var p = makeProject(sp);
  var flag = B.makeBlock('events_whenflag', p, sp);
  var point = B.makeBlock('motion_point', p, sp);
  point.inputs.DIR = { lit: '0' };
  var move = B.makeBlock('motion_move', p, sp);
  move.inputs.STEPS = { lit: '10' };
  addScript(sp, [flag, point, move]);
  runProject(p);
  assert(Math.round(sp.y) === 10 && Math.round(sp.x) === 0, 'direction 0 moves up by 10');
})();

/* 3. wait pauses then resumes */
(function () {
  var sp = makeSprite('wait');
  var p = makeProject(sp);
  var flag = B.makeBlock('events_whenflag', p, sp);
  var wait = B.makeBlock('control_wait', p, sp);
  wait.inputs.SECS = { lit: '0.5' };
  var move = B.makeBlock('motion_move', p, sp);
  move.inputs.STEPS = { lit: '10' };
  addScript(sp, [flag, wait, move]);
  RT.start(p, 0);
  RT.tick(0);
  RT.tick(100);
  assert(sp.x === 0, 'wait 0.5 still holds at 100 ms');
  RT.tick(600);
  assert(sp.x === 10, 'wait 0.5 resumes by 600 ms');
})();

/* 4. if/else with a boolean reporter */
(function () {
  var sp = makeSprite('ifelse');
  var p = makeProject(sp);
  var flag = B.makeBlock('events_whenflag', p, sp);
  var cond = B.makeBlock('operators_lt', p, sp);
  cond.inputs.A = { lit: '1' };
  cond.inputs.B = { lit: '2' };
  var choose = B.makeBlock('control_ifelse', p, sp);
  choose.inputs.COND = { rep: cond };
  var yes = B.makeBlock('looks_say', p, sp);
  yes.inputs.MESSAGE = { lit: 'yes' };
  var no = B.makeBlock('looks_say', p, sp);
  no.inputs.MESSAGE = { lit: 'no' };
  choose.branches.SUBSTACK.push(yes);
  choose.branches.SUBSTACK2.push(no);
  addScript(sp, [flag, choose]);
  runProject(p);
  assert(sp.bubble && sp.bubble.text === 'yes', 'if/else runs the true branch');
})();

(function () {
  var sp = makeSprite('ifelse2');
  var p = makeProject(sp);
  var flag = B.makeBlock('events_whenflag', p, sp);
  var cond = B.makeBlock('operators_gt', p, sp);
  cond.inputs.A = { lit: '3' };
  cond.inputs.B = { lit: '9' };
  var choose = B.makeBlock('control_ifelse', p, sp);
  choose.inputs.COND = { rep: cond };
  var yes = B.makeBlock('looks_say', p, sp);
  yes.inputs.MESSAGE = { lit: 'yes' };
  var no = B.makeBlock('looks_say', p, sp);
  no.inputs.MESSAGE = { lit: 'no' };
  choose.branches.SUBSTACK.push(yes);
  choose.branches.SUBSTACK2.push(no);
  addScript(sp, [flag, choose]);
  runProject(p);
  assert(sp.bubble && sp.bubble.text === 'no', 'if/else runs the false branch');
})();

/* 5. variables and nested join reporter */
(function () {
  var sp = makeSprite('vars');
  var p = makeProject(sp);
  var flag = B.makeBlock('events_whenflag', p, sp);
  var set = B.makeBlock('data_setvar', p, sp);
  set.inputs.VALUE = { lit: '5' };
  var change = B.makeBlock('data_changevar', p, sp);
  change.inputs.VALUE = { lit: '2' };
  var say = B.makeBlock('looks_say', p, sp);
  var join = B.makeBlock('operators_join', p, sp);
  join.inputs.A = { lit: 'Score: ' };
  join.inputs.B = { rep: B.makeBlock('data_var', p, sp) };
  say.inputs.MESSAGE = { rep: join };
  addScript(sp, [flag, set, change, say]);
  runProject(p);
  assert(p.vars.score === 7, 'set 5 then change 2 gives score 7');
  assert(sp.bubble && sp.bubble.text === 'Score: 7', 'join reporter shows the variable');
})();

/* 6. clicked hat starts on click, even before the green flag */
(function () {
  var sp = makeSprite('click');
  var p = makeProject(sp);
  var click = B.makeBlock('events_whenclicked', p, sp);
  var say = B.makeBlock('looks_say', p, sp);
  say.inputs.MESSAGE = { lit: 'hi' };
  addScript(sp, [click, say]);
  RT.setProject(p);
  assert(!sp.bubble || sp.bubble.text !== 'hi', 'clicked hat does not run before a click');
  assert(RT.clickSprite(sp.id), 'clickSprite finds the clicked hat');
  RT.tick(0);
  assert(sp.bubble && sp.bubble.text === 'hi', 'clicked hat runs when the sprite is clicked');
})();

/* 7. key hat */
(function () {
  var sp = makeSprite('key');
  var p = makeProject(sp);
  var hat = B.makeBlock('events_whenkey', p, sp);
  hat.inputs.KEY = { lit: 'space' };
  var move = B.makeBlock('motion_move', p, sp);
  move.inputs.STEPS = { lit: '4' };
  addScript(sp, [hat, move]);
  RT.start(p, 0);
  RT.tick(0);
  assert(sp.y === 0, 'key hat waits for a key');
  RT.pressKey('space');
  RT.tick(0);
  assert(Math.round(sp.x) === 4, 'space key hat moves the sprite');
  RT.releaseKey('space');
})();

/* 8. save/load sanitising drops unknown blocks and repairs inputs */
(function () {
  var sp = makeSprite('clean');
  var p = makeProject(sp);
  var raw = {
    id: 'st_x',
    x: 10,
    y: 20,
    blocks: [
      {
        id: 'b_one',
        type: 'motion_move',
        inputs: { STEPS: { lit: '22' }, EXTRA: { lit: 'x' } }
      },
      { id: 'b_two', type: 'not_a_block', inputs: {} },
      {
        id: 'b_three',
        type: 'control_if',
        inputs: { COND: { rep: { id: 'b_four', type: 'operators_lt', inputs: {} } } },
        branches: { SUBSTACK: [{ id: 'b_five', type: 'looks_show', inputs: {} }] }
      }
    ]
  };
  var stack = B.sanitizeStack(raw);
  assert(stack && stack.blocks.length === 2, 'sanitizeStack removes unknown blocks');
  assert(stack.blocks[0].inputs.STEPS.lit === '22', 'sanitizeStack keeps literal values');
  assert(stack.blocks[1].branches.SUBSTACK[0].type === 'looks_show', 'sanitizeStack keeps branch blocks');
})();

console.log('');
if (failures) {
  console.log(failures + ' check(s) failed.');
  process.exit(1);
}
console.log('All runtime checks passed.');
