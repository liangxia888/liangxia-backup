const fs = require('fs');
const data = JSON.parse(fs.readFileSync('D:/OpenClaw/data/.openclaw/workspace/data/fc3d-full.json', 'utf8'));
data.sort((a, b) => parseInt(a.period) - parseInt(b.period));

const all = data;
const latest = all[all.length - 1];
const last50 = all.slice(-50);

// Frequency
const freq = Array(10).fill(0);
const posFreq = [Array(10).fill(0), Array(10).fill(0), Array(10).fill(0)];
last50.forEach(d => {
  d.nums.forEach((n, i) => { freq[n]++; posFreq[i][n]++; });
});

// Odd/Even
const oddEven = { '3奇0偶': 0, '2奇1偶': 0, '1奇2偶': 0, '0奇3偶': 0 };
last50.forEach(d => {
  const odd = d.nums.filter(n => n % 2 === 1).length;
  const key = `${odd}奇${3 - odd}偶`;
  oddEven[key]++;
});

// Big/Small (0-4小, 5-9大)
const bigSmall = { '3小0大': 0, '2小1大': 0, '1小2大': 0, '0小3大': 0 };
last50.forEach(d => {
  const big = d.nums.filter(n => n >= 5).length;
  const small = 3 - big;
  const key = `${small}小${big}大`;
  bigSmall[key]++;
});

// Sum
const sums = {};
last50.forEach(d => {
  const s = d.nums.reduce((a, b) => a + b, 0);
  sums[s] = (sums[s] || 0) + 1;
});

// Span
const spans = {};
last50.forEach(d => {
  const sp = Math.max(...d.nums) - Math.min(...d.nums);
  spans[sp] = (spans[sp] || 0) + 1;
});

// Missing
const missing = Array(10).fill(0);
const done = new Set();
for (let i = all.length - 1; i >= 0; i--) {
  all[i].nums.forEach(n => {
    if (!done.has(n)) { missing[n] = all.length - 1 - i; done.add(n); }
  });
}

// 012 road
const road = [0, 0, 0];
last50.forEach(d => d.nums.forEach(n => road[n % 3]++));

// Latest 10
const latest10 = all.slice(-10);

// Hot/Cold
const freqArr = freq.map((v, i) => ({ n: i, v }));
freqArr.sort((a, b) => b.v - a.v);
const hot = freqArr.slice(0, 3).map(x => `${x.n}(${x.v}次)`).join(', ');
const cold = freqArr.slice(-3).map(x => `${x.n}(${x.v}次)`).join(', ');

// Odd/Even streak
let oddStreak = 0, evenStreak = 0;
for (let i = all.length - 1; i >= 0; i--) {
  const odd = all[i].nums.filter(n => n % 2 === 1).length;
  if (odd >= 2) { oddStreak++; } else { break; }
}
for (let i = all.length - 1; i >= 0; i--) {
  const odd = all[i].nums.filter(n => n % 2 === 1).length;
  if (odd <= 1) { evenStreak++; } else { break; }
}

// Big/Small streak
let bigStreak = 0, smallStreak = 0;
for (let i = all.length - 1; i >= 0; i--) {
  const big = all[i].nums.filter(n => n >= 5).length;
  if (big >= 2) { bigStreak++; } else { break; }
}
for (let i = all.length - 1; i >= 0; i--) {
  const big = all[i].nums.filter(n => n >= 5).length;
  if (big <= 1) { smallStreak++; } else { break; }
}

// Consecutive same H/T/U
let hStreak = 0, tStreak = 0, uStreak = 0;
for (let i = all.length - 1; i >= 1; i--) {
  if (all[i].nums[0] === all[i-1].nums[0]) hStreak++; else break;
}
for (let i = all.length - 1; i >= 1; i--) {
  if (all[i].nums[1] === all[i-1].nums[1]) tStreak++; else break;
}
for (let i = all.length - 1; i >= 1; i--) {
  if (all[i].nums[2] === all[i-1].nums[2]) uStreak++; else break;
}

// Pair frequency in last 50
const pairFreq = {};
last50.forEach(d => {
  const combo = d.nums.slice().sort().join('');
  pairFreq[combo] = (pairFreq[combo] || 0) + 1;
});
const repeated = Object.entries(pairFreq).filter(([k, v]) => v > 1).sort((a, b) => b[1] - a[1]);

console.log('=== 福彩3D每日分析报告 ===');
console.log(`数据: 2026001-2026151 (${all.length}期) | 分析: 近50期`);
console.log(`最新: 2026151期 → ${latest.nums.join('')} 和值:${latest.nums.reduce((a,b)=>a+b,0)}`);
console.log();
console.log('--- 近10期走势 ---');
latest10.forEach(d => {
  const s = d.nums.reduce((a, b) => a + b, 0);
  console.log(`  ${d.period}: ${d.nums.join('')}  和值:${s}`);
});
console.log();
console.log('--- 号码频率(近50期) ---');
console.log('  号码  总频  百位  十位  个位');
for (let i = 0; i <= 9; i++) {
  console.log(`  ${i}    ${freq[i].toString().padStart(2)}    ${posFreq[0][i].toString().padStart(2)}    ${posFreq[1][i].toString().padStart(2)}    ${posFreq[2][i].toString().padStart(2)}`);
}
console.log();
console.log('--- 奇偶分析 ---');
Object.entries(oddEven).forEach(([k, v]) => console.log(`  ${k}: ${v}次`));
console.log(`  连奇: ${oddStreak}期 | 连偶(偏偶): ${evenStreak}期`);
console.log();
console.log('--- 大小分析 ---');
Object.entries(bigSmall).forEach(([k, v]) => console.log(`  ${k}: ${v}次`));
console.log(`  连大: ${bigStreak}期 | 连小: ${smallStreak}期`);
console.log();
console.log('--- 和值分布(近50期) ---');
const sumKeys = Object.keys(sums).sort((a, b) => parseInt(a) - parseInt(b));
sumKeys.forEach(k => console.log(`  和值${k}: ${sums[k]}次`));
console.log();
console.log('--- 跨度分布(近50期) ---');
for (let i = 0; i <= 9; i++) {
  console.log(`  跨度${i}: ${spans[i] || 0}次`);
}
console.log();
console.log('--- 遗漏值(距上次出现期数) ---');
for (let i = 0; i <= 9; i++) {
  console.log(`  号码${i}: ${missing[i]}期未出`);
}
console.log();
console.log('--- 012路分析(近50期) ---');
console.log(`  0路: ${road[0]}次 | 1路: ${road[1]}次 | 2路: ${road[2]}次`);
console.log();
console.log('--- 热号/冷号(近50期) ---');
console.log(`  热号: ${hot}`);
console.log(`  冷号: ${cold}`);
console.log();
if (repeated.length > 0) {
  console.log('--- 近50期重复组合 ---');
  repeated.forEach(([k, v]) => console.log(`  ${k}: ${v}次`));
}
console.log();
console.log('--- 连续同位 ---');
console.log(`  百位连同: ${hStreak}期 | 十位连同: ${tStreak}期 | 个位连同: ${uStreak}期`);
