// Usage: node scripts/build_wilayah.js <wilayah.sql> <out.tsv>
// Sumber: github.com/cahyadsn/wilayah (MIT), Kepmendagri 300.2.2-2138/2025.
const fs = require('fs');
const [, , input, output] = process.argv;
const sql = fs.readFileSync(input, 'utf8');
const re = /\('([\d.]+)','((?:[^'\\]|\\.)*)'\)/g;
const out = [];
let m;
while ((m = re.exec(sql))) {
  out.push(`${m[1]}\t${m[2].replace(/\\'/g, "'").replace(/\\\\/g, '\\')}`);
}
fs.writeFileSync(output, out.join('\n') + '\n');
console.log(out.length, 'baris');
