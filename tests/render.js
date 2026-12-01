// 배치 미리보기 그리기: render.lua 가 만든 JSON 을 HTML 로 옮겨 PNG 로 저장한다.
//   python3 tests/tga2png.py AzerothIdle/Assets <png폴더>
//   lua5.1 tests/render.lua home layout.json
//   node tests/render.js layout.json out.png <png폴더>
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const [, , inPath, outPath, pngDir] = process.argv;
const data = JSON.parse(fs.readFileSync(inPath, 'utf8'));
const ROOT = path.resolve(__dirname, '..');
const FONT = path.join(ROOT, 'AzerothIdle', 'Assets', 'Fonts', 'Jua-Regular.ttf');
const M = data.main, PAD = 16;
const W = M.r - M.l, H = M.t - M.b;
const rgba = (c, a = 1) => c ? `rgba(${Math.round(c[0] * 255)},${Math.round(c[1] * 255)},${Math.round(c[2] * 255)},${(c[3] ?? 1) * a})` : 'transparent';
const X = v => v - M.l + PAD, Y = v => M.t - v + PAD;
const escapeHtml = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
const ADDON = 'Interface\\AddOns\\AzerothIdle\\Assets\\';

const sizeCache = {};
function pngFor(tex) {
  if (!tex || !tex.startsWith(ADDON)) return null;
  const rel = tex.slice(ADDON.length).replace(/\\/g, '/').replace(/\.tga$/i, '');
  const file = path.join(pngDir, rel + '.png');
  if (!(file in sizeCache)) {
    if (!fs.existsSync(file)) { sizeCache[file] = null; console.error('missing texture', tex); }
    else { const b = fs.readFileSync(file); sizeCache[file] = { w: b.readUInt32BE(16), h: b.readUInt32BE(20) }; }
  }
  return sizeCache[file] ? { file, ...sizeCache[file] } : null;
}

// 텍스처 조각을 그리는 CSS (texcoord 로 잘라 늘린다)
function texStyle(png, coords, w, h) {
  let [l, r, t, b] = coords || [0, 1, 0, 1];
  let flip = false;
  if (r < l) { [l, r] = [r, l]; flip = true; }
  const sx = w / ((r - l) * png.w), sy = h / ((b - t) * png.h);
  const url = 'file://' + png.file.replace(/ /g, '%20');
  const size = `${png.w * sx}px ${png.h * sy}px`, pos = `${-l * png.w * sx}px ${-t * png.h * sy}px`;
  return { url, size, pos, flip };
}

function wowText(t) {
  // |cffRRGGBB...|r 색상, |T경로:높이:너비:x:y:텍스처너비:텍스처높이:l:r:t:b|t 아이콘 처리
  let out = '', open = 0;
  const re = /\|c[0-9a-fA-F]{2}([0-9a-fA-F]{6})|\|r|\|T([^|]*)\|t|\n|[^|\n]+|\|/g;
  let m;
  while ((m = re.exec(t))) {
    if (m[1]) { out += `<span style="color:#${m[1]}">`; open++; }
    else if (m[0] === '|r') { if (open) { out += '</span>'; open--; } }
    else if (m[2] !== undefined) {
      const p = m[2].split(':');
      const png = pngFor(p[0]);
      const size = Number(p[1]) || 14;
      if (png && p.length >= 11) {
        const c = [p[7] / png.w, p[8] / png.w, p[9] / png.h, p[10] / png.h];
        const s = texStyle(png, c, size, size);
        out += `<span class="ti px" style="width:${size}px;height:${size}px;background-image:url('${s.url}');background-size:${s.size};background-position:${s.pos}"></span>`;
      } else out += `<span class="ti" style="width:${size}px;height:${size}px;background:#888"></span>`;
    }
    else if (m[0] === '\n') out += '<br>';
    else out += escapeHtml(m[0]);
  }
  while (open--) out += '</span>';
  return out;
}

let html = '';
for (const it of data.items) {
  const l = X(it.l), t = Y(it.t), w = it.r - it.l, h = it.t - it.b;
  if (it.kind === 'Texture') {
    if (w <= 0 || h <= 0) continue;
    let style = `left:${l}px;top:${t}px;width:${w}px;height:${h}px;opacity:${it.a};`;
    if (it.clip) {
      const [cl, cb, cr, ct] = it.clip;
      if (it.r <= cl || it.l >= cr || it.t <= cb || it.b >= ct) continue;
      const flipped = it.coords && it.coords[1] < it.coords[0];
      let il = Math.max(0, cl - it.l), ir = Math.max(0, it.r - cr);
      if (flipped) [il, ir] = [ir, il];        // 좌우 반전된 요소는 잘라내는 쪽도 반대
      style += `clip-path:inset(${Math.max(0, it.t - ct)}px ${ir}px ${Math.max(0, cb - it.b)}px ${il}px);`;
    }
    const png = pngFor(it.tex);
    if (it.grad) style += `background:linear-gradient(to top, ${rgba(it.grad[0])}, ${rgba(it.grad[1])});`;
    else if (png) {
      const s = texStyle(png, it.coords, w, h);
      style += `background-image:url('${s.url}');background-size:${s.size};background-position:${s.pos};background-repeat:no-repeat;`;
      if (it.filter === 'NEAREST') style += 'image-rendering:pixelated;';
      const v = it.vertex;
      if (v && (v[0] < 0.995 || v[1] < 0.995 || v[2] < 0.995)) {
        // 색조: 곱하기 혼합 + 원본 투명도로 잘라내기
        style += `background-color:${rgba([v[0], v[1], v[2], 1])};background-blend-mode:multiply;` +
          `-webkit-mask-image:url('${s.url}');-webkit-mask-size:${s.size};-webkit-mask-position:${s.pos};-webkit-mask-repeat:no-repeat;`;
      }
      if (v && v[3] !== undefined && v[3] < 1) style += `opacity:${it.a * v[3]};`;
      let tf = '';
      if (s.flip) tf += 'scaleX(-1)';
      if (tf) style += `transform:${tf};`;
      if (it.desat) style += 'filter:grayscale(1);';
    } else if (it.tex) {
      style += 'background:#f0f;';       // 찾지 못한 텍스처는 눈에 띄게
    } else style += `background:${rgba(it.color)};`;
    html += `<div class="r" style="${style}"></div>`;
  } else if (it.kind === 'FontString') {
    const c = it.c || {};
    let style = `font-size:${it.size}px;color:${rgba(it.color || [1, 1, 1, 1])};opacity:${it.a};`;
    if (it.outline) style += 'text-shadow:-1px 0 #1a0f08,1px 0 #1a0f08,0 -1px #1a0f08,0 1px #1a0f08;';
    let tx = '0', ty = '0';
    if (it.w) {
      style += `width:${it.w}px;text-align:${it.justify.toLowerCase()};white-space:normal;`;
      if (c.l != null) style += `left:${X(c.l)}px;`;
      else if (c.r != null) style += `left:${X(c.r) - it.w}px;`;
      else style += `left:${X(c.cx) - it.w / 2}px;`;
    } else if (c.l != null && c.r != null) {
      style += `left:${X(c.l)}px;width:${c.r - c.l}px;text-align:${it.justify.toLowerCase()};`;
    } else if (c.l != null) style += `left:${X(c.l)}px;`;
    else if (c.r != null) { style += `left:${X(c.r)}px;`; tx = '-100%'; }
    else { style += `left:${X(c.cx)}px;`; tx = '-50%'; }
    if (c.t != null) style += `top:${Y(c.t)}px;`;
    else if (c.b != null) { style += `top:${Y(c.b)}px;`; ty = '-100%'; }
    else { style += `top:${Y(c.cy)}px;`; ty = '-50%'; }
    style += `transform:translate(${tx},${ty});`;
    html += `<div class="t" style="${style}">${wowText(it.text)}</div>`;
  }
}

const page = `<!doctype html><meta charset="utf8"><style>
@font-face{font-family:"Jua";src:url("file://${FONT}")}
body{margin:0;background:#15171c;width:${W + PAD * 2}px;height:${H + PAD * 2}px;position:relative;overflow:hidden;
 font-family:"Jua","NanumGothic",sans-serif;}
.r,.t{position:absolute;box-sizing:border-box}
.t{white-space:nowrap;line-height:1.2}
.px{image-rendering:pixelated}
.ti{display:inline-block;vertical-align:-0.15em;background-repeat:no-repeat}
</style>${html}`;

(async () => {
  const htmlPath = outPath.replace(/\.png$/, '.html');
  fs.writeFileSync(htmlPath, page);
  const browser = await chromium.launch();
  const p = await browser.newPage({ viewport: { width: Math.ceil(W + PAD * 2), height: Math.ceil(H + PAD * 2) }, deviceScaleFactor: Number(process.env.DSF || 2) });
  await p.goto('file://' + path.resolve(htmlPath));
  await p.waitForTimeout(500);
  await p.screenshot({ path: outPath });
  await browser.close();
  console.log('wrote', outPath);
})();
