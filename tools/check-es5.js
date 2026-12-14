/* Guard the app source against JavaScript and CSS that iOS 6 Safari cannot use. */
'use strict';

var fs = require('fs');
var path = require('path');

var root = path.resolve(__dirname, '..');
var failures = 0;

var jsFiles = fs.readdirSync(path.join(root, 'js')).filter(function (f) { return /\.js$/.test(f); });
var jsRules = [
  { re: /=>/, label: 'arrow function' },
  { re: /`/, label: 'template literal' },
  { re: /\bconst\s+[A-Za-z_$]/, label: 'const' },
  { re: /\blet\s+[A-Za-z_$]/, label: 'let' },
  { re: /\bclass\s+[A-Za-z_$]/, label: 'class' },
  { re: /\bfor\s*\([^)]*\bof\b/, label: 'for...of' },
  { re: /\.includes\s*\(/, label: 'Array/String.includes' },
  { re: /\.(startsWith|endsWith|padStart|padEnd)\s*\(/, label: 'new string method' },
  { re: /\bObject\.assign\b/, label: 'Object.assign' },
  { re: /\bArray\.from\b/, label: 'Array.from' },
  { re: /\bPromise\b/, label: 'Promise' },
  { re: /\basync\b|\bawait\b/, label: 'async/await' },
  { re: /\bfetch\s*\(/, label: 'fetch' },
  { re: /\bnew\s+(Map|Set|WeakMap|WeakSet)\b/, label: 'Map/Set' },
  { re: /\.closest\s*\(/, label: 'Element.closest' },
  { re: /\bclassList\b/, label: 'classList' },
  { re: /window\.matchMedia\b/, label: 'matchMedia' }
];

jsFiles.forEach(function (file) {
  var source = fs.readFileSync(path.join(root, 'js', file), 'utf8');
  var lines = source.split('\n');
  jsRules.forEach(function (rule) {
    lines.forEach(function (line, index) {
      if (rule.re.test(line)) {
        failures += 1;
        console.log('FAIL js/' + file + ':' + (index + 1) + ' uses ' + rule.label + ': ' + line.trim());
      }
    });
  });
});

var cssFiles = fs.readdirSync(path.join(root, 'css')).filter(function (f) { return /\.css$/.test(f); });
var cssRules = [
  { re: /var\s*\(\s*--/, label: 'CSS variables' },
  { re: /display\s*:\s*grid/, label: 'CSS grid' },
  { re: /display\s*:\s*flex/, label: 'flexbox' },
  { re: /position\s*:\s*sticky/, label: 'position:sticky' },
  { re: /\bclamp\s*\(/, label: 'clamp()' },
  { re: /\b(inset)\s*:/, label: 'inset shorthand' },
  { re: /\bcalc\s*\(/, label: 'calc()' },
  { re: /\bviewport-fit\b|\benv\s*\(/, label: 'safe-area env()' }
];
cssFiles.forEach(function (file) {
  var source = fs.readFileSync(path.join(root, 'css', file), 'utf8');
  var lines = source.split('\n');
  cssRules.forEach(function (rule) {
    lines.forEach(function (line, index) {
      if (rule.re.test(line)) {
        failures += 1;
        console.log('FAIL css/' + file + ':' + (index + 1) + ' uses ' + rule.label + ': ' + line.trim());
      }
    });
  });
});

console.log('');
if (failures) {
  console.log(failures + ' compatibility problem(s) found.');
  process.exit(1);
}
console.log('Source passes the iOS 6 compatibility scan (' + jsFiles.length + ' JS files, ' + cssFiles.length + ' CSS files).');
