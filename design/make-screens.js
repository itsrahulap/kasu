const fs = require('fs');

const C = { bg: '#F2F6F9', card: '#FFFFFF', ink: '#1A1C1F', mute: '#4C4F54', line: '#E4E8EE', nav: '#F9FAFE', pill: '#E4E9F0',
  edge: '#A8AFBA', accent: '#0B6B50', onp: '#FDFDFD', inc: '#27A048', exp: '#E0503E', warn: '#E8890C' };
const DARK = { [C.bg]: '#101113', [C.card]: '#1C1D20', [C.ink]: '#E5E5E5', [C.mute]: '#A9AAAD', [C.line]: '#2E3035', [C.nav]: '#18191C',
  [C.pill]: '#2D3036', [C.edge]: '#4A4E57', [C.accent]: '#2FBF8F', [C.onp]: '#04120D' };
const K = { salary: '#0B6B50', bank: '#4E6E66', cash: '#3E9E78', card: '#1F9D78',
  home: '#0B6B50', food: '#1F9D78', bag: '#3FB68E', car: '#5FA892', bill: '#2C7A64', other: '#6E8781' };

const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
const t = (x, y, s, o = {}) =>
  `<text x="${x}" y="${y}" font-size="${o.size || 14}" font-weight="${o.w || 400}" fill="${o.fill || C.ink}" text-anchor="${o.a || 'start'}">${esc(s)}</text>`;
const r = (x, y, w, h, fill = C.card, rx = 12, stroke) =>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rx}" fill="${fill}"${stroke ? ` stroke="${stroke}"` : ''}/>`;
const circle = (x, y, rad, fill) => `<circle cx="${x}" cy="${y}" r="${rad}" fill="${fill}"/>`;
const hline = (y, x1 = 27, x2 = 363) => `<path d="M${x1} ${y}H${x2}" stroke="${C.line}"/>`;

const ICONS = {
  home: 'M3 11 12 4l9 7M5 10v10h14V10',
  donut: 'M10 3.2A9 9 0 0 0 10 20.8M14 20.8A9 9 0 0 0 14 3.2',
  chart: 'M4 4h16v16H4zM8 16v-5M12 16V8M16 16v-3',
  list: 'M7 4H5v17h14V4h-2M8 2h8v4H8zM8 11h8M8 15h8',
  card: 'M3 6h18v12H3zM3 10h18M7 15h3',
  bill: 'M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6',
  cash: 'M2 7h20v10H2zM12 9.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 1 0 0-5M5 12h.01M19 12h.01',
  salary: 'M3 8h18v12H3zM8 8V5h8v3M3 13h18',
  bank: 'M3 9l9-5 9 5zM5 10v8M10 10v8M14 10v8M19 10v8M3 20h18',
  food: 'M7 3v8M5 3v5a2 2 0 0 0 4 0V3M7 11v10M17 3c-2 1-3 4-3 8h3v10',
  bag: 'M5 8h14l-1 13H6zM9 8V6a3 3 0 0 1 6 0v2',
  car: 'M4 16V11l2-5h12l2 5v5zM4 11h16M7 16v3M17 16v3',
  bolt: 'M13 2 5 14h6l-1 8 9-13h-6z',
  wifi: 'M3 9a14 14 0 0 1 18 0M6 13a9 9 0 0 1 12 0M9.5 16.5a4 4 0 0 1 5 0M12 20h.01',
  drop: 'M12 3c4 5 6 8 6 11a6 6 0 0 1-12 0c0-3 2-6 6-11z',
  play: 'M4 5h16v14H4zM10 9l5 3-5 3z',
  back: 'M19 12H5M11 5l-7 7 7 7',
  left: 'M14 6l-6 6 6 6',
  right: 'M10 6l6 6-6 6',
  gear: 'M12 9a3 3 0 1 0 0 6 3 3 0 1 0 0-6M10 3h4l.5 2.6 1.6.9 2.5-.9 2 3.5-2 1.7v2.4l2 1.7-2 3.5-2.5-.9-1.6.9L14 21h-4l-.5-2.6-1.6-.9-2.5.9-2-3.5 2-1.7v-2.4l-2-1.7 2-3.5 2.5.9 1.6-.9z',
  plus: 'M12 5v14M5 12h14',
  check: 'M5 12l5 5 9-10',
  search: 'M11 4a7 7 0 1 0 0 14 7 7 0 1 0 0-14M16 16l5 5',
  calendar: 'M4 6h16v15H4zM4 10h16M8 3v4M16 3v4M8 14h3v3H8z',
  grid: 'M3 6h18v12H3zM3 12h18M9 6v12M15 6v12',
  clock: 'M12 3a9 9 0 1 0 0 18 9 9 0 1 0 0-18M12 7v5l3 2',
  filter: 'M4 7h16M7 12h10M10 17h4',
  edit: 'M4 20h4L19 9l-4-4L4 16zM13 7l4 4',
  mail: 'M3 6h18v12H3zM3 7l9 7 9-7',
  lock: 'M6 11h12v10H6zM9 11V7a3 3 0 0 1 6 0v4',
  bell: 'M6 16V10a6 6 0 0 1 12 0v6l2 2H4zM10 21h4',
  up: 'M12 19V5M6 11l6-6 6 6',
  down: 'M12 5v14M6 13l6 6 6-6',
  moon: 'M20 14A8 8 0 1 1 10 4a6 6 0 0 0 10 10z',
  trash: 'M5 7h14M9 7V4h6v3M7 7l1 14h8l1-14',
  backspace: 'M8 5h13v14H8l-6-7zM11 9l6 6M17 9l-6 6',
  target: 'M12 3a9 9 0 1 0 9 9M12 8a4 4 0 1 0 4 4M12 12l8-8',
};
const icon = (name, x, y, color = C.mute, size = 22, width = 2) => {
  if (!ICONS[name]) throw new Error('no icon ' + name);
  return `<g transform="translate(${x - size / 2} ${y - size / 2}) scale(${size / 24})" fill="none" stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"><path d="${ICONS[name]}"/></g>`;
};
const tile = (name, x, y, color, size = 35) => r(x - size / 2, y - size / 2, size, size, color, size * 0.27) + icon(name, x, y, '#fff', size * 0.58);
const dot = (name, x, y, color, rad = 21) => circle(x, y, rad, color) + icon(name, x, y, '#fff', rad * 1.1);
const inr = v => (v < 0 ? '−' : '') + '₹' + Math.abs(v).toLocaleString('en-IN');

const title = (s, right) => t(16, 131, s, { size: 22 }) + (right ? icon(right, 363, 123, C.mute, 24, 2.2) : '');
const sub = (s, right) => icon('back', 28, 68, C.ink, 24) + t(56, 76, s, { size: 20 }) + (right ? icon(right, 360, 68, C.mute, 24) : '');
const card = (y, h) => r(12, y, 366, h);
const head = (y, s, right) => t(27, y, s, { size: 15, w: 600 }) + (right === '>' ? icon('right', 351, y - 5, C.ink, 22) : right ? t(363, y, right, { size: 13, w: 600, fill: C.accent, a: 'end' }) : '');

const row = (y, ic, color, name, note, amt, amtColor, time, noteColor, noteIcon) =>
  tile(ic, 33, y, color) + t(65, y - 3, name, { size: 14 }) + icon(noteIcon, 71, y + 12, noteColor, 12) + t(80, y + 16, note, { size: 12, w: 600, fill: noteColor }) +
  t(374, y - 3, amt, { a: 'end', size: 14, fill: amtColor }) + t(374, y + 16, time, { size: 11, fill: C.mute, a: 'end' });
const inCard = (y, ic, color, name, note, amt, amtColor = C.ink, extra) =>
  tile(ic, 46, y, color) + t(76, y - 3, name, { size: 14 }) + t(76, y + 15, note, { size: 12, fill: C.mute }) +
  t(362, extra ? y - 3 : y + 5, amt, { a: 'end', size: 14, fill: amtColor }) + (extra ? t(362, y + 15, extra, { size: 11, fill: C.mute, a: 'end' }) : '');
const group = (y, name, rows, right) =>
  card(y, rows.length * 56 + 46) + head(y + 27, name, right) + rows.map((a, i) => inCard(y + 61 + i * 56, ...a)).join('');

const period = (y, name) =>
  icon('calendar', 27, y, C.ink, 22) + t(50, y + 5, name, { size: 15, w: 600 }) +
  icon('left', 265, y, C.ink) + icon('right', 310, y, C.edge) + icon('filter', 356, y, C.ink);

const segmented = (y, names, on = [0]) => {
  const x0 = 14, W = 362, w = W / names.length, h = 34;
  return `<clipPath id="seg${y}"><rect x="${x0}" y="${y}" width="${W}" height="${h}" rx="${h / 2}"/></clipPath>` +
    `<g clip-path="url(#seg${y})">${on.map(i => r(x0 + i * w, y, w, h, C.pill, 0)).join('')}</g>` +
    r(x0, y, W, h, 'none', h / 2, C.edge) +
    names.map((n, i) => {
      const cx = x0 + i * w + w / 2, sel = on.includes(i);
      return (i ? `<path d="M${x0 + i * w} ${y}v${h}" stroke="${C.edge}"/>` : '') +
        (sel ? icon('check', cx - n.length * 3.6 - 9, y + h / 2, C.ink, 16) : '') + t(cx + (sel ? 9 : 0), y + 22, n, { size: 13, w: 600, a: 'middle' });
    }).join('');
};

const bar = (x, y, w, pct, color) => r(x, y, w, 5, C.line, 2.5) + r(x, y, w * Math.min(pct, 1), 5, color, 2.5);
const button = (y, s, x = 16, w = 358, soft) => r(x, y, w, 42, soft ? C.pill : C.accent, 21) + t(x + w / 2, y + 26, s, { a: 'middle', w: 600, size: 14, fill: soft ? C.ink : C.onp });
const fab = `<g filter="url(#shadow)">${r(322, 677, 53, 53, C.accent, 16)}</g>` + icon('plus', 348.5, 703.5, C.onp, 24);

const nav = active => r(0, 768, 390, 99, C.nav, 0) +
  [['home', 'Home'], ['donut', 'Categories'], ['chart', 'Analytics'], ['list', 'Transactions']].map(([ic, n], i) => {
    const x = [46, 145, 244, 344][i], on = n === active;
    return (on ? r(x - 27, 779, 54, 31, C.pill, 15.5) : '') + icon(ic, x, 794, C.mute, 22, on ? 2.8 : 2) +
      t(x, 827, n, { size: 12, w: 600, a: 'middle', fill: on ? C.accent : C.mute });
  }).join('');

const CATS = [['Housing', 15000, K.home, 'home'], ['Food & Drinks', 9640, K.food, 'food'], ['Shopping', 7310, K.bag, 'bag'],
  ['Transport', 4180, K.car, 'car'], ['Bills', 3950, K.bill, 'bill'], ['Other', 1200, K.other, 'list']];
const TOTAL = CATS.reduce((s, c) => s + c[1], 0);
if (TOTAL !== 41280) throw new Error('category total ' + TOTAL);
const donut = (cx, cy, rad, width) => {
  const len = 2 * Math.PI * rad;
  let off = 0;
  return CATS.map(([, v, col]) => {
    const s = `<circle cx="${cx}" cy="${cy}" r="${rad}" fill="none" stroke="${col}" stroke-width="${width}" stroke-dasharray="${v / TOTAL * len - 3} ${len}" stroke-dashoffset="${-off}" transform="rotate(-90 ${cx} ${cy})"/>`;
    off += v / TOTAL * len;
    return s;
  }).join('');
};

const balanceChart = (() => {
  const v = [42, 127, 112, 110, 108, 104, 101, 100, 99, 96, 95, 93, 92, 91, 90, 89, 89, 88, 88, 88, 87, 87, 86];
  const Y = n => 457 - n * 0.96;
  const pts = v.map((n, i) => `${(80 + i * (283 / (v.length - 1))).toFixed(1)} ${Y(n).toFixed(1)}`).join('L');
  return `<linearGradient id="fade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${C.accent}" stop-opacity=".28"/><stop offset="1" stop-color="${C.accent}" stop-opacity="0"/></linearGradient>` +
    [0, 50, 100, 150].map(n => `<path d="M80 ${Y(n)}H363" stroke="${C.line}"/>` + t(74, Y(n) + 4, '₹' + n + (n ? 'k' : ''), { size: 11, fill: C.mute, a: 'end' })).join('') +
    `<path d="M${pts}L363 457H80z" fill="url(#fade)"/><path d="M${pts}" fill="none" stroke="${C.accent}" stroke-width="2.5" stroke-linejoin="round"/>` +
    ['1 Dec', '8 Dec', '15 Dec', '23 Dec'].map((d, i) => t(80 + i * 94.3, 474, d, { size: 11, fill: C.mute, a: i === 3 ? 'end' : 'start' })).join('');
})();

const trendLines = (() => {
  const X = i => 56 + i * (322 / 11), Y = v => 440 - v * 2.1;
  const line = (values, color, id) => {
    const d = values.map((v, i) => i ? `C${X(i - 0.5)} ${Y(values[i - 1])} ${X(i - 0.5)} ${Y(v)} ${X(i)} ${Y(v)}` : `M${X(0)} ${Y(v)}`).join('');
    return `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${color}" stop-opacity=".25"/><stop offset="1" stop-color="${color}" stop-opacity="0"/></linearGradient>` +
      `<path d="${d}L${X(11)} 440H${X(0)}z" fill="url(#${id})"/><path d="${d}" fill="none" stroke="${color}" stroke-width="2" stroke-linejoin="round"/>`;
  };
  return [0, 25, 50, 75, 100].map(n => `<path d="M56 ${Y(n)}H378" stroke="${C.line}"/>` + t(50, Y(n) + 4, '₹' + n + (n ? 'k' : ''), { size: 11, fill: C.mute, a: 'end' })).join('') +
    line([72, 72, 72, 72, 72, 72, 78, 78, 78, 85, 85, 85], C.inc, 'fillIn') + line([50, 47, 58, 52, 61, 49, 52, 49, 55, 61, 48, 41], C.exp, 'fillOut') +
    [['Jan 26', 0, 'start'], ['May 26', 4, 'middle'], ['Sep 26', 8, 'middle'], ['Dec 26', 11, 'end']].map(([m, i, a]) => t(X(i), 460, m, { size: 11, fill: C.mute, a })).join('');
})();

const account = (x, y, ic, color, name, amt) =>
  tile(ic, x, y, color, 38) + t(x + 31, y - 4, name, { size: 13, fill: C.mute }) + t(x + 31, y + 15, inr(amt), { size: 14, fill: amt < 0 ? C.exp : C.ink });

const arrow = (y, ic, color, name, amt) => circle(34, y - 5, 9, color) + icon(ic, 34, y - 5, '#fff', 13, 3) + t(50, y, name, { fill: C.mute }) + t(363, y, amt, { a: 'end', w: 600 });
const cashFlow = y => card(y, 162) + head(y + 28, 'Cash flow') + t(27, y + 46, 'December 2026', { size: 12, fill: C.mute }) +
  arrow(y + 75, 'up', C.inc, 'Income', '₹85,000') + arrow(y + 108, 'down', C.exp, 'Expenses', '₹41,280') + hline(y + 124) + t(27, y + 149, 'Total:', { fill: C.mute }) + t(363, y + 149, '₹43,720', { a: 'end', w: 600 });

const ringed = (x, y, ic, color, pct, ringColor) => {
  const len = 2 * Math.PI * 22;
  return `<circle cx="${x}" cy="${y}" r="22" fill="none" stroke="${ringColor}" stroke-width="3.5" stroke-dasharray="${Math.min(pct, 1) * len} ${len}" transform="rotate(-90 ${x} ${y})"/>` +
    dot(ic, x, y, color, 17) + t(x, y + 34, Math.round(pct * 100) + '%', { size: 11, w: 600, fill: C.mute, a: 'middle' });
};
const BUDGETS = [['Total', 25080, 31000, K.other, 'target'], ['Food & Drinks', 9640, 12000, K.food, 'food'], ['Shopping', 7310, 8000, K.bag, 'bag'], ['Transport', 4180, 6000, K.car, 'car'], ['Bills', 3950, 5000, K.bill, 'bill']];
const budgetRows = y => BUDGETS.map(([n, s, l, col, ic], i) => {
  const cy = y + i * 74, p = s / l;
  return ringed(53, cy, ic, col, p, p > 0.9 ? C.warn : C.inc) + t(92, cy - 3, n, { size: 15 }) + t(92, cy + 15, `${inr(s)} of ${inr(l)}`, { size: 12, fill: C.mute }) +
    t(362, cy + 5, inr(l - s), { size: 15, fill: C.inc, a: 'end' });
}).join('');

const sheetChips = (y, items) => {
  let x = 16;
  return items.map(([ic, color, name, note, on]) => {
    const w = Math.max(name.length * 8, note ? note.length * 7 : 0) + 56, h = note ? 46 : 40;
    const s = r(x, y, w, h, on ? color : C.pill, 12) + (on ? circle(x + 22, y + h / 2, 15, '#FFFFFF33') + icon(ic, x + 22, y + h / 2, '#fff', 18) : tile(ic, x + 22, y + h / 2, color, 30)) +
      t(x + 44, y + (note ? 20 : 25), name, { size: 14, fill: on ? '#fff' : C.ink }) + (note ? t(x + 44, y + 37, note, { size: 11, fill: on ? '#fff' : C.mute }) : '');
    x += w + 8;
    return s;
  }).join('');
};

const addSheet = (() => {
  const col = i => 46 + i * 74.5;
  const key = (i, j, s) => t(col(i), 620 + j * 58, s, { size: 24, a: 'middle' });
  return r(0, 0, 390, 867, '#00000059', 36) +
    `<path d="M0 96Q0 72 24 72H366Q390 72 390 96V831Q390 867 354 867H36Q0 867 0 831Z" fill="${C.bg}"/>` + r(177, 82, 36, 4, C.edge, 2) +
    segmented(98, ['Income', 'Expense', 'Transfer'], [1]) +
    icon('left', 30, 158, C.ink) + icon('calendar', 108, 158, C.ink, 20) + t(124, 163, 'Wed, 23 Dec', { w: 600 }) + r(228, 142, 102, 32, C.pill, 16) + icon('clock', 246, 158, C.ink, 18) + t(260, 163, '5:30 PM', { w: 600 }) + icon('right', 360, 158, C.ink) +
    sheetChips(186, [['cash', K.cash, 'Cash', '₹3,850', true], ['bank', K.bank, 'HDFC', '₹82,450'], ['card', K.card, 'Card', '−₹18,420']]) +
    t(195, 280, '₹320', { size: 34, fill: C.exp, a: 'middle' }) + hline(294, 48, 342) +
    r(14, 306, 362, 40, C.pill) + t(195, 331, 'Vegetables', { size: 15, a: 'middle' }) +
    sheetChips(358, [['food', K.food, 'Food', null, true], ['bag', K.bag, 'Shopping'], ['car', K.car, 'Transport']]) +
    sheetChips(406, [['food', K.food, 'Groceries', null, true], ['food', K.food, 'Delivery'], ['food', K.food, 'Restaurant']]) +
    `<path d="M0 596Q0 572 24 572H366Q390 572 390 596V831Q390 867 354 867H36Q0 867 0 831Z" fill="${C.card}"/>` +
    ['÷', '×', '−', '+'].map((k, j) => key(0, j, k)).join('') +
    [['7', '4', '1'], ['8', '5', '2', '0'], ['9', '6', '3', '.']].map((c, i) => c.map((k, j) => key(i + 1, j, k)).join('')).join('') +
    icon('trash', col(1), 786, C.ink, 24) + icon('backspace', col(4), 612, C.ink, 26) + icon('bolt', col(4), 670, C.accent, 24) +
    r(col(4) - 30, 704, 60, 108, C.accent, 20) + icon('check', col(4), 758, C.onp, 30, 2.6);
})();

const day = (y, n, name, total) =>
  t(32, y + 5, n, { size: 16, w: 600, a: 'middle' }) + t(57, y - 3, name, { size: 13 }) + t(57, y + 14, 'December 2026', { size: 12 }) + t(374, y + 4, '∑ ' + total, { size: 12, fill: C.exp, a: 'end' });

const screens = {
  '01-home': ['Home',
    title('Home', 'gear') +
    card(153, 388) + head(184, 'Total balance') + icon('filter', 352, 179, C.ink) +
    t(27, 228, '₹85,950', { size: 30 }) + t(27, 276, '+₹43,720', { fill: C.inc }) + t(107, 276, 'December', { fill: C.mute }) + icon('left', 295, 271, C.edge) + icon('right', 340, 271, C.edge) +
    balanceChart +
    r(105, 492, 80, 34, C.accent, 17) + ['Week', 'Month', 'Year', 'All'].map((n, i) => t(65 + i * 80, 514, n, { size: 13, w: 600, a: 'middle', fill: i === 1 ? C.onp : C.mute })).join('') +
    card(549, 165) + head(580, 'Accounts', '>') +
    account(50, 622, 'bank', K.salary, 'HDFC salary', 82450) + account(224, 622, 'bank', K.bank, 'SBI savings', 24300) +
    account(50, 679, 'cash', K.cash, 'Cash', 3850) + account(224, 679, 'card', K.card, 'Credit cards', -24650) +
    card(722, 58) + head(750, 'Cash flow') +
    fab + nav('Home')],

  '02-home-more': ['Home, scrolled: money tools',
    title('Home', 'gear') +
    card(153, 108) + [['cash', 'Cash', '₹3,850', K.cash], ['salary', 'Salary', '₹85,000', K.salary], ['card', 'Cards', '₹24,650', K.card], ['bill', 'Bills', '₹38,749', K.bill]]
      .map(([ic, n, a, col], i) => { const x = 58 + i * 91; return dot(ic, x, 190, col, 21) + t(x, 230, n, { size: 13, a: 'middle' }) + t(x, 248, a, { size: 11, fill: C.mute, a: 'middle' }); }).join('') +
    group(269, 'Due soon', [['drop', K.bill, 'Water bill', 'Overdue by 3 days', '₹420', C.exp], ['bolt', K.cash, 'Electricity', 'Due in 5 days', '₹1,840']], 'All bills') +
    card(435, 112) + head(464, 'December salary', '>') + t(27, 494, '₹85,000', { size: 20 }) + bar(27, 508, 336, 41280 / 85000, C.accent) + t(27, 532, 'Spent ₹41,280', { size: 12, fill: C.mute }) + t(363, 532, '₹43,720 left', { size: 12, w: 600, fill: C.inc, a: 'end' }) +
    cashFlow(555) + card(725, 55) + head(752, 'Categories') +
    fab + nav('Home')],

  '03-home-charts': ['Home, scrolled: categories and budgets',
    title('Home', 'gear') +
    card(153, 208) + head(181, 'Categories') + t(27, 199, 'December 2026', { size: 12, fill: C.mute }) +
    donut(84, 279, 50, 13) + t(84, 284, 'Expense', { size: 13, w: 600, fill: C.exp, a: 'middle' }) +
    CATS.slice(0, 5).map(([n, v, col, ic], i) => { const y = 215 + i * 30; return dot(ic, 169, y, col, 12) + t(188, y + 5, n, { size: 13, fill: C.mute }) + t(363, y + 5, inr(v), { size: 13, fill: C.exp, a: 'end' }); }).join('') +
    card(369, 411) + head(400, 'Budgets', '>') + budgetRows(441) +
    fab + nav('Home')],

  '04-categories': ['Categories',
    title('Categories', 'edit') + segmented(158, ['Expense', 'Income']) + period(232, 'December 2026') +
    card(267, 513) + donut(195, 377, 84, 21) + t(195, 385, '₹41,280', { size: 22, fill: C.exp, a: 'middle' }) +
    CATS.slice(0, 4).map(([n, v, col, ic], i) => {
      const y = 513 + i * 63;
      return dot(ic, 55, y, col) + t(90, y - 4, n, { size: 15, fill: C.mute }) + r(90, y + 12, v / TOTAL * 230, 5, col, 2.5) +
        t(355, y - 4, inr(v), { size: 15, fill: C.exp, a: 'end' }) + t(355, y + 18, Math.round(v / TOTAL * 100) + '%', { size: 12, fill: C.mute, a: 'end' });
    }).join('') +
    fab + nav('Categories')],

  '05-analytics': ['Analytics',
    title('Analytics') + period(180, '2026') + trendLines +
    r(12, 475, 76, 30, C.pill, 15) + t(50, 495, 'Income', { size: 13, w: 600, a: 'middle' }) + r(96, 475, 90, 30, C.pill, 15) + t(141, 495, 'Expenses', { size: 13, w: 600, a: 'middle' }) + t(218, 495, 'Total', { size: 13, w: 600, fill: C.mute, a: 'middle' }) +
    icon('chart', 320, 490, C.ink, 18) + t(372, 495, 'Month', { size: 13, w: 600, a: 'end' }) +
    card(517, 153) + head(545, 'Cash flow') + t(27, 562, '2026', { size: 12, fill: C.mute }) +
    circle(35, 586, 7, C.inc) + t(50, 591, 'Income', { fill: C.mute }) + t(363, 591, '₹9,21,000', { fill: C.inc, a: 'end' }) +
    circle(35, 613, 7, C.exp) + t(50, 618, 'Expenses', { fill: C.mute }) + t(363, 618, '₹6,23,000', { fill: C.exp, a: 'end' }) +
    hline(631) + t(50, 655, 'Total:', { fill: C.mute }) + t(363, 655, '+₹2,98,000', { fill: C.inc, a: 'end' }) +
    card(678, 102) + head(706, 'Average') + t(27, 723, '2026', { size: 12, fill: C.mute }) +
    [['Day', '₹2,579', '₹1,745'], ['Week', '₹18,067', '₹12,221']].map(([n, i, e], k) => t(27, 744 + k * 20, n) + t(276, 744 + k * 20, i, { fill: C.inc, a: 'end' }) + t(363, 744 + k * 20, e, { fill: C.exp, a: 'end' })).join('') +
    nav('Analytics')],

  '06-transactions': ['Transactions',
    icon('search', 33, 80, C.mute, 22) + t(61, 85, 'Search for notes, categories', { size: 15, fill: C.mute }) + icon('grid', 310, 80) + icon('calendar', 356, 80) +
    period(133, 'December 2026') +
    t(72, 172, '₹85,000', { size: 12, fill: C.inc, a: 'middle' }) + t(195, 172, '₹41,280', { size: 12, fill: C.exp, a: 'middle' }) + t(318, 172, '∑ +₹43,720', { size: 12, fill: C.inc, a: 'middle' }) +
    day(204, '23', 'Wednesday', '−₹1,961') +
    row(259, 'food', K.food, 'Food & Drinks • Delivery', 'HDFC card', '₹486', C.exp, '8:40 PM', K.card, 'card') +
    row(320, 'car', K.car, 'Transport • Fuel', 'HDFC card', '₹1,475', C.exp, '9:15 AM', K.card, 'card') +
    hline(355, 8, 382) + day(386, '22', 'Tuesday', '−₹2,519') +
    row(441, 'bag', K.bag, 'Shopping • Online', 'HDFC card', '₹2,199', C.exp, '6:02 PM', K.card, 'card') +
    row(502, 'food', K.food, 'Food & Drinks • Groceries', 'Cash', '₹320', C.exp, '5:30 PM', K.cash, 'cash') +
    row(563, 'cash', K.other, 'Transfer • ATM', 'HDFC salary → Cash', '₹2,000', C.mute, '11:00 AM', K.bank, 'bank') +
    hline(598, 8, 382) + day(629, '21', 'Monday', '−₹150') +
    row(684, 'car', K.car, 'Transport • Auto', 'Cash', '₹150', C.exp, '7:12 PM', K.cash, 'cash') +
    fab + nav('Transactions')],

  '07-add-transaction': ['Add transaction', title('Home', 'gear') + card(153, 388) + addSheet],

  '08-budgets': ['Budgets', sub('Budgets', 'plus') + period(122, 'December 2026') + card(148, 390) + budgetRows(188)],

  '09-cash': ['Cash',
    sub('Cash') + card(104, 148) + head(134, 'Cash in wallet') + t(27, 176, '₹3,850', { size: 30 }) + t(27, 198, 'Last counted 20 Dec', { size: 12, fill: C.mute }) +
    hline(212) + t(27, 236, '1 Dec ₹2,600  ·  in ₹5,000  ·  spent ₹3,750', { size: 12, fill: C.mute }) +
    button(262, 'Add cash', 12, 179) + button(262, 'Count cash', 199, 179, true) +
    group(314, 'December', [
      ['food', K.food, 'Food & Drinks • Groceries', '22 Dec', '−₹320', C.exp],
      ['cash', K.other, 'Transfer • ATM', '22 Dec · from HDFC salary', '+₹2,000', C.inc],
      ['car', K.car, 'Transport • Auto', '21 Dec', '−₹150', C.exp],
      ['edit', K.other, 'Count adjustment', '20 Dec · missing cash', '−₹80', C.exp],
      ['food', K.food, 'Food & Drinks • Snacks', '19 Dec', '−₹90', C.exp],
    ])],

  '10-salary': ['Salary',
    sub('Salary', 'plus') + card(104, 164) + head(134, 'December salary') + t(27, 176, '₹85,000', { size: 30, fill: C.inc }) + t(27, 198, 'Credited 1 Dec · next on 1 Jan', { size: 12, fill: C.mute }) +
    bar(27, 214, 336, 41280 / 85000, C.accent) + t(27, 244, 'Spent ₹41,280', { size: 12, fill: C.mute }) + t(363, 244, '₹43,720 left', { size: 12, w: 600, fill: C.inc, a: 'end' }) +
    card(276, 204) + head(306, 'Last 6 months') +
    [['Jul', 78], ['Aug', 78], ['Sep', 78], ['Oct', 85], ['Nov', 85], ['Dec', 85]].map(([m, v], i) =>
      r(44 + i * 54, 450 - v * 1.3, 30, v * 1.3, i === 5 ? C.accent : C.pill, 6) + t(59 + i * 54, 444 - v * 1.3, v + 'k', { size: 11, a: 'middle', fill: C.mute }) + t(59 + i * 54, 468, m, { size: 11, a: 'middle', fill: C.mute })).join('') +
    group(488, 'History', [
      ['salary', K.salary, 'December 2026', '1 Dec · HDFC salary', '₹85,000', C.inc],
      ['salary', K.salary, 'November 2026', '1 Nov · HDFC salary', '₹85,000', C.inc],
      ['salary', K.salary, 'October 2026', '1 Oct · raise of ₹7,000', '₹85,000', C.inc],
    ])],

  '11-cards': ['Cards',
    sub('Cards', 'plus') + card(104, 86) + t(27, 134, 'Outstanding', { size: 12, fill: C.mute }) + t(27, 168, '₹24,650', { size: 24, fill: C.exp }) +
    t(363, 134, 'Limit available', { size: 12, fill: C.mute, a: 'end' }) + t(363, 168, '₹2,25,350', { size: 24, a: 'end' }) +
    [['HDFC Millennia', '•••• 4821', 18420, 150000, '₹14,260 due 3 Jan', 'Statement on the 15th', K.card],
     ['ICICI Amazon Pay', '•••• 0937', 6230, 100000, '₹6,230 due 8 Jan', 'Statement on the 20th', K.bank]]
      .map(([n, num, out, lim, due, st, col], i) => {
        const y = 198 + i * 180;
        return card(y, 172) + inCard(y + 36, 'card', col, n, num, inr(out), C.exp, 'of ' + inr(lim)) + bar(27, y + 74, 336, out / lim, col) + hline(y + 100) +
          t(27, y + 130, due, { w: 600 }) + t(27, y + 150, st, { size: 12, fill: C.mute }) + button(y + 115, 'Pay', 283, 80);
      }).join('')],

  '12-card-detail': ['Card detail',
    sub('HDFC Millennia', 'edit') + card(104, 146) + head(134, 'Outstanding') + t(27, 172, '₹18,420', { size: 30, fill: C.exp }) + t(363, 172, '₹1,31,580 available', { size: 12, fill: C.mute, a: 'end' }) +
    bar(27, 186, 336, 18420 / 150000, K.card) + t(27, 214, 'Billed, due 3 Jan', { size: 12, fill: C.mute }) + t(27, 236, '₹14,260', { size: 16 }) + t(363, 214, 'Not billed yet', { size: 12, fill: C.mute, a: 'end' }) + t(363, 236, '₹4,160', { size: 16, a: 'end' }) +
    button(260, 'Record bill payment') + segmented(316, ['16 Dec – 15 Jan', 'Older cycles']) +
    group(364, 'This cycle', [
      ['food', K.food, 'Food & Drinks • Delivery', '23 Dec', '₹486', C.exp],
      ['car', K.car, 'Transport • Fuel', '23 Dec', '₹1,475', C.exp],
      ['bag', K.bag, 'Shopping • Online', '22 Dec', '₹2,199', C.exp],
    ]) +
    t(195, 604, 'Paying the bill moves money from bank to card.', { size: 12, fill: C.mute, a: 'middle' }) + t(195, 622, 'It is not counted as spending again.', { size: 12, fill: C.mute, a: 'middle' })],

  '13-bills': ['Bills',
    sub('Bills', 'plus') + segmented(104, ['Upcoming', 'Paid', 'Subscriptions']) +
    card(148, 84) + t(27, 176, 'To pay in the next 30 days', { size: 12, fill: C.mute }) + t(27, 212, '₹38,749', { size: 28 }) + t(363, 212, '6 bills · 1 overdue', { size: 12, fill: C.exp, a: 'end' }) +
    group(240, 'Overdue', [['drop', K.bill, 'Water', 'Was due 20 Dec', '₹420', C.exp, 'Mark paid']]) +
    group(350, 'Coming up', [
      ['bolt', K.cash, 'Electricity', '28 Dec · monthly', '₹1,840'],
      ['wifi', K.car, 'Internet', '30 Dec · autopay', '₹999'],
      ['card', K.card, 'HDFC card', '3 Jan · from statement', '₹14,260'],
      ['home', K.home, 'Rent', '5 Jan · monthly', '₹15,000'],
      ['card', K.bank, 'ICICI card', '8 Jan · from statement', '₹6,230'],
    ])],

  '14-add-bill': ['Add bill',
    sub('New bill') +
    [['bolt', K.cash, 'Name', 'Electricity'], ['cash', K.other, 'Amount (changes each month)', '₹1,840'], ['calendar', K.other, 'Due date', '28 December'],
     ['clock', K.other, 'Repeats', 'Every month'], ['bank', K.salary, 'Pay from', 'HDFC salary'], ['bell', K.bill, 'Remind me', '3 days before and on the day']]
      .map(([ic, col, n, v], i) => { const y = 104 + i * 66; return card(y, 58) + tile(ic, 44, y + 29, col, 34) + t(72, y + 22, n, { size: 11, fill: C.mute }) + t(72, y + 43, v, { size: 15 }) + icon('right', 354, y + 29); }).join('') +
    card(500, 58) + t(27, 534, 'Autopay is on for this bill', { size: 15 }) + r(315, 517, 46, 24, C.pill, 12) + circle(327, 529, 9, C.mute) +
    button(784, 'Save bill')],

  '15-subscriptions': ['Subscriptions',
    sub('Bills', 'plus') + segmented(104, ['Upcoming', 'Paid', 'Subscriptions'], [2]) +
    card(148, 84) + t(27, 176, 'Subscriptions cost', { size: 12, fill: C.mute }) + t(27, 212, '₹992 a month', { size: 28 }) + t(363, 212, '₹11,904 a year', { size: 12, fill: C.mute, a: 'end' }) +
    group(240, 'Next renewals', [
      ['play', K.food, 'Netflix', '2 Jan · HDFC card', '₹649', C.ink, 'monthly'],
      ['play', K.salary, 'Spotify', '9 Jan · ICICI card', '₹119', C.ink, 'monthly'],
      ['play', K.bill, 'YouTube Premium', '12 Jan · HDFC card', '₹149', C.ink, 'monthly'],
      ['play', K.car, 'iCloud+', '18 Jan · HDFC card', '₹75', C.ink, 'monthly'],
    ]) +
    card(518, 72) + tile('search', 46, 554, K.other) + t(76, 551, '1 repeating charge found', { size: 14 }) + t(76, 570, 'Gym, ₹1,200 monthly. Review', { size: 12, fill: C.accent, w: 600 })],

  '16-inbox': ['Inbox',
    sub('Inbox') + t(16, 118, '2 payments read from SMS and notifications', { size: 13, fill: C.mute }) + t(16, 136, 'Nothing is counted until you approve it.', { size: 13, fill: C.mute }) +
    [['Swiggy', 'HDFC card · bank SMS', '₹349'], ['Zepto', 'HDFC salary · Google Pay', '₹212']].map(([n, src, amt], i) => {
      const y = 152 + i * 132;
      return card(y, 124) + inCard(y + 34, 'food', K.food, n, src, amt, C.exp, 'Food & Drinks') +
        button(y + 70, 'Ignore', 24, 108, true) + button(y + 70, 'Edit', 141, 108, true) + button(y + 70, 'Approve', 258, 108);
    }).join('') + button(424, 'Approve all')],

  '17-accounts': ['Accounts',
    sub('Accounts', 'plus') +
    group(104, 'Bank', [['bank', K.salary, 'HDFC salary', 'Salary account', '₹82,450'], ['bank', K.bank, 'SBI savings', 'Savings', '₹24,300']]) +
    group(270, 'Cash', [['cash', K.cash, 'Cash', 'Counted 20 Dec', '₹3,850']]) +
    group(380, 'Credit cards', [['card', K.card, 'HDFC Millennia', '•••• 4821', '−₹18,420', C.exp], ['card', K.bank, 'ICICI Amazon Pay', '•••• 0937', '−₹6,230', C.exp]]) +
    card(546, 56) + head(579, 'Total balance') + t(363, 579, '₹85,950', { size: 16, a: 'end' })],

  '18-settings': ['Settings',
    sub('Settings') +
    group(104, 'General', [['moon', K.home, 'Theme', 'Light, dark or system', 'System', C.mute], ['lock', K.salary, 'App lock', 'Fingerprint or face', 'On', C.mute], ['bell', K.cash, 'Reminders', 'Bills and daily entry', 'On', C.mute]]) +
    group(326, 'Money', [['mail', K.car, 'Automatic capture', 'SMS and payment apps', 'On', C.mute], ['target', K.bag, 'Budgets', 'Limits per category', '›', C.mute], ['donut', K.other, 'Categories', 'Add, rename, reorder', '›', C.mute]]) +
    group(548, 'Your data', [['up', K.car, 'Backup and restore', 'Last backup 21 Dec', '›', C.mute], ['down', K.car, 'Import and export', 'CSV, also from Kanakku', '›', C.mute]])],
};

const svg = (name, body) =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="390" height="867" viewBox="0 0 390 867" font-family="'Open Sans', Roboto, -apple-system, sans-serif" role="img" aria-label="${name} screen">` +
  '<filter id="shadow" x="-30%" y="-30%" width="160%" height="170%"><feDropShadow dx="0" dy="3" stdDeviation="3" flood-opacity="0.25"/></filter>' +
  r(0, 0, 390, 867, C.bg, 36) + body + t(30, 28, '4:38', { size: 13, fill: C.mute }) + r(340, 17, 22, 12, C.mute, 3) +
  r(144, 853, 102, 4, C.mute, 2) + '</svg>\n';

const light = Object.entries(screens).map(([f, [name, body]]) => [f, name, svg(name, body)]);
const swap = c => c.replace(new RegExp(Object.keys(DARK).join('|'), 'g'), m => DARK[m]);
const themes = { light, dark: light.map(([f, name, content]) => [f, name, swap(content)]) };
for (const [mode, list] of Object.entries(themes)) {
  fs.rmSync(`${__dirname}/${mode}`, { recursive: true, force: true });
  fs.mkdirSync(`${__dirname}/${mode}`);
  for (const [f, , content] of list) fs.writeFileSync(`${__dirname}/${mode}/${f}.svg`, content);
}
fs.writeFileSync(`${__dirname}/index.html`,
  `<!doctype html><meta charset="utf-8"><title>Hisab screens</title><style>body{background:#888;color:#111;font:14px sans-serif;padding:24px}section{display:flex;flex-wrap:wrap;gap:24px}figure{margin:0;width:300px}img{width:100%}</style>` +
  Object.entries(themes).map(([mode, list]) => `<h1>${mode === 'light' ? 'White' : 'Black'}</h1><section>` +
    list.map(([f, name]) => `<figure><img src="${mode}/${f}.svg" alt="${name}, ${mode}"><figcaption>${f.slice(0, 2)}. ${name}</figcaption></figure>`).join('') + '</section>').join(''));

console.log(light.length + ' screens written in white and black');
