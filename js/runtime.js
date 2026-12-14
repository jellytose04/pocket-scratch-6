/* Pocket Scratch 6 - run engine (ES5 only) */
(function (global) {
  'use strict';

  var PS = global.PS = global.PS || {};
  var U = PS.util;
  var B = PS.Blocks;
  var W = 480;
  var H = 360;

  var threads = [];
  var running = false;
  var project = null;
  var timerStart = 0;
  var keys = {};
  var mouse = { x: 0, y: 0 };
  var audioCtx = null;

  function findSprite(id) {
    if (!project || !project.sprites) { return null; }
    var i;
    for (i = 0; i < project.sprites.length; i++) {
      if (project.sprites[i].id === id) { return project.sprites[i]; }
    }
    return null;
  }

  function makeThread(sprite, list) {
    return {
      sprite: sprite,
      root: list,
      frames: [{ list: list, index: 1, loop: null, remaining: 0 }],
      waitUntil: 0,
      dead: false
    };
  }

  function setProject(proj) {
    project = proj;
  }

  function start(proj, atTime) {
    stop();
    project = proj;
    running = true;
    timerStart = atTime !== undefined ? atTime : U.now();
    threads = [];
    ensureAudio();
    var i;
    var j;
    var sprites = project.sprites || [];
    for (i = 0; i < sprites.length; i++) {
      var scripts = sprites[i].scripts || [];
      for (j = 0; j < scripts.length; j++) {
        var blocks = scripts[j].blocks || [];
        if (blocks.length && blocks[0].type === 'events_whenflag') {
          threads.push(makeThread(sprites[i], blocks));
        }
      }
    }
  }

  function stop() {
    threads = [];
    running = false;
  }

  function isRunning() {
    return running;
  }

  function dispatchHat(type, keyName, onlySprite) {
    if (!project) { return false; }
    var added = false;
    var i;
    var j;
    var sprites = project.sprites || [];
    for (i = 0; i < sprites.length; i++) {
      var sprite = sprites[i];
      if (onlySprite && sprite !== onlySprite) { continue; }
      var scripts = sprite.scripts || [];
      for (j = 0; j < scripts.length; j++) {
        var blocks = scripts[j].blocks || [];
        if (!blocks.length || blocks[0].type !== type) { continue; }
        if (type === 'events_whenkey') {
          var wanted = String(input(blocks[0], 'KEY', sprite));
          if (wanted !== String(keyName)) { continue; }
        }
        removeThread(sprite, blocks);
        threads.push(makeThread(sprite, blocks));
        added = true;
      }
    }
    if (added) {
      running = true;
      if (!timerStart) { timerStart = U.now(); }
    }
    return added;
  }

  function removeThread(sprite, root) {
    var i;
    for (i = threads.length - 1; i >= 0; i--) {
      if (threads[i].sprite === sprite && threads[i].root === root) { threads.splice(i, 1); }
    }
  }

  function clickSprite(id) {
    var sprite = findSprite(id);
    if (!sprite) { return false; }
    return dispatchHat('events_whenclicked', null, sprite);
  }

  function pressKey(name) {
    if (!name) { return false; }
    keys[name] = true;
    return dispatchHat('events_whenkey', name, null);
  }

  function releaseKey(name) {
    if (name) { delete keys[name]; }
  }

  function setMouse(x, y) {
    mouse.x = x;
    mouse.y = y;
  }

  function tick(time) {
    if (!running) { return false; }
    var budget = 800;
    var i = 0;
    var guard = 0;
    while (i < threads.length && budget > 0 && guard < 4000) {
      guard += 1;
      var t = threads[i];
      if (t.waitUntil && time < t.waitUntil) { i += 1; continue; }
      t.waitUntil = 0;
      var result = stepThread(t, time, budget);
      budget -= result.steps;
      if (result.finished) {
        threads.splice(i, 1);
      } else {
        i += 1;
      }
    }
    if (!threads.length) { running = false; }
    return running;
  }

  function stepThread(t, time, budget) {
    var steps = 0;
    while (steps < budget) {
      if (t.dead) { return { steps: steps, finished: true }; }
      var frames = t.frames;
      if (!frames.length) { return { steps: steps, finished: true }; }
      var f = frames[frames.length - 1];
      if (f.index >= f.list.length) {
        frames.pop();
        if (f.loop === 'forever') {
          if (!f.list.length) {
            t.waitUntil = time + 20;
            return { steps: steps };
          }
          f.index = 0;
          frames.push(f);
          steps += 1;
          continue;
        }
        if (f.loop === 'repeat' && f.remaining > 1) {
          f.remaining -= 1;
          f.index = 0;
          frames.push(f);
          steps += 1;
          continue;
        }
        continue;
      }
      var block = f.list[f.index];
      f.index += 1;
      steps += 1;
      var outcome = run(block, t, time);
      if (outcome && outcome.wait) {
        t.waitUntil = time + outcome.wait;
        return { steps: steps };
      }
      if (outcome && outcome.stopAll) {
        stop();
        return { steps: steps, finished: true };
      }
      if (outcome && outcome.stopThis) {
        return { steps: steps, finished: true };
      }
      if (t.dead) { return { steps: steps, finished: true }; }
    }
    return { steps: steps };
  }

  function pushBranch(t, list, mode, remaining) {
    t.frames.push({
      list: list || [],
      index: 0,
      loop: mode || null,
      remaining: remaining || 0
    });
  }

  function input(block, name, sprite) {
    var raw = block.inputs ? block.inputs[name] : null;
    if (!raw) { return ''; }
    if (raw.rep) { return evalReporter(raw.rep, sprite); }
    return raw.lit !== undefined ? raw.lit : '';
  }

  function n(block, name, sprite) {
    return U.num(input(block, name, sprite), 0);
  }

  function run(block, thread, time) {
    var s = thread.sprite;
    var value;
    var costumeIndex;
    switch (block.type) {
      /* motion */
      case 'motion_move':
        var rad = (90 - U.num(s.dir, 90)) * Math.PI / 180;
        s.x = U.num(s.x, 0) + Math.cos(rad) * n(block, 'STEPS', s);
        s.y = U.num(s.y, 0) + Math.sin(rad) * n(block, 'STEPS', s);
        break;
      case 'motion_turnright':
        s.dir = U.normalizeAngle(U.num(s.dir, 90) + n(block, 'DEG', s));
        break;
      case 'motion_turnleft':
        s.dir = U.normalizeAngle(U.num(s.dir, 90) - n(block, 'DEG', s));
        break;
      case 'motion_point':
        s.dir = U.normalizeAngle(n(block, 'DIR', s));
        break;
      case 'motion_gotoxy':
        s.x = n(block, 'X', s);
        s.y = n(block, 'Y', s);
        break;
      case 'motion_changex':
        s.x = U.num(s.x, 0) + n(block, 'DX', s);
        break;
      case 'motion_setx':
        s.x = n(block, 'X', s);
        break;
      case 'motion_changey':
        s.y = U.num(s.y, 0) + n(block, 'DY', s);
        break;
      case 'motion_sety':
        s.y = n(block, 'Y', s);
        break;
      case 'motion_bounce':
        bounce(s);
        break;

      /* looks */
      case 'looks_say':
        s.bubble = { text: U.formatValue(input(block, 'MESSAGE', s)), kind: 'say' };
        break;
      case 'looks_think':
        s.bubble = { text: U.formatValue(input(block, 'MESSAGE', s)), kind: 'think' };
        break;
      case 'looks_show':
        s.visible = true;
        break;
      case 'looks_hide':
        s.visible = false;
        break;
      case 'looks_switchcostume':
        value = String(input(block, 'COSTUME', s));
        if (s.costumes && s.costumes.indexOf(value) >= 0) { s.costume = value; }
        break;
      case 'looks_nextcostume':
        if (s.costumes && s.costumes.length) {
          costumeIndex = s.costumes.indexOf(s.costume);
          s.costume = s.costumes[(costumeIndex + 1) % s.costumes.length];
        }
        break;
      case 'looks_changesize':
        s.size = clampSize(U.num(s.size, 100) + n(block, 'N', s));
        break;
      case 'looks_setsize':
        s.size = clampSize(n(block, 'N', s));
        break;

      /* sound */
      case 'sound_play':
        playSound(String(input(block, 'SOUND', s)));
        break;

      /* variables */
      case 'data_setvar':
        value = String(input(block, 'VAR', s));
        if (project && project.vars) { project.vars[value] = input(block, 'VALUE', s); }
        break;
      case 'data_changevar':
        value = String(input(block, 'VAR', s));
        if (project && project.vars) {
          project.vars[value] = U.num(project.vars[value], 0) + U.num(input(block, 'VALUE', s), 0);
        }
        break;

      /* control */
      case 'control_wait':
        value = U.num(input(block, 'SECS', s), 0);
        if (value > 0) { return { wait: value * 1000 }; }
        break;
      case 'control_repeat':
        value = Math.floor(U.num(input(block, 'TIMES', s), 0));
        if (value > 0) { pushBranch(thread, block.branches.SUBSTACK, 'repeat', value); }
        break;
      case 'control_forever':
        pushBranch(thread, block.branches.SUBSTACK, 'forever', 0);
        break;
      case 'control_if':
        if (U.truthy(input(block, 'COND', s))) {
          pushBranch(thread, block.branches.SUBSTACK, null, 0);
        }
        break;
      case 'control_ifelse':
        if (U.truthy(input(block, 'COND', s))) {
          pushBranch(thread, block.branches.SUBSTACK, null, 0);
        } else {
          pushBranch(thread, block.branches.SUBSTACK2, null, 0);
        }
        break;
      case 'control_stop':
        value = String(input(block, 'MODE', s));
        if (value === 'all') { return { stopAll: true }; }
        return { stopThis: true };

      /* hats are harmless if they show up inside a stack */
      default:
        break;
    }
    return null;
  }

  function bounce(s) {
    var r = PS.Stage.radius(s);
    var halfW = W / 2;
    var halfH = H / 2;
    var rad = (90 - U.num(s.dir, 90)) * Math.PI / 180;
    var vx = Math.cos(rad);
    var vy = Math.sin(rad);
    var hit = false;
    if (s.x > halfW - r) { s.x = halfW - r; vx = -Math.abs(vx); hit = true; }
    if (s.x < -halfW + r) { s.x = -halfW + r; vx = Math.abs(vx); hit = true; }
    if (s.y > halfH - r) { s.y = halfH - r; vy = -Math.abs(vy); hit = true; }
    if (s.y < -halfH + r) { s.y = -halfH + r; vy = Math.abs(vy); hit = true; }
    if (hit) {
      s.dir = U.normalizeAngle(90 - Math.atan2(vy, vx) * 180 / Math.PI);
    }
  }

  function clampSize(value) {
    return Math.max(10, Math.min(300, U.round2(value)));
  }

  function evalReporter(block, sprite) {
    var a;
    var b;
    switch (block.type) {
      case 'motion_xpos': return U.round2(U.num(sprite.x, 0));
      case 'motion_ypos': return U.round2(U.num(sprite.y, 0));
      case 'motion_direction': return U.round2(U.num(sprite.dir, 90));
      case 'looks_size': return U.round2(U.num(sprite.size, 100));
      case 'sensing_mousex': return U.round2(mouse.x);
      case 'sensing_mousey': return U.round2(mouse.y);
      case 'sensing_timer': return U.round2((U.now() - timerStart) / 1000);
      case 'sensing_keypressed': return !!keys[String(input(block, 'KEY', sprite))];
      case 'sensing_touchingedge':
        var r = PS.Stage.radius(sprite);
        return Math.abs(U.num(sprite.x, 0)) + r > W / 2 - 0.5 ||
          Math.abs(U.num(sprite.y, 0)) + r > H / 2 - 0.5;

      case 'operators_add': return U.num(input(block, 'A', sprite), 0) + U.num(input(block, 'B', sprite), 0);
      case 'operators_sub': return U.num(input(block, 'A', sprite), 0) - U.num(input(block, 'B', sprite), 0);
      case 'operators_mul': return U.num(input(block, 'A', sprite), 0) * U.num(input(block, 'B', sprite), 0);
      case 'operators_div':
        b = U.num(input(block, 'B', sprite), 0);
        return b === 0 ? 0 : U.num(input(block, 'A', sprite), 0) / b;
      case 'operators_random':
        a = Math.floor(U.num(input(block, 'FROM', sprite), 0));
        b = Math.floor(U.num(input(block, 'TO', sprite), 10));
        if (a > b) { var tmp = a; a = b; b = tmp; }
        return a + Math.floor(Math.random() * (b - a + 1));
      case 'operators_lt': return compare(input(block, 'A', sprite), input(block, 'B', sprite)) < 0;
      case 'operators_gt': return compare(input(block, 'A', sprite), input(block, 'B', sprite)) > 0;
      case 'operators_eq': return compare(input(block, 'A', sprite), input(block, 'B', sprite)) === 0;
      case 'operators_and':
        return U.truthy(input(block, 'A', sprite)) && U.truthy(input(block, 'B', sprite));
      case 'operators_or':
        return U.truthy(input(block, 'A', sprite)) || U.truthy(input(block, 'B', sprite));
      case 'operators_not':
        return !U.truthy(input(block, 'A', sprite));
      case 'operators_join':
        return String(input(block, 'A', sprite)) + String(input(block, 'B', sprite));
      case 'data_var':
        var varName = String(input(block, 'VAR', sprite));
        if (!project || !project.vars) { return 0; }
        return project.vars[varName] !== undefined ? project.vars[varName] : 0;
      default:
        return '';
    }
  }

  function compare(a, b) {
    var na = parseFloat(a);
    var nb = parseFloat(b);
    var numeric = !isNaN(na) && !isNaN(nb) && isFinite(na) && isFinite(nb) &&
      String(a).replace(/\s/g, '') !== '' && String(b).replace(/\s/g, '') !== '';
    if (numeric) {
      if (na < nb) { return -1; }
      if (na > nb) { return 1; }
      return 0;
    }
    var sa = String(a).toLowerCase();
    var sb = String(b).toLowerCase();
    if (sa < sb) { return -1; }
    if (sa > sb) { return 1; }
    return 0;
  }

  function ensureAudio() {
    try {
      if (audioCtx) {
        if (audioCtx.state === 'suspended' && audioCtx.resume) { audioCtx.resume(); }
        return;
      }
      var Ctx = global.AudioContext || global.webkitAudioContext;
      if (Ctx) { audioCtx = new Ctx(); }
    } catch (e) { audioCtx = null; }
  }

  function playSound(name) {
    try {
      ensureAudio();
      if (!audioCtx) { return; }
      var now = audioCtx.currentTime;
      var osc = audioCtx.createOscillator();
      var gain = audioCtx.createGain();
      var freq = name === 'pop' ? 480 : 880;
      osc.type = 'sine';
      osc.frequency.value = freq;
      if (gain.gain.setValueAtTime) {
        gain.gain.setValueAtTime(0.0001, now);
        gain.gain.exponentialRampToValueAtTime(0.16, now + 0.01);
        gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.13);
      } else {
        gain.gain.value = 0.12;
      }
      osc.connect(gain);
      gain.connect(audioCtx.destination);
      if (osc.start) {
        osc.start(now);
        osc.stop(now + 0.15);
      } else if (osc.noteOn) {
        osc.noteOn(now);
        osc.noteOff(now + 0.15);
      }
    } catch (e) {
      /* old iOS can refuse audio without a direct touch; keep going */
    }
  }

  PS.Runtime = {
    setProject: setProject,
    start: start,
    stop: stop,
    tick: tick,
    isRunning: isRunning,
    clickSprite: clickSprite,
    pressKey: pressKey,
    releaseKey: releaseKey,
    setMouse: setMouse,
    dispatchHat: dispatchHat
  };
})(window);
