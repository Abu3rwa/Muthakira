/**
 * Turns a lesson's TeX into MathML, which every current browser draws itself.
 * It knows the same formulas the phone app does; anything else throws, and the
 * caller shows the formula in words instead.
 */
const LETTERS = { alpha: 'α', beta: 'β', gamma: 'γ', delta: 'δ', epsilon: 'ε', varepsilon: 'ε', zeta: 'ζ', eta: 'η', theta: 'θ', vartheta: 'ϑ', iota: 'ι', kappa: 'κ', lambda: 'λ', mu: 'μ', nu: 'ν', xi: 'ξ', omicron: 'ο', pi: 'π', varpi: 'ϖ', rho: 'ρ', varrho: 'ϱ', sigma: 'σ', varsigma: 'ς', tau: 'τ', upsilon: 'υ', phi: 'φ', varphi: 'φ', chi: 'χ', psi: 'ψ', omega: 'ω', Gamma: 'Γ', Delta: 'Δ', Theta: 'Θ', Lambda: 'Λ', Xi: 'Ξ', Pi: 'Π', Sigma: 'Σ', Upsilon: 'Υ', Phi: 'Φ', Psi: 'Ψ', Omega: 'Ω', infty: '∞', partial: '∂', nabla: '∇', emptyset: '∅', varnothing: '∅', ell: 'ℓ', hbar: 'ℏ', Re: 'ℜ', Im: 'ℑ', aleph: 'ℵ', wp: '℘', imath: 'ı', jmath: 'ȷ', degree: '°', angle: '∠', triangle: '△', square: '□', ldots: '…', dots: '…', cdots: '⋯', vdots: '⋮', ddots: '⋱', percent: '%' };
const SIGNS = { cdot: '·', cdotp: '·', times: '×', div: '÷', pm: '±', mp: '∓', le: '≤', leq: '≤', leqslant: '≤', ge: '≥', geq: '≥', geqslant: '≥', ne: '≠', neq: '≠', equiv: '≡', sim: '∼', simeq: '≃', cong: '≅', approx: '≈', propto: '∝', to: '→', rightarrow: '→', leftarrow: '←', leftrightarrow: '↔', mapsto: '↦', implies: '⟹', iff: '⟺', Rightarrow: '⇒', Leftarrow: '⇐', Leftrightarrow: '⇔', uparrow: '↑', downarrow: '↓', updownarrow: '↕', Uparrow: '⇑', Downarrow: '⇓', Updownarrow: '⇕', in: '∈', notin: '∉', ni: '∋', owns: '∋', subset: '⊂', subseteq: '⊆', supset: '⊃', supseteq: '⊇', sqsubset: '⊏', sqsubseteq: '⊑', sqsupset: '⊐', sqsupseteq: '⊒', cup: '∪', cap: '∩', setminus: '∖', smallsetminus: '∖', forall: '∀', exists: '∃', nexists: '∄', neg: '¬', land: '∧', lor: '∨', wedge: '∧', vee: '∨', diamond: '⋄', circ: '∘', prime: '′', backprime: '‵', parallel: '∥', perp: '⟂', mid: '∣', ll: '≪', gg: '≫', therefore: '∴', because: '∵' };
const BIG = { sum: '∑', prod: '∏', coprod: '∐', int: '∫', iint: '∬', iiint: '∭', iiiint: '⨌', oint: '∮' };
const NAMES = { limsup: 'lim sup', liminf: 'lim inf', bmod: 'mod' };
for (const name of ['lim', 'max', 'min', 'sup', 'inf', 'sin', 'cos', 'tan', 'cot', 'sec', 'csc', 'sinh', 'cosh', 'tanh', 'log', 'ln', 'exp', 'det', 'dim', 'gcd', 'hom', 'ker', 'arg', 'Pr', 'mod']) NAMES[name] = name;
/** What is written under these, not beside them. */
const UNDER = new Set(['sum', 'prod', 'coprod', 'lim', 'limsup', 'liminf', 'max', 'min', 'sup', 'inf']);
const FENCES = { langle: '⟨', rangle: '⟩', lfloor: '⌊', rfloor: '⌋', lceil: '⌈', rceil: '⌉', vert: '|', Vert: '‖', lvert: '|', rvert: '|', lVert: '‖', rVert: '‖' };
const SPACES = { quad: 1, qquad: 2, enspace: 0.5, thinspace: 0.17, medspace: 0.22, thickspace: 0.28, negthinspace: -0.17 };
const ACCENTS = { hat: '^', widehat: '^', bar: '¯', overline: '¯', vec: '→', overrightarrow: '→', overleftarrow: '←', dot: '˙', ddot: '¨', tilde: '~', widetilde: '~', overbrace: '⏞' };
const FONTS = { text: '', textrm: '', textnormal: '', mathrm: '', operatorname: '', textbf: 'bold', mathbf: 'bold', boldsymbol: 'bold', bm: 'bold', textit: 'italic', mathit: 'italic', textsf: 'sans', mathsf: 'sans', texttt: 'mono', mathtt: 'mono', mathcal: 'serif', mathscr: 'serif', mathfrak: 'serif', mathbb: 'serif' };
const QUIET = new Set(['displaystyle', 'textstyle', 'scriptstyle', 'scriptscriptstyle', 'limits', 'nolimits', 'big', 'Big', 'bigg', 'Bigg', 'bigl', 'bigr', 'Bigl', 'Bigr', 'biggl', 'biggr', 'Biggl', 'Biggr', 'mathstrut', 'strut']);
const TABLES = { matrix: '', smallmatrix: '', array: '', subarray: '', pmatrix: '()', bmatrix: '[]', Bmatrix: '{}', vmatrix: '||', Vmatrix: '‖‖', cases: '{', dcases: '{', rcases: ' }', aligned: '', alignedat: '', gathered: '', split: '' };

const node = (tag, children = [], attrs = {}) => ({ tag, attrs, children });
const row = (children) => (children.length === 1 ? children[0] : node('mrow', children));
const op = (text, attrs) => node('mo', [text], attrs);
const space = (width) => node('mspace', [], { width: `${width}em` });

class Reader {
  constructor(tex) { this.tex = tex; this.at = 0; }

  get next() { return this.tex[this.at]; }

  fail(why) { throw new Error(why); }

  skip() { while (/\s/.test(this.next ?? '')) this.at += 1; }

  name() {
    const match = /^[A-Za-z]+/.exec(this.tex.slice(this.at));
    if (!match) return '';
    this.at += match[0].length;
    return match[0];
  }

  /** The words between braces, as written. */
  raw() {
    this.skip();
    if (this.next !== '{') this.fail('missing argument');
    const from = this.at + 1;
    let depth = 0;
    for (; this.at < this.tex.length; this.at += 1) {
      if (this.next === '\\') { this.at += 1; continue; }
      if (this.next === '{') depth += 1;
      if (this.next === '}') { depth -= 1; if (!depth) { this.at += 1; return this.tex.slice(from, this.at - 1); } }
    }
    return this.fail('unclosed argument');
  }

  many(until) {
    const out = [];
    while (this.at < this.tex.length) {
      if (until?.()) return out;
      const char = this.next;
      if (char === '}') { this.at += 1; continue; }
      if (char === '&' || /\s/.test(char)) { this.at += 1; continue; }
      if (char === '^' || char === '_') { this.script(out); continue; }
      const one = this.one();
      if (one) out.push(one);
    }
    return out;
  }

  script(out) {
    let base = out.pop() ?? node('mrow');
    if (base.tag === 'mspace') { out.push(base); base = node('mrow'); }
    let sub = null;
    let sup = null;
    while (this.next === '^' || this.next === '_') {
      const up = this.next === '^';
      this.at += 1;
      if (up) sup = this.argument(); else sub = this.argument();
      this.skip();
    }
    const under = base.under;
    if (sub && sup) out.push(node(under ? 'munderover' : 'msubsup', [base, sub, sup]));
    else out.push(node(sub ? (under ? 'munder' : 'msub') : (under ? 'mover' : 'msup'), [base, sub ?? sup]));
  }

  /** One thing: a group, a command or a single character. */
  argument() {
    this.skip();
    if (this.at >= this.tex.length) return node('mrow');
    return this.one() ?? node('mrow');
  }

  group() {
    this.at += 1;
    const inside = this.many(() => this.next === '}');
    if (this.next !== '}') this.fail('unclosed group');
    this.at += 1;
    return row(inside);
  }

  one() {
    const char = this.next;
    if (char === '{') return this.group();
    if (char === '\\') return this.command();
    const number = /^\d+(?:[.,]\d+)*|^[٠-٩]+(?:[٫٬][٠-٩]+)*/.exec(this.tex.slice(this.at));
    if (number) { this.at += number[0].length; return node('mn', [number[0]]); }
    const arabic = /^[\u0600-\u06FF]+/.exec(this.tex.slice(this.at));
    if (arabic) { this.at += arabic[0].length; return node('mtext', [arabic[0]]); }
    this.at += 1;
    if (/[A-Za-z]/.test(char)) return node('mi', [char]);
    if (char === '-') return op('−');
    if (/[()[\]|]/.test(char)) return op(char, { stretchy: 'false' });
    if (char === '$') return null;
    if (/[+=<>/:*!?,.;'"~`°%]/.test(char)) return op(char === '\'' ? '′' : char);
    return node('mi', [char]);
  }

  command() {
    this.at += 1;
    const name = this.name();
    if (!name) {
      const char = this.next;
      this.at += 1;
      if (char === undefined || char === '!') return null;
      if (char === '\\') return node('mspace', [], { linebreak: 'newline' });
      if (',;: '.includes(char)) return space({ ',': 0.17, ':': 0.22, ';': 0.28, ' ': 0.33 }[char]);
      if (char === '|') return op('‖', { stretchy: 'false' });
      return op(char, { stretchy: 'false' });
    }
    if (name in FONTS) return this.font(name);
    if (name in LETTERS) return node('mi', [LETTERS[name]], { mathvariant: 'normal' });
    if (name in SIGNS) return op(SIGNS[name]);
    if (name in BIG) return Object.assign(op(BIG[name]), { under: UNDER.has(name) });
    if (name in NAMES) return Object.assign(name === 'mod' || name === 'bmod' ? op(NAMES[name], { lspace: '0.3em', rspace: '0.3em' }) : node('mi', [NAMES[name]]), { under: UNDER.has(name) });
    if (name in SPACES) return space(SPACES[name]);
    if (name in FENCES) return op(FENCES[name], { stretchy: 'false' });
    if (name in ACCENTS) return Object.assign(node('mover', [this.argument(), op(ACCENTS[name], { stretchy: String(!['hat', 'bar', 'dot', 'ddot', 'tilde', 'vec'].includes(name)) })], { accent: 'true' }), { under: name === 'overbrace' });
    if (QUIET.has(name)) return null;
    switch (name) {
      case 'frac': case 'dfrac': case 'tfrac': case 'cfrac': return node('mfrac', [this.argument(), this.argument()]);
      case 'binom': case 'dbinom': case 'tbinom': return node('mrow', [op('('), node('mfrac', [this.argument(), this.argument()], { linethickness: '0' }), op(')')]);
      case 'sqrt': {
        this.skip();
        if (this.next !== '[') return node('msqrt', [this.argument()]);
        const end = this.tex.indexOf(']', this.at);
        if (end < 0) this.fail('unclosed root');
        const degree = parse(this.tex.slice(this.at + 1, end));
        this.at = end + 1;
        return node('mroot', [this.argument(), degree]);
      }
      case 'left': return this.fenced();
      case 'right': case 'middle': return this.fail('unbalanced fence');
      case 'overset': case 'stackrel': { const top = this.argument(); return node('mover', [this.argument(), top]); }
      case 'underset': { const below = this.argument(); return node('munder', [this.argument(), below]); }
      case 'underline': return node('munder', [this.argument(), op('_')], { accentunder: 'true' });
      case 'underbrace': return Object.assign(node('munder', [this.argument(), op('⏟')], { accentunder: 'true' }), { under: true });
      case 'boxed': return node('mrow', [this.argument()], { class: 'boxed' });
      case 'phantom': case 'hphantom': case 'vphantom': return node('mphantom', [this.argument()]);
      case 'pmod': return node('mrow', [space(0.4), op('('), node('mi', ['mod']), space(0.3), this.argument(), op(')')]);
      case 'pod': return node('mrow', [space(0.4), op('('), this.argument(), op(')')]);
      case 'begin': return this.table();
      default: return this.fail(`unknown command ${name}`);
    }
  }

  font(name) {
    this.skip();
    const words = this.next === '{' ? this.raw() : this.tex[this.at++] ?? '';
    const face = FONTS[name];
    // Words stay as written; a formula inside them is read as one.
    if (name.startsWith('text') || /^[\p{L}\p{N}\s.,'’-]*$/u.test(words)) return node('mtext', [words.replace(/\\([%$#&_{} ])/g, '$1').replace(/ /g, '\u00A0')], face ? { class: face } : {});
    return node('mrow', [parse(words)], face ? { class: face } : {});
  }

  fence() {
    this.skip();
    const char = this.next;
    this.at += 1;
    if (char === '.') return '';
    if (char === '\\') {
      const name = this.name();
      if (name) return FENCES[name] ?? this.fail(`unknown fence ${name}`);
      const plain = this.next;
      this.at += 1;
      return plain === '|' ? '‖' : plain;
    }
    if ('()[]|/'.includes(char)) return char;
    return { '<': '⟨', '>': '⟩' }[char] ?? this.fail('unknown fence');
  }

  fenced() {
    const open = this.fence();
    const inside = [];
    for (;;) {
      inside.push(...this.many(() => /^\\(right|middle)(?![A-Za-z])/.test(this.tex.slice(this.at))));
      if (this.at >= this.tex.length) this.fail('unclosed fence');
      const middle = this.tex.startsWith('\\middle', this.at);
      this.at += middle ? 7 : 6;
      const mark = this.fence();
      if (middle) { inside.push(op(mark, { stretchy: 'true' })); continue; }
      return node('mrow', [...(open ? [op(open, { stretchy: 'true', form: 'prefix' })] : []), ...inside, ...(mark ? [op(mark, { stretchy: 'true', form: 'postfix' })] : [])]);
    }
  }

  table() {
    const name = this.raw().trim();
    if (!(name in TABLES)) this.fail(`unknown environment ${name}`);
    if (['array', 'subarray', 'alignedat'].includes(name)) this.raw();
    const from = this.at;
    let depth = 1;
    const marks = /\\(begin|end)\{([^}]*)\}/g;
    marks.lastIndex = from;
    for (let mark = marks.exec(this.tex); mark; mark = marks.exec(this.tex)) {
      depth += mark[1] === 'begin' ? 1 : -1;
      if (depth) continue;
      if (mark[2].trim() !== name) this.fail('unbalanced environment');
      this.at = marks.lastIndex;
      const lines = split(this.tex.slice(from, mark.index), true).map((line) => split(line.replace(/\\hline/g, ''), false));
      if (lines.length > 1 && lines.at(-1).every((cell) => !cell.trim())) lines.pop();
      const aligned = ['aligned', 'alignedat', 'split'].includes(name);
      const kind = aligned ? 'aligned' : /cases/.test(name) ? 'cases' : '';
      const table = node('mtable', lines.map((cells) => node('mtr', cells.map((cell) => node('mtd', [parse(cell)])))), kind ? { class: kind } : {});
      const [open, close] = TABLES[name];
      return node('mrow', [...(open?.trim() ? [op(open, { stretchy: 'true', form: 'prefix' })] : []), table, ...(close ? [op(close, { stretchy: 'true', form: 'postfix' })] : [])]);
    }
    return this.fail('unclosed environment');
  }
}

/** Cuts a table at its line ends or its cells, leaving tables inside it whole. */
function split(body, lines) {
  const parts = [];
  let start = 0;
  let depth = 0;
  for (let at = 0; at < body.length; at += 1) {
    const rest = body.slice(at, at + 7);
    if (rest.startsWith('\\begin{')) depth += 1;
    else if (rest.startsWith('\\end{')) depth -= 1;
    else if (body[at] === '{') depth += 1;
    else if (body[at] === '}') depth -= 1;
    else if (lines && depth === 0 && rest.startsWith('\\\\')) { parts.push(body.slice(start, at)); at += 1; start = at + 1; continue; } else if (!lines && depth === 0 && body[at] === '&') { parts.push(body.slice(start, at)); start = at + 1; }
    if (body[at] === '\\') { at += rest.startsWith('\\begin{') ? 6 : rest.startsWith('\\end{') ? 4 : 1; if (/^\\(begin|end)\{/.test(rest)) { at = body.indexOf('}', at); if (at < 0) return [body]; } }
  }
  parts.push(body.slice(start));
  return parts;
}

function parse(tex) {
  const reader = new Reader(tex);
  return row(reader.many());
}

export function readMath(tex) {
  const source = String(tex ?? '').replace(/^\s*\$+|\$+\s*$/g, '').trim();
  if (!source) return null;
  try { return parse(source); } catch { return null; }
}

/** The formula in words, for one the reader does not know and nobody described. */
export function wordsOfMath(tex) {
  const plain = String(tex ?? '').replace(/\\(?:begin|end)\{[^{}]*\}/g, ' ')
    .replace(/\\([A-Za-z]+)/g, (_, name) => LETTERS[name] ?? SIGNS[name] ?? BIG[name] ?? NAMES[name] ?? ` ${name} `)
    .replace(/\\[^A-Za-z]/g, ' ').replace(/[{}^_&$]/g, '').replace(/\s+/g, ' ').trim();
  return plain || String(tex ?? '').trim();
}
