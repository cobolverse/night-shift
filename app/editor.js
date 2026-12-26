// The COBOL, live: pick a file, change it, press Run (or Ctrl+Enter). A mistake is
// reported with its line, and the room carries on with the last COBOL that compiled.

const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
const WORDS = /\b(PERFORM|COMPUTE|MOVE|IF|ELSE|END-IF|END-PERFORM|EVALUATE|WHEN|OTHER|END-EVALUATE|VARYING|FROM|BY|UNTIL|TO|GOBACK|COPY|REPLACING|OCCURS|TIMES|VALUE|THRU|PIC|COMP-1|COMP-2|COMP-3|COMP-5|USING|DIVISION|SECTION|PROGRAM-ID|FUNCTION|INITIALIZE|AND|OR|NOT|ADD|SUBTRACT|GIVING|ROUNDED|CALL|REDEFINES|SPACES|TRUE|FILLER)\b/g;
export function paint(line) {
  if (line[6] === '*') return `<span class="c">${esc(line)}</span>`;
  return esc(line).replace(/"[^"]*"/g, m => `<span class="s">${m}</span>`).replace(WORDS, '<span class="k">$1</span>')
    .replace(/(?<![\w-])(-?\d+(\.\d+)?)(?![\w-])/g, '<span class="n">$1</span>');
}

export function createEditor(root, { sources, original, files, run }) {
  root.innerHTML = `<div class="files" role="tablist"></div><p class="about small"></p>
    <div class="code"><pre class="paint" aria-hidden="true"></pre><textarea spellcheck="false" autocapitalize="off" autocomplete="off" aria-label="COBOL source"></textarea></div>
    <div class="row"><button type="button" class="run">Run <kbd>Ctrl</kbd>+<kbd>Enter</kbd></button><button type="button" class="undo">Put it back</button></div>
    <p class="told" role="status"></p>`;
  const list = root.querySelector('.files'), about = root.querySelector('.about'), area = root.querySelector('textarea'), pre = root.querySelector('.paint'), told = root.querySelector('.told');
  let now = files[0], bad = -1;
  const draw = () => {
    const lines = area.value.split('\n');
    pre.innerHTML = lines.map((l, i) => `<span class="line${i === bad ? ' bad' : ''}">${paint(l) || ' '}</span>`).join('\n') + '\n';
    pre.scrollTop = area.scrollTop; pre.scrollLeft = area.scrollLeft;
  };
  const open = f => {
    now = f; bad = -1;
    for (const b of list.children) b.setAttribute('aria-selected', String(b.dataset.file === f[0]));
    about.textContent = f[3];
    area.value = sources[f[1]][f[2]]; told.textContent = ''; told.className = 'told';
    area.scrollTop = 0; draw();
  };
  for (const f of files) {
    const b = Object.assign(document.createElement('button'), { type: 'button', textContent: f[0] });
    b.dataset.file = f[0]; b.setAttribute('role', 'tab'); b.onclick = () => open(f);
    list.append(b);
  }
  const go = () => {
    const t0 = performance.now();
    try {
      const said = run(now[0], now[1], now[2], area.value);
      bad = -1; told.className = 'told ok'; told.textContent = `${said} (${Math.round(performance.now() - t0)} ms)`;
    } catch (e) {
      bad = (e.line || 0) - 1; told.className = 'told bad';
      told.textContent = `${e.file || now[0]}${e.line ? `, line ${e.line}` : ''}: ${e.message} The room is still running the last COBOL that compiled.`;
      if (bad >= 0) { const top = Math.max(0, bad - 6) * parseFloat(getComputedStyle(area).lineHeight); area.scrollTop = top; }
    }
    draw();
  };
  area.addEventListener('input', () => { bad = -1; draw(); });
  area.addEventListener('scroll', () => { pre.scrollTop = area.scrollTop; pre.scrollLeft = area.scrollLeft; });
  area.addEventListener('keydown', e => {
    if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') { e.preventDefault(); go(); }
  });
  root.querySelector('.run').onclick = go;
  root.querySelector('.undo').onclick = () => { area.value = original[now[1]][now[2]]; go(); };
  open(files[0]);
  return { open: name => open(files.find(f => f[0] === name)), go, get area() { return area; } };
}
