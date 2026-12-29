/// A small offline TeX renderer for the content contract's formulas.
///
/// It covers the same subset the API accepts at save time: fractions, roots,
/// scripts, accents, font switches, matrices, cases, aligned blocks, Greek
/// letters, operators, arrows and set symbols. Anything the parser does not
/// understand degrades to the stored readable projection plus a short note, so
/// no command name is left on screen and a screen reader never has to spell out
/// backslashes.
library;

import 'package:flutter/material.dart';

import '../../../../app/app_context.dart';

/// The rendered spans plus whether the formula had to fall back to words.
class MathRendering {
  const MathRendering(this.spans, {this.degraded = false});

  final List<InlineSpan> spans;
  final bool degraded;
}

class MathText extends StatelessWidget {
  const MathText(this.tex, {super.key, this.plain, this.style});

  final String tex;

  /// The human-readable projection stored beside the formula.
  final String? plain;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final TextStyle base = style ?? DefaultTextStyle.of(context).style;
    final String readable = (plain ?? '').trim().isNotEmpty
        ? plain!.trim()
        : readableTex(tex);
    final MathRendering rendered = renderMath(tex, base, plain: readable);
    final Widget formula = Semantics(
      label: readable,
      excludeSemantics: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Text.rich(
          TextSpan(children: rendered.spans, style: base),
          style: base,
        ),
      ),
    );
    if (!rendered.degraded) return formula;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        formula,
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            context.l10n.blockFormulaPlainFallback,
            style: base.copyWith(
              fontSize: (base.fontSize ?? 16) * 0.7,
              color: context.scheme.onSurfaceVariant,
              fontStyle: FontStyle.normal,
            ),
          ),
        ),
      ],
    );
  }
}

MathRendering renderMath(String tex, TextStyle base, {String? plain}) {
  try {
    return MathRendering(_MathParser(tex, base).parse());
  } on _UnsupportedTex {
    final String fallback = (plain ?? '').trim().isNotEmpty
        ? plain!.trim()
        : readableTex(tex);
    return MathRendering(
      <InlineSpan>[TextSpan(text: fallback)],
      degraded: true,
    );
  }
}

List<InlineSpan> mathSpans(String tex, TextStyle base) =>
    renderMath(tex, base).spans;

/// Strips TeX controls from a formula that has no stored readable projection.
String readableTex(String tex) {
  final String stripped = tex
      .replaceAll(RegExp(r'\\(?:begin|end)\{[^{}]*\}'), ' ')
      .replaceAllMapped(RegExp(r'\\([A-Za-z]+)'), (Match match) {
        final String name = match.group(1)!;
        return _symbols[name] ?? ' $name ';
      })
      .replaceAll(RegExp(r'\\[^A-Za-z]'), ' ')
      .replaceAll(RegExp(r'[{}^_&$]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return stripped.isEmpty ? tex.trim() : stripped;
}

const Map<String, String> _symbols = <String, String>{
  'alpha': 'α',
  'beta': 'β',
  'gamma': 'γ',
  'delta': 'δ',
  'epsilon': 'ε',
  'varepsilon': 'ε',
  'zeta': 'ζ',
  'eta': 'η',
  'theta': 'θ',
  'vartheta': 'ϑ',
  'iota': 'ι',
  'kappa': 'κ',
  'lambda': 'λ',
  'mu': 'μ',
  'nu': 'ν',
  'xi': 'ξ',
  'omicron': 'ο',
  'pi': 'π',
  'varpi': 'ϖ',
  'rho': 'ρ',
  'varrho': 'ϱ',
  'sigma': 'σ',
  'varsigma': 'ς',
  'tau': 'τ',
  'upsilon': 'υ',
  'phi': 'φ',
  'varphi': 'φ',
  'chi': 'χ',
  'psi': 'ψ',
  'omega': 'ω',
  'Gamma': 'Γ',
  'Delta': 'Δ',
  'Theta': 'Θ',
  'Lambda': 'Λ',
  'Xi': 'Ξ',
  'Pi': 'Π',
  'Sigma': 'Σ',
  'Upsilon': 'Υ',
  'Phi': 'Φ',
  'Psi': 'Ψ',
  'Omega': 'Ω',
  'sum': '∑',
  'prod': '∏',
  'coprod': '∐',
  'int': '∫',
  'iint': '∬',
  'iiint': '∭',
  'iiiint': '⨌',
  'oint': '∮',
  'lim': 'lim',
  'limsup': 'lim sup',
  'liminf': 'lim inf',
  'max': 'max',
  'min': 'min',
  'sup': 'sup',
  'inf': 'inf',
  'sin': 'sin',
  'cos': 'cos',
  'tan': 'tan',
  'cot': 'cot',
  'sec': 'sec',
  'csc': 'csc',
  'sinh': 'sinh',
  'cosh': 'cosh',
  'tanh': 'tanh',
  'log': 'log',
  'ln': 'ln',
  'exp': 'exp',
  'det': 'det',
  'dim': 'dim',
  'gcd': 'gcd',
  'hom': 'hom',
  'ker': 'ker',
  'arg': 'arg',
  'Pr': 'Pr',
  'mod': 'mod',
  'bmod': 'mod',
  'cdot': '·',
  'cdotp': '·',
  'times': '×',
  'div': '÷',
  'pm': '±',
  'mp': '∓',
  'le': '≤',
  'leq': '≤',
  'leqslant': '≤',
  'ge': '≥',
  'geq': '≥',
  'geqslant': '≥',
  'ne': '≠',
  'neq': '≠',
  'equiv': '≡',
  'sim': '∼',
  'simeq': '≃',
  'cong': '≅',
  'approx': '≈',
  'propto': '∝',
  'infty': '∞',
  'partial': '∂',
  'nabla': '∇',
  'to': '→',
  'rightarrow': '→',
  'leftarrow': '←',
  'leftrightarrow': '↔',
  'mapsto': '↦',
  'implies': '⟹',
  'iff': '⟺',
  'Rightarrow': '⇒',
  'Leftarrow': '⇐',
  'Leftrightarrow': '⇔',
  'uparrow': '↑',
  'downarrow': '↓',
  'updownarrow': '↕',
  'Uparrow': '⇑',
  'Downarrow': '⇓',
  'Updownarrow': '⇕',
  'in': '∈',
  'notin': '∉',
  'ni': '∋',
  'owns': '∋',
  'subset': '⊂',
  'subseteq': '⊆',
  'supset': '⊃',
  'supseteq': '⊇',
  'sqsubset': '⊏',
  'sqsubseteq': '⊑',
  'sqsupset': '⊐',
  'sqsupseteq': '⊒',
  'cup': '∪',
  'cap': '∩',
  'setminus': '∖',
  'smallsetminus': '∖',
  'emptyset': '∅',
  'varnothing': '∅',
  'forall': '∀',
  'exists': '∃',
  'nexists': '∄',
  'neg': '¬',
  'land': '∧',
  'lor': '∨',
  'wedge': '∧',
  'vee': '∨',
  'angle': '∠',
  'triangle': '△',
  'square': '□',
  'diamond': '⋄',
  'degree': '°',
  'circ': '∘',
  'ldots': '…',
  'dots': '…',
  'cdots': '⋯',
  'vdots': '⋮',
  'ddots': '⋱',
  'ell': 'ℓ',
  'hbar': 'ℏ',
  'Re': 'ℜ',
  'Im': 'ℑ',
  'aleph': 'ℵ',
  'wp': '℘',
  'imath': 'ı',
  'jmath': 'ȷ',
  'prime': '′',
  'backprime': '‵',
  'mathstrut': '',
  'strut': '',
  'percent': '%',
  'langle': '⟨',
  'rangle': '⟩',
  'lfloor': '⌊',
  'rfloor': '⌋',
  'lceil': '⌈',
  'rceil': '⌉',
  'vert': '|',
  'Vert': '‖',
  'lvert': '|',
  'rvert': '|',
  'lVert': '‖',
  'rVert': '‖',
};

const Map<String, String> _delimiters = <String, String>{
  '{': '{',
  '}': '}',
  '|': '‖',
  'langle': '⟨',
  'rangle': '⟩',
  'lfloor': '⌊',
  'rfloor': '⌋',
  'lceil': '⌈',
  'rceil': '⌉',
  'vert': '|',
  'Vert': '‖',
  'lvert': '|',
  'rvert': '|',
  'lVert': '‖',
  'rVert': '‖',
};

const Set<String> _environments = <String>{
  'matrix',
  'pmatrix',
  'bmatrix',
  'Bmatrix',
  'vmatrix',
  'Vmatrix',
  'smallmatrix',
  'cases',
  'dcases',
  'rcases',
  'array',
  'aligned',
  'alignedat',
  'gathered',
  'split',
  'subarray',
};

class _UnsupportedTex implements Exception {
  const _UnsupportedTex(this.message);

  final String message;

  @override
  String toString() => message;
}

class _MathParser {
  _MathParser(this.source, this.base);

  final String source;
  final TextStyle base;
  int _index = 0;
  bool _forceUpright = false;

  double get _size => base.fontSize ?? 16;

  static final RegExp _upright = RegExp(
    r'[0-9.,+\-=<>()\[\]/:|*!?%°\u0600-\u06FF]',
  );

  static final RegExp _letter = RegExp(r'[A-Za-z]');

  List<InlineSpan> parse() => _sequence(stopAtBrace: false);

  List<InlineSpan> _sequence({required bool stopAtBrace}) {
    final List<InlineSpan> spans = <InlineSpan>[];
    while (_index < source.length) {
      final String char = source[_index];
      if (char == '}') {
        _index += 1;
        if (stopAtBrace) break;
        continue;
      }
      if (char == '{') {
        _index += 1;
        spans.addAll(_sequence(stopAtBrace: true));
        continue;
      }
      if (char == '^' || char == '_') {
        _index += 1;
        _script(spans, superscript: char == '^');
        continue;
      }
      if (char == '\\') {
        _command(spans);
        continue;
      }
      if (char == '&') {
        _index += 1;
        continue;
      }
      _index += 1;
      if (char.trim().isEmpty) {
        spans.add(const TextSpan(text: ' '));
        continue;
      }
      if (_forceUpright || _upright.hasMatch(char)) {
        spans.add(TextSpan(text: char));
      } else {
        spans.add(
          TextSpan(
            text: char,
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      }
    }
    return spans;
  }

  void _command(List<InlineSpan> spans) {
    _index += 1;
    final int start = _index;
    while (_index < source.length && _letter.hasMatch(source[_index])) {
      _index += 1;
    }
    final String name = source.substring(start, _index);
    if (name.isEmpty) {
      _escapedChar(spans);
      return;
    }
    switch (name) {
      case 'begin':
        _environment(spans);
        return;
      case 'end':
        throw const _UnsupportedTex('unbalanced environment');
      case 'frac':
      case 'dfrac':
      case 'tfrac':
      case 'cfrac':
        _fraction(spans);
        return;
      case 'binom':
      case 'dbinom':
      case 'tbinom':
        _binom(spans);
        return;
      case 'sqrt':
        _root(spans);
        return;
      case 'left':
      case 'right':
      case 'middle':
        _delimiter(spans);
        return;
      case 'overset':
      case 'stackrel':
        _stacked(spans, above: true);
        return;
      case 'underset':
        _stacked(spans, above: false);
        return;
      case 'hat':
      case 'widehat':
      case 'bar':
      case 'vec':
      case 'dot':
      case 'ddot':
      case 'tilde':
      case 'widetilde':
      case 'overline':
      case 'underline':
      case 'overbrace':
      case 'underbrace':
      case 'overleftarrow':
      case 'overrightarrow':
        _accent(spans, name);
        return;
      case 'boxed':
        _boxed(spans);
        return;
      case 'phantom':
      case 'hphantom':
      case 'vphantom':
        _phantom(spans);
        return;
      case 'pmod':
      case 'pod':
        _mod(spans, parentheses: name == 'pmod');
        return;
      case 'text':
      case 'textrm':
      case 'textnormal':
      case 'mathrm':
      case 'operatorname':
        _styled(spans, const TextStyle(fontStyle: FontStyle.normal));
        return;
      case 'textbf':
      case 'mathbf':
      case 'boldsymbol':
      case 'bm':
        _styled(
          spans,
          const TextStyle(
            fontWeight: FontWeight.w700,
            fontStyle: FontStyle.normal,
          ),
        );
        return;
      case 'textit':
      case 'mathit':
        _styled(spans, const TextStyle(fontStyle: FontStyle.italic));
        return;
      case 'textsf':
      case 'mathsf':
        _styled(
          spans,
          const TextStyle(
            fontFamily: 'sans-serif',
            fontStyle: FontStyle.normal,
          ),
        );
        return;
      case 'texttt':
      case 'mathtt':
        _styled(
          spans,
          const TextStyle(
            fontFamily: 'monospace',
            fontStyle: FontStyle.normal,
          ),
        );
        return;
      case 'mathcal':
      case 'mathscr':
      case 'mathfrak':
      case 'mathbb':
        _styled(
          spans,
          const TextStyle(
            fontFamily: 'serif',
            fontStyle: FontStyle.normal,
          ),
        );
        return;
      case 'quad':
        spans.add(const TextSpan(text: '\u2003'));
        return;
      case 'qquad':
        spans.add(const TextSpan(text: '\u2003\u2003'));
        return;
      case 'enspace':
        spans.add(const TextSpan(text: '\u2002'));
        return;
      case 'thinspace':
        spans.add(const TextSpan(text: '\u2009'));
        return;
      case 'medspace':
        spans.add(const TextSpan(text: '\u205F'));
        return;
      case 'thickspace':
        spans.add(const TextSpan(text: '\u2005'));
        return;
      case 'negthinspace':
        return;
      case 'displaystyle':
      case 'textstyle':
      case 'scriptstyle':
      case 'scriptscriptstyle':
      case 'limits':
      case 'nolimits':
      case 'big':
      case 'Big':
      case 'bigg':
      case 'Bigg':
      case 'bigl':
      case 'bigr':
      case 'Bigl':
      case 'Bigr':
      case 'biggl':
      case 'biggr':
      case 'Biggl':
      case 'Biggr':
        return;
    }
    final String? symbol = _symbols[name];
    if (symbol != null) {
      spans.add(
        TextSpan(
          text: symbol,
          style: const TextStyle(fontStyle: FontStyle.normal),
        ),
      );
      return;
    }
    throw _UnsupportedTex('unsupported command \\$name');
  }

  void _escapedChar(List<InlineSpan> spans) {
    if (_index >= source.length) return;
    final String char = source[_index];
    _index += 1;
    switch (char) {
      case '\\':
        spans.add(const TextSpan(text: '\n'));
      case ',':
      case ';':
      case ':':
      case ' ':
        spans.add(const TextSpan(text: ' '));
      case '!':
        break;
      default:
        spans.add(TextSpan(text: char));
    }
  }

  void _script(List<InlineSpan> spans, {required bool superscript}) {
    final List<InlineSpan> script = _atom();
    if (script.isEmpty) return;
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Transform.translate(
          offset: Offset(0, superscript ? -_size * 0.32 : _size * 0.22),
          child: Text.rich(
            TextSpan(
              children: script,
              style: base.copyWith(fontSize: _size * 0.7),
            ),
            style: base.copyWith(fontSize: _size * 0.7),
          ),
        ),
      ),
    );
  }

  List<InlineSpan> _atom() {
    _skipSpaces();
    if (_index >= source.length) return const <InlineSpan>[];
    final String char = source[_index];
    if (char == '{') {
      _index += 1;
      return _sequence(stopAtBrace: true);
    }
    if (char == '\\') {
      final List<InlineSpan> out = <InlineSpan>[];
      _command(out);
      return out;
    }
    _index += 1;
    return <InlineSpan>[
      TextSpan(
        text: char,
        style: _forceUpright || _upright.hasMatch(char)
            ? null
            : const TextStyle(fontStyle: FontStyle.italic),
      ),
    ];
  }

  void _fraction(List<InlineSpan> spans) {
    final List<InlineSpan> numerator = _atom();
    final List<InlineSpan> denominator = _atom();
    if (numerator.isEmpty && denominator.isEmpty) return;
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: _Fraction(
          numerator: numerator,
          denominator: denominator,
          style: base,
        ),
      ),
    );
  }

  void _binom(List<InlineSpan> spans) {
    final List<InlineSpan> top = _atom();
    final List<InlineSpan> bottom = _atom();
    if (top.isEmpty && bottom.isEmpty) return;
    final TextStyle small = base.copyWith(fontSize: _size * 0.92);
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('(', style: base.copyWith(fontSize: _size * 1.7)),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text.rich(TextSpan(children: top), style: small),
                Text.rich(TextSpan(children: bottom), style: small),
              ],
            ),
            Text(')', style: base.copyWith(fontSize: _size * 1.7)),
          ],
        ),
      ),
    );
  }

  void _root(List<InlineSpan> spans) {
    final String? index = _optionalBracket();
    final List<InlineSpan> content = _atom();
    if (content.isEmpty) return;
    final TextStyle indexStyle = base.copyWith(fontSize: _size * 0.65);
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            if (index != null && index.trim().isNotEmpty)
              Transform.translate(
                offset: const Offset(0, -6),
                child: Text.rich(
                  TextSpan(children: _MathParser(index, indexStyle).parse()),
                  style: indexStyle,
                ),
              ),
            Text('\u221A', style: base.copyWith(fontSize: _size * 1.15)),
            Container(
              padding: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: base.color ?? Colors.black87),
                ),
              ),
              child: Text.rich(TextSpan(children: content), style: base),
            ),
          ],
        ),
      ),
    );
  }

  String? _optionalBracket() {
    _skipSpaces();
    if (_index >= source.length || source[_index] != '[') return null;
    _index += 1;
    final int start = _index;
    int depth = 0;
    while (_index < source.length) {
      final String char = source[_index];
      if (char == '{') depth += 1;
      if (char == '}') depth -= 1;
      if (char == ']' && depth == 0) {
        final String raw = source.substring(start, _index);
        _index += 1;
        return raw;
      }
      _index += 1;
    }
    throw const _UnsupportedTex('unclosed root index');
  }

  void _delimiter(List<InlineSpan> spans) {
    final String glyph = _readDelimiter();
    if (glyph.isEmpty) return;
    spans.add(
      TextSpan(text: glyph, style: base.copyWith(fontSize: _size * 1.2)),
    );
  }

  String _readDelimiter() {
    _skipSpaces();
    if (_index >= source.length) {
      throw const _UnsupportedTex('missing delimiter');
    }
    if (source[_index] == '\\') {
      _index += 1;
      final int start = _index;
      while (_index < source.length && _letter.hasMatch(source[_index])) {
        _index += 1;
      }
      final String name = source.substring(start, _index);
      if (name.isEmpty) {
        if (_index >= source.length) {
          throw const _UnsupportedTex('missing delimiter');
        }
        final String char = source[_index];
        _index += 1;
        return char;
      }
      final String? glyph = _delimiters[name];
      if (glyph == null) {
        throw _UnsupportedTex('unsupported delimiter \\$name');
      }
      return glyph;
    }
    final String char = source[_index];
    _index += 1;
    if (char == '.') return '';
    switch (char) {
      case '(':
      case ')':
      case '[':
      case ']':
      case '|':
      case '/':
        return char;
      case '<':
        return '⟨';
      case '>':
        return '⟩';
      default:
        throw _UnsupportedTex('unsupported delimiter $char');
    }
  }

  void _stacked(List<InlineSpan> spans, {required bool above}) {
    final List<InlineSpan> top = _atom();
    final List<InlineSpan> bottom = _atom();
    if (top.isEmpty && bottom.isEmpty) return;
    final Widget topText = Text.rich(
      TextSpan(children: top),
      style: base.copyWith(fontSize: _size * 0.8),
    );
    final Widget bottomText = Text.rich(
      TextSpan(children: bottom),
      style: base,
    );
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: above
              ? <Widget>[topText, bottomText]
              : <Widget>[bottomText, topText],
        ),
      ),
    );
  }

  void _accent(List<InlineSpan> spans, String name) {
    final List<InlineSpan> child = _atom();
    if (child.isEmpty) return;
    final Widget body = Text.rich(TextSpan(children: child), style: base);
    final Color line = base.color ?? Colors.black87;
    if (name == 'overline') {
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: line)),
            ),
            child: body,
          ),
        ),
      );
      return;
    }
    if (name == 'underline') {
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.only(bottom: 1),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: line)),
            ),
            child: body,
          ),
        ),
      );
      return;
    }
    final String mark;
    final bool below;
    switch (name) {
      case 'hat':
      case 'widehat':
        mark = '^';
        below = false;
      case 'bar':
        mark = '¯';
        below = false;
      case 'vec':
      case 'overrightarrow':
        mark = '→';
        below = false;
      case 'overleftarrow':
        mark = '←';
        below = false;
      case 'dot':
        mark = '˙';
        below = false;
      case 'ddot':
        mark = '¨';
        below = false;
      case 'tilde':
      case 'widetilde':
        mark = '~';
        below = false;
      case 'overbrace':
        mark = '⏞';
        below = false;
      case 'underbrace':
        mark = '⏟';
        below = true;
      default:
        return;
    }
    final TextStyle markStyle = base.copyWith(fontSize: _size * 0.8, height: 1);
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: below
              ? <Widget>[body, Text(mark, style: markStyle)]
              : <Widget>[Text(mark, style: markStyle), body],
        ),
      ),
    );
  }

  void _boxed(List<InlineSpan> spans) {
    final List<InlineSpan> child = _atom();
    if (child.isEmpty) return;
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(color: base.color ?? Colors.black87),
          ),
          child: Text.rich(TextSpan(children: child), style: base),
        ),
      ),
    );
  }

  void _phantom(List<InlineSpan> spans) {
    final List<InlineSpan> child = _atom();
    if (child.isEmpty) return;
    spans.add(
      TextSpan(
        children: child,
        style: const TextStyle(color: Colors.transparent),
      ),
    );
  }

  void _mod(List<InlineSpan> spans, {required bool parentheses}) {
    final List<InlineSpan> child = _atom();
    if (parentheses) {
      spans.add(const TextSpan(text: ' (mod '));
      spans.addAll(child);
      spans.add(const TextSpan(text: ')'));
      return;
    }
    spans.add(const TextSpan(text: ' ('));
    spans.addAll(child);
    spans.add(const TextSpan(text: ')'));
  }

  void _styled(List<InlineSpan> spans, TextStyle style) {
    final bool previous = _forceUpright;
    _forceUpright = true;
    final List<InlineSpan> child = _atom();
    _forceUpright = previous;
    if (child.isEmpty) return;
    spans.add(TextSpan(children: child, style: style));
  }

  void _environment(List<InlineSpan> spans) {
    _skipSpaces();
    if (_index >= source.length || source[_index] != '{') {
      throw const _UnsupportedTex('missing environment name');
    }
    _index += 1;
    final int start = _index;
    while (_index < source.length &&
        RegExp(r'[A-Za-z*]').hasMatch(source[_index])) {
      _index += 1;
    }
    final String name = source.substring(start, _index);
    if (_index >= source.length || source[_index] != '}') {
      throw const _UnsupportedTex('invalid environment name');
    }
    _index += 1;
    if (!_environments.contains(name)) {
      throw _UnsupportedTex('unsupported environment "$name"');
    }
    if (name == 'array' || name == 'subarray') {
      _rawBrace();
    }
    if (name == 'alignedat') {
      final int? pairs = int.tryParse(_rawBrace().trim());
      if (pairs == null || pairs < 1) {
        throw const _UnsupportedTex('alignedat needs a column count');
      }
    }
    final String body = _readEnvironmentBody(name);
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: _buildEnvironment(name, body),
      ),
    );
  }

  String _rawBrace() {
    _skipSpaces();
    if (_index >= source.length || source[_index] != '{') {
      throw const _UnsupportedTex('missing command argument');
    }
    _index += 1;
    final int start = _index;
    int depth = 1;
    while (_index < source.length) {
      final String char = source[_index];
      if (char == '{') depth += 1;
      if (char == '}') {
        depth -= 1;
        if (depth == 0) {
          final String raw = source.substring(start, _index);
          _index += 1;
          return raw;
        }
      }
      _index += 1;
    }
    throw const _UnsupportedTex('unclosed command argument');
  }

  String _readEnvironmentBody(String name) {
    final int start = _index;
    int depth = 1;
    while (_index < source.length) {
      if (source.startsWith(r'\begin{', _index)) {
        final int close = source.indexOf('}', _index + 7);
        depth += 1;
        _index = close == -1 ? source.length : close + 1;
        continue;
      }
      if (source.startsWith(r'\end{', _index)) {
        final int close = source.indexOf('}', _index + 5);
        if (close == -1) break;
        final String endName = source.substring(_index + 5, close).trim();
        depth -= 1;
        if (depth == 0) {
          if (endName != name) {
            throw _UnsupportedTex(
              'environment "$name" is closed by "$endName"',
            );
          }
          final String body = source.substring(start, _index);
          _index = close + 1;
          return body;
        }
        _index = close + 1;
        continue;
      }
      _index += 1;
    }
    throw _UnsupportedTex('unclosed environment "$name"');
  }

  Widget _buildEnvironment(String name, String body) {
    final List<List<String>> rows = _splitRows(body).map(_splitCells).toList();
    switch (name) {
      case 'pmatrix':
        return _grid(rows, left: '(', right: ')');
      case 'bmatrix':
        return _grid(rows, left: '[', right: ']');
      case 'Bmatrix':
        return _grid(rows, left: '{', right: '}');
      case 'vmatrix':
        return _grid(rows, left: '|', right: '|');
      case 'Vmatrix':
        return _grid(rows, left: '‖', right: '‖');
      case 'cases':
      case 'dcases':
        return _cases(rows, left: true);
      case 'rcases':
        return _cases(rows, left: false);
      case 'gathered':
        return _aligned(rows, centered: true);
      case 'aligned':
      case 'alignedat':
      case 'split':
        return _aligned(rows, centered: false);
      default:
        return _grid(rows);
    }
  }

  Widget _grid(List<List<String>> rows, {String? left, String? right}) {
    final Widget column = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final List<String> row in rows)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final String cell in row)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  child: _cell(cell),
                ),
            ],
          ),
      ],
    );
    if (left == null && right == null) return column;
    final double size = (_size * (1.0 + rows.length * 0.55)).clamp(
      _size * 1.4,
      _size * 4,
    );
    final TextStyle markStyle = base.copyWith(fontSize: size, height: 1);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (left != null) Text(left, style: markStyle),
        column,
        if (right != null) Text(right, style: markStyle),
      ],
    );
  }

  Widget _cases(List<List<String>> rows, {required bool left}) {
    final Widget body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final List<String> row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int index = 0; index < row.length; index++)
                  Padding(
                    padding: EdgeInsets.only(left: index == 0 ? 0 : 12),
                    child: _cell(row[index]),
                  ),
              ],
            ),
          ),
      ],
    );
    final double size = (_size * (1.0 + rows.length * 0.8)).clamp(
      _size * 1.6,
      _size * 5,
    );
    final Widget mark = Text(
      left ? '{' : '}',
      style: base.copyWith(fontSize: size, height: 1),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: left ? <Widget>[mark, body] : <Widget>[body, mark],
    );
  }

  Widget _aligned(List<List<String>> rows, {required bool centered}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: <Widget>[
        for (final List<String> row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (int index = 0; index < row.length; index++)
                  Padding(
                    padding: EdgeInsets.only(left: index == 0 ? 0 : 12),
                    child: _cell(row[index]),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(String cell) => Text.rich(
    TextSpan(children: _MathParser(cell, base).parse()),
    style: base,
  );

  void _skipSpaces() {
    while (_index < source.length && source[_index] == ' ') {
      _index += 1;
    }
  }
}

List<String> _splitRows(String body) => _split(body, rowBreak: true);

List<String> _splitCells(String body) => _split(body, rowBreak: false);

List<String> _split(String body, {required bool rowBreak}) {
  final List<String> parts = <String>[];
  int index = 0;
  int start = 0;
  int braces = 0;
  int environments = 0;
  while (index < body.length) {
    if (body.startsWith(r'\begin{', index)) {
      environments += 1;
      final int close = body.indexOf('}', index + 7);
      index = close == -1 ? body.length : close + 1;
      continue;
    }
    if (body.startsWith(r'\end{', index)) {
      if (environments > 0) environments -= 1;
      final int close = body.indexOf('}', index + 5);
      index = close == -1 ? body.length : close + 1;
      continue;
    }
    final String char = body[index];
    if (char == '\\') {
      if (rowBreak &&
          braces == 0 &&
          environments == 0 &&
          index + 1 < body.length &&
          body[index + 1] == '\\') {
        parts.add(body.substring(start, index));
        index += 2;
        start = index;
        continue;
      }
      index += 2;
      continue;
    }
    if (char == '{') braces += 1;
    if (char == '}' && braces > 0) braces -= 1;
    if (!rowBreak && char == '&' && braces == 0 && environments == 0) {
      parts.add(body.substring(start, index));
      start = index + 1;
    }
    index += 1;
  }
  parts.add(body.substring(start));
  return parts;
}

class _Fraction extends StatelessWidget {
  const _Fraction({
    required this.numerator,
    required this.denominator,
    required this.style,
  });

  final List<InlineSpan> numerator;
  final List<InlineSpan> denominator;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final TextStyle small = style.copyWith(
      fontSize: (style.fontSize ?? 16) * 0.92,
    );
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Text.rich(TextSpan(children: numerator), style: small),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Container(
              height: 1,
              color: style.color ?? DefaultTextStyle.of(context).style.color,
            ),
          ),
          Center(
            child: Text.rich(TextSpan(children: denominator), style: small),
          ),
        ],
      ),
    );
  }
}
