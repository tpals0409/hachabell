// 실행: node implementation/alarm.test.js
const assert = require('node:assert');
const { alertFor } = require('./alarm.js');

const goal = 6;
const shown = [];
for (let current = 0; current <= goal; current++) {
  const text = alertFor(goal - current);
  if (text) shown.push([goal - current, text]);
}
assert.deepStrictEqual(shown, [[2, '2정류장 뒤 내려요'], [1, '다음 정류장에서 내려요']]);
assert.strictEqual(alertFor(0), null);
assert.strictEqual(alertFor(3), null);
console.log('ok');
