// Membuat ikon aplikasi (matahari + awan di atas langit gradien) tanpa
// dependensi. Usage: node scripts/make_icon.js
// Keluaran: assets/icon/{icon.png, icon_bg.png, icon_fg.png}
const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const SIZE = 1024;

function png(width, height, rgba) {
  const raw = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) {
    raw[y * (width * 4 + 1)] = 0;
    rgba.copy(raw, y * (width * 4 + 1) + 1, y * width * 4, (y + 1) * width * 4);
  }
  const chunk = (type, data) => {
    const len = Buffer.alloc(4);
    len.writeUInt32BE(data.length);
    const td = Buffer.concat([Buffer.from(type), data]);
    const crc = Buffer.alloc(4);
    crc.writeUInt32BE(zlib.crc32(td) >>> 0);
    return Buffer.concat([len, td, crc]);
  };
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', ihdr),
    chunk('IDAT', zlib.deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

const hex = (h) => [(h >> 16) & 255, (h >> 8) & 255, h & 255];
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);

// Bentuk dalam koordinat 0..1. scale/offset menyusutkan ke zona aman.
function shapes(scale) {
  const cx = (x) => 0.5 + (x - 0.5) * scale;
  const cy = (y) => 0.5 + (y - 0.5) * scale;
  const r = (v) => v * scale;
  return {
    sun: { x: cx(0.60), y: cy(0.38), r: r(0.17) },
    rays: Array.from({ length: 12 }, (_, i) => {
      const a = (i * Math.PI) / 6;
      return {
        a,
        r0: r(0.215),
        r1: r(0.29),
        cx: cx(0.60),
        cy: cy(0.38),
        w: r(0.018),
      };
    }),
    cloud: [
      { x: cx(0.30), y: cy(0.68), r: r(0.13) },
      { x: cx(0.44), y: cy(0.60), r: r(0.17) },
      { x: cx(0.62), y: cy(0.64), r: r(0.14) },
      { x: cx(0.74), y: cy(0.70), r: r(0.11) },
    ],
    cloudBase: { x0: cx(0.30), x1: cx(0.74), y0: cy(0.68), y1: cy(0.81) },
  };
}

function inCircle(px, py, c) {
  const dx = px - c.x;
  const dy = py - c.y;
  return dx * dx + dy * dy <= c.r * c.r;
}

function inRay(px, py, ray) {
  const dx = px - ray.cx;
  const dy = py - ray.cy;
  const along = dx * Math.cos(ray.a) + dy * Math.sin(ray.a);
  const across = -dx * Math.sin(ray.a) + dy * Math.cos(ray.a);
  return along >= ray.r0 && along <= ray.r1 && Math.abs(across) <= ray.w;
}

function render({ background, foreground, scale }) {
  const s = shapes(scale);
  const buf = Buffer.alloc(SIZE * SIZE * 4);
  const top = hex(0x4fa8e8);
  const bottom = hex(0x6a5acd);
  const sunColor = hex(0xffd27a);
  const SS = 3; // supersampling per sumbu
  for (let y = 0; y < SIZE; y++) {
    for (let x = 0; x < SIZE; x++) {
      let r = 0, g = 0, b = 0, a = 0;
      for (let sy = 0; sy < SS; sy++) {
        for (let sx = 0; sx < SS; sx++) {
          const px = (x + (sx + 0.5) / SS) / SIZE;
          const py = (y + (sy + 0.5) / SS) / SIZE;
          let col = null;
          let alpha = 0;
          if (background) {
            col = mix(top, bottom, Math.min(1, (px * 0.4 + py * 0.9) / 1.3));
            alpha = 1;
          }
          if (foreground) {
            if (inCircle(px, py, s.sun) || s.rays.some((ray) => inRay(px, py, ray))) {
              col = sunColor;
              alpha = 1;
            }
            const b0 = s.cloudBase;
            const inBase = px >= b0.x0 && px <= b0.x1 && py >= b0.y0 && py <= b0.y1;
            if (inBase || s.cloud.some((c) => inCircle(px, py, c))) {
              col = [255, 255, 255];
              alpha = 1;
            }
          }
          if (col) {
            r += col[0] * alpha;
            g += col[1] * alpha;
            b += col[2] * alpha;
            a += alpha;
          }
        }
      }
      const n = SS * SS;
      const i = (y * SIZE + x) * 4;
      if (a > 0) {
        buf[i] = Math.round(r / a);
        buf[i + 1] = Math.round(g / a);
        buf[i + 2] = Math.round(b / a);
        buf[i + 3] = Math.round((a / n) * 255);
      }
    }
  }
  return png(SIZE, SIZE, buf);
}

const out = path.join(__dirname, '..', 'assets', 'icon');
fs.mkdirSync(out, { recursive: true });
// Ikon biasa: latar + gambar penuh.
fs.writeFileSync(path.join(out, 'icon.png'), render({ background: true, foreground: true, scale: 1.0 }));
// Adaptive Android: latar terpisah, gambar di zona aman (~62%).
fs.writeFileSync(path.join(out, 'icon_bg.png'), render({ background: true, foreground: false, scale: 1.0 }));
fs.writeFileSync(path.join(out, 'icon_fg.png'), render({ background: false, foreground: true, scale: 0.62 }));
console.log('ikon dibuat di', out);
