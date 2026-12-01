// 배치 미리보기 그리기: render.lua 가 만든 JSON 을 HTML 로 옮겨 PNG 로 저장한다.
//   node tests/render.js layout.json out.png
const fs = require('fs');
const { chromium } = require('playwright');

const [, , inPath, outPath] = process.argv;
const data = JSON.parse(fs.readFileSync(inPath, 'utf8'));
const M = data.main, PAD = 16;
const W = M.r - M.l, H = M.t - M.b;
const rgba = (c, a = 1) => c ? `rgba(${Math.round(c[0] * 255)},${Math.round(c[1] * 255)},${Math.round(c[2] * 255)},${(c[3] ?? 1) * a})` : 'transparent';
const X = v => v - M.l + PAD, Y = v => M.t - v + PAD;
const hash = s => { let h = 0; for (const ch of s) h = (h * 31 + ch.charCodeAt(0)) >>> 0; return h; };
const escapeHtml = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');

function wowText(t) {
  // |cffRRGGBB...|r 색상, |T...|t 아이콘 처리
  let out = '', open = 0;
  const re = /\|c[0-9a-fA-F]{2}([0-9a-fA-F]{6})|\|r|\|T([^|]*)\|t|\n|[^|\n]+|\|/g;
  let m;
  while ((m = re.exec(t))) {
    if (m[1]) { out += `<span style="color:#${m[1]}">`; open++; }
    else if (m[0] === '|r') { if (open) { out += '</span>'; open--; } }
    else if (m[2] !== undefined) {
      const name = m[2].split(':')[0].split('\\').pop();
      out += `<span class="ti" style="background:hsl(${hash(name) % 360},55%,45%)" title="${name}"></span>`;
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
    let inner = '';
    if (it.grad) style += `background:linear-gradient(to top, ${rgba(it.grad[0])}, ${rgba(it.grad[1])});`;
    else if (it.tex) {
      const name = it.tex.split('\\').pop();
      if (/TempPortraitAlphaMask/i.test(it.tex)) style += `background:${rgba(it.vertex || [0, 0, 0, .4])};border-radius:50%;`;
      else if (/LoadingScreens/i.test(it.tex)) style += `background:repeating-linear-gradient(45deg,rgba(255,255,255,.10) 0 12px,rgba(255,255,255,.03) 12px 24px);`;
      else if (/Minimap/i.test(it.tex)) continue;
      else {
        style += `background:hsl(${hash(name) % 360},45%,${it.vertex ? 25 : 38}%);overflow:hidden;`;
        inner = `<span class="iname">${name.replace(/^(INV_|Spell_|Ability_|Trade_)/, '').slice(0, 14)}</span>`;
      }
    } else style += `background:${rgba(it.color)};`;
    html += `<div class="r" style="${style}">${inner}</div>`;
  } else if (it.kind === 'FontString') {
    const c = it.c || {};
    let style = `font-size:${it.size}px;color:${rgba(it.color || [1, 1, 1, 1])};opacity:${it.a};`;
    if (it.outline) style += 'text-shadow:-1px 0 #000,1px 0 #000,0 -1px #000,0 1px #000;';
    else style += 'text-shadow:1px 1px 0 #000;';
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
  } else if (it.kind === 'Actor') {
    html += `<div class="actor" style="left:${l}px;top:${t}px;width:${w}px;height:${h}px;"><span>${it.label}</span></div>`;
  }
}

const page = `<!doctype html><meta charset="utf8"><style>
body{margin:0;background:#1b1d22;width:${W + PAD * 2}px;height:${H + PAD * 2}px;position:relative;overflow:hidden;
 font-family:"Noto Sans CJK KR","Noto Sans KR","NanumGothic","Malgun Gothic",sans-serif;}
.r,.t,.actor{position:absolute;box-sizing:border-box}
.t{white-space:nowrap;line-height:1.25;font-weight:600}
.ti{display:inline-block;width:1em;height:1em;vertical-align:-0.12em;border-radius:2px}
.iname{font-size:7px;color:rgba(255,255,255,.75);line-height:1;word-break:break-all;display:block;padding:1px}
.actor{border:1px dashed rgba(255,255,255,.75);background:rgba(120,200,255,.22);border-radius:40% 40% 8% 8%}
.actor span{position:absolute;left:0;right:0;bottom:2px;text-align:center;font-size:8px;color:#fff}
</style>${html}`;

(async () => {
  const browser = await chromium.launch();
  const p = await browser.newPage({ viewport: { width: Math.ceil(W + PAD * 2), height: Math.ceil(H + PAD * 2) }, deviceScaleFactor: Number(process.env.DSF || 2) });
  await p.setContent(page);
  await p.screenshot({ path: outPath });
  await browser.close();
  console.log('wrote', outPath);
})();
