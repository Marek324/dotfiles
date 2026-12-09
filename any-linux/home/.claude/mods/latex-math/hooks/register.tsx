import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

import type { Rendered } from '../types'

// Terminal cell size in pixels (CSI 16t in Ghostty under herdr) and the
// PNG scale (1 = exact screen pixels; render.sh supersamples 4x itself).
// ZOOM is the math size, % of the text size.
const CELL_W = 8
const CELL_H = 14
const SCALE = 1
const ZOOM = 180

const images = atom({ plugin: 'latex-math', key: 'images' } as const, {}, {
  shape: 'images-1',
})

// ── Unicode conversion (inline math, and the fallback for display math) ──

const SYMBOLS: Record<string, string> = {
  alpha: 'α', beta: 'β', gamma: 'γ', delta: 'δ', epsilon: 'ϵ', varepsilon: 'ε',
  zeta: 'ζ', eta: 'η', theta: 'θ', vartheta: 'ϑ', iota: 'ι', kappa: 'κ',
  lambda: 'λ', mu: 'μ', nu: 'ν', xi: 'ξ', pi: 'π', varpi: 'ϖ', rho: 'ρ',
  varrho: 'ϱ', sigma: 'σ', varsigma: 'ς', tau: 'τ', upsilon: 'υ', phi: 'ϕ',
  varphi: 'φ', chi: 'χ', psi: 'ψ', omega: 'ω',
  Gamma: 'Γ', Delta: 'Δ', Theta: 'Θ', Lambda: 'Λ', Xi: 'Ξ', Pi: 'Π',
  Sigma: 'Σ', Upsilon: 'Υ', Phi: 'Φ', Psi: 'Ψ', Omega: 'Ω',
  sum: '∑', prod: '∏', coprod: '∐', int: '∫', iint: '∬', iiint: '∭', oint: '∮',
  bigcup: '⋃', bigcap: '⋂', bigoplus: '⨁', bigotimes: '⨂',
  infty: '∞', partial: '∂', nabla: '∇', forall: '∀', exists: '∃', nexists: '∄',
  emptyset: '∅', varnothing: '∅', in: '∈', notin: '∉', ni: '∋',
  subset: '⊂', supset: '⊃', subseteq: '⊆', supseteq: '⊇', cup: '∪', cap: '∩',
  setminus: '∖', land: '∧', wedge: '∧', lor: '∨', vee: '∨', neg: '¬', lnot: '¬',
  times: '×', div: '÷', cdot: '·', cdots: '⋯', ldots: '…', dots: '…',
  vdots: '⋮', ddots: '⋱', pm: '±', mp: '∓', ast: '∗', star: '⋆', circ: '∘',
  bullet: '•', oplus: '⊕', otimes: '⊗', odot: '⊙',
  leq: '≤', le: '≤', geq: '≥', ge: '≥', neq: '≠', ne: '≠', approx: '≈',
  equiv: '≡', sim: '∼', simeq: '≃', cong: '≅', propto: '∝', ll: '≪', gg: '≫',
  prec: '≺', succ: '≻', perp: '⊥', parallel: '∥', mid: '∣', models: '⊨',
  vdash: '⊢', to: '→', rightarrow: '→', leftarrow: '←', gets: '←',
  leftrightarrow: '↔', Rightarrow: '⇒', Leftarrow: '⇐', Leftrightarrow: '⇔',
  implies: '⟹', impliedby: '⟸', iff: '⟺', mapsto: '↦', uparrow: '↑',
  downarrow: '↓', longrightarrow: '⟶', longleftarrow: '⟵', hookrightarrow: '↪',
  aleph: 'ℵ', hbar: 'ℏ', ell: 'ℓ', Re: 'ℜ', Im: 'ℑ', wp: '℘', angle: '∠',
  triangle: '△', square: '□', top: '⊤', bot: '⊥', prime: '′', deg: '°',
  langle: '⟨', rangle: '⟩', lceil: '⌈', rceil: '⌉', lfloor: '⌊', rfloor: '⌋',
  lvert: '|', rvert: '|', vert: '|', lVert: '‖', rVert: '‖', Vert: '‖',
  '{': '{', '}': '}', '%': '%', '$': '$', '&': '&', '#': '#', _: '_',
  ',': ' ', ';': ' ', ':': ' ', '!': '', ' ': ' ', quad: '  ', qquad: '    ',
  colon: ':', backslash: '\\', '|': '‖',
}

const FUNCTIONS = new Set([
  'sin', 'cos', 'tan', 'cot', 'sec', 'csc', 'arcsin', 'arccos', 'arctan',
  'sinh', 'cosh', 'tanh', 'log', 'ln', 'lg', 'exp', 'lim', 'liminf', 'limsup',
  'max', 'min', 'sup', 'inf', 'det', 'dim', 'ker', 'deg', 'gcd', 'arg', 'Pr',
  'mod', 'bmod', 'hom',
])

const SUP: Record<string, string> = {
  '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴', '5': '⁵', '6': '⁶',
  '7': '⁷', '8': '⁸', '9': '⁹', '+': '⁺', '-': '⁻', '−': '⁻', '=': '⁼',
  '(': '⁽', ')': '⁾', a: 'ᵃ', b: 'ᵇ', c: 'ᶜ', d: 'ᵈ', e: 'ᵉ', f: 'ᶠ', g: 'ᵍ',
  h: 'ʰ', i: 'ⁱ', j: 'ʲ', k: 'ᵏ', l: 'ˡ', m: 'ᵐ', n: 'ⁿ', o: 'ᵒ', p: 'ᵖ',
  r: 'ʳ', s: 'ˢ', t: 'ᵗ', u: 'ᵘ', v: 'ᵛ', w: 'ʷ', x: 'ˣ', y: 'ʸ', z: 'ᶻ',
  A: 'ᴬ', B: 'ᴮ', D: 'ᴰ', E: 'ᴱ', G: 'ᴳ', H: 'ᴴ', I: 'ᴵ', J: 'ᴶ', K: 'ᴷ',
  L: 'ᴸ', M: 'ᴹ', N: 'ᴺ', O: 'ᴼ', P: 'ᴾ', R: 'ᴿ', T: 'ᵀ', U: 'ᵁ', V: 'ⱽ',
  W: 'ᵂ', 'α': 'ᵅ', 'β': 'ᵝ', 'γ': 'ᵞ', 'δ': 'ᵟ', 'θ': 'ᶿ', 'ϕ': 'ᵠ',
  'φ': 'ᵠ', 'χ': 'ᵡ', '′': '′', '*': '*', ' ': ' ', '∞': '^∞',
}

const SUB: Record<string, string> = {
  '0': '₀', '1': '₁', '2': '₂', '3': '₃', '4': '₄', '5': '₅', '6': '₆',
  '7': '₇', '8': '₈', '9': '₉', '+': '₊', '-': '₋', '−': '₋', '=': '₌',
  '(': '₍', ')': '₎', a: 'ₐ', e: 'ₑ', h: 'ₕ', i: 'ᵢ', j: 'ⱼ', k: 'ₖ', l: 'ₗ',
  m: 'ₘ', n: 'ₙ', o: 'ₒ', p: 'ₚ', r: 'ᵣ', s: 'ₛ', t: 'ₜ', u: 'ᵤ', v: 'ᵥ',
  x: 'ₓ', 'β': 'ᵦ', 'γ': 'ᵧ', 'ρ': 'ᵨ', 'ϕ': 'ᵩ', 'φ': 'ᵩ', 'χ': 'ᵪ', ' ': ' ',
}

const BB: Record<string, string> = {
  N: 'ℕ', Z: 'ℤ', Q: 'ℚ', R: 'ℝ', C: 'ℂ', P: 'ℙ', H: 'ℍ', E: '𝔼', '1': '𝟙',
}
const CAL: Record<string, string> = {
  A: '𝒜', B: 'ℬ', C: '𝒞', D: '𝒟', E: 'ℰ', F: 'ℱ', G: '𝒢', H: 'ℋ', I: 'ℐ',
  L: 'ℒ', M: 'ℳ', N: '𝒩', O: '𝒪', P: '𝒫', R: 'ℛ', S: '𝒮', T: '𝒯', X: '𝒳',
}
const ACCENTS: Record<string, string> = {
  hat: '̂', widehat: '̂', bar: '̄', overline: '̅',
  tilde: '̃', widetilde: '̃', vec: '⃗', dot: '̇',
  ddot: '̈', underline: '̲',
}

function toUnicode(src: string): string {
  let i = 0

  // One argument: a braced group, a command, or a single character.
  const arg = (): string => {
    while (src[i] === ' ') i++
    if (src[i] === '{') {
      i++
      const start = i
      let depth = 1
      while (i < src.length && depth > 0) {
        if (src[i] === '\\') i++
        else if (src[i] === '{') depth++
        else if (src[i] === '}') depth--
        i++
      }
      return toUnicode(src.slice(start, i - 1))
    }
    if (src[i] === '\\') return token()
    return src[i++] ?? ''
  }
  const rawArg = (): string => {
    while (src[i] === ' ') i++
    if (src[i] !== '{') return src[i++] ?? ''
    const start = ++i
    let depth = 1
    while (i < src.length && depth > 0) {
      if (src[i] === '{') depth++
      else if (src[i] === '}') depth--
      i++
    }
    return src.slice(start, i - 1)
  }
  const optArg = (): string | undefined => {
    if (src[i] !== '[') return undefined
    const end = src.indexOf(']', i)
    if (end < 0) return undefined
    const inner = src.slice(i + 1, end)
    i = end + 1
    return toUnicode(inner)
  }
  const wrap = (s: string) => ([...s].length > 1 && /[^\w′]/u.test(s) ? `(${s})` : s)
  const script = (s: string, table: Record<string, string>, mark: string) => {
    const chars = [...s]
    if (chars.every(c => c in table)) return chars.map(c => table[c]).join('')
    return `${mark}${wrap(s)}`
  }

  const token = (): string => {
    // At a backslash.
    i++
    let name = ''
    if (/[a-zA-Z]/.test(src[i] ?? '')) {
      while (/[a-zA-Z]/.test(src[i] ?? '')) name += src[i++]
    } else {
      name = src[i++] ?? ''
    }
    if (name === '\\') return '; '
    if (name === 'frac' || name === 'dfrac' || name === 'tfrac') {
      const a = arg()
      const b = arg()
      return `${wrap(a)}/${wrap(b)}`
    }
    if (name === 'binom') {
      const a = arg()
      const b = arg()
      return `C(${a}, ${b})`
    }
    if (name === 'sqrt') {
      const n = optArg()
      const x = arg()
      const root = n === '3' ? '∛' : n === '4' ? '∜' : n ? `${script(n, SUP, '')}√` : '√'
      return root + wrap(x)
    }
    if (name === 'mathbb') return [...rawArg()].map(c => BB[c] ?? c).join('')
    if (name === 'mathcal' || name === 'mathscr') {
      return [...rawArg()].map(c => CAL[c] ?? c).join('')
    }
    if (['text', 'mathrm', 'textrm', 'mathit', 'mathbf', 'boldsymbol', 'textbf',
      'textit', 'mathsf', 'mathtt', 'operatorname', 'emph'].includes(name)) {
      return name.startsWith('text') || name === 'emph' ? rawArg() : arg()
    }
    if (name in ACCENTS) {
      const x = arg()
      return [...x].length === 1 ? x + ACCENTS[name] : `${name}(${x})`
    }
    if (name === 'left' || name === 'right' || name === 'big' || name === 'Big'
      || name === 'bigg' || name === 'Bigg' || name === 'displaystyle'
      || name === 'limits' || name === 'nolimits') {
      if (src[i] === '.') i++
      return ''
    }
    if (name === 'begin' || name === 'end') {
      rawArg()
      return name === 'begin' ? '[' : ']'
    }
    if (name === 'not') {
      const x = arg()
      return x === '=' ? '≠' : x === '∈' ? '∉' : `${x}̸`
    }
    if (FUNCTIONS.has(name)) return name
    if (name in SYMBOLS) return SYMBOLS[name] ?? ""
    return `\\${name}`
  }

  let out = ''
  while (i < src.length) {
    const c = src[i]
    if (c === '\\') out += token()
    else if (c === '^') {
      i++
      out += script(arg(), SUP, '^')
    } else if (c === '_') {
      i++
      out += script(arg(), SUB, '_')
    } else if (c === '{' ) {
      out += arg()
    } else if (c === '}') {
      i++
    } else if (c === '&') {
      out += ' '
      i++
    } else if (c === '~') {
      out += ' '
      i++
    } else if (c === '\n') {
      out += ' '
      i++
    } else if (c === "'") {
      out += '′'
      i++
    } else if (c === '-') {
      out += '−'
      i++
    } else {
      out += c
      i++
    }
  }
  return out.replace(/ {3,}/g, '  ')
}

// ── Splitting a reply into markdown and display math ──

type Piece = { kind: 'md'; text: string } | { kind: 'math'; tex: string }

// Inline math: \( … \), or $…$ where the opening $ is followed by a non-space,
// the closing $ follows a non-space and is not followed by a digit (pandoc's
// rule, so "$5 and $10" stays prose).
const INLINE = /\\\((.+?)\\\)|(?<![\\$\w])\$(?=\S)([^$\n]+?)(?<=\S)\$(?![\d$])/g

function inlineMath(md: string): string {
  // Leave inline code spans alone.
  return md
    .split(/(`+[^`]*`+)/)
    .map((part, n) => (n % 2 === 1 ? part : part.replace(INLINE, (_m, a, b) => toUnicode(a ?? b))))
    .join('')
}

function split(text: string): Piece[] {
  const pieces: Piece[] = []
  let md = ''
  const flush = () => {
    if (md.trim() !== '') pieces.push({ kind: 'md', text: inlineMath(md.replace(/\n+$/, '')) })
    md = ''
  }
  const lines = text.split('\n')
  let fence: string | undefined
  for (let n = 0; n < lines.length; n++) {
    const line = lines[n] ?? ""
    const fenceMatch = /^\s*(`{3,}|~{3,})/.exec(line)
    if (fence) {
      md += line + '\n'
      if (fenceMatch && (fenceMatch[1] ?? "").startsWith(fence)) fence = undefined
      continue
    }
    if (fenceMatch) {
      fence = fenceMatch[1] ?? "```"
      md += line + '\n'
      continue
    }
    const open = /^\s*(\$\$|\\\[)(.*)$/.exec(line)
    if (!open) {
      md += line + '\n'
      continue
    }
    const close: string = open[1] === '$$' ? '$$' : '\\]'
    // Collect until the closing delimiter, possibly on the same line.
    let body = open[2] ?? ""
    let end = body.indexOf(close)
    let m = n
    while (end < 0 && m + 1 < lines.length) {
      m++
      body += '\n' + lines[m]
      end = body.indexOf(close)
    }
    if (end < 0) {
      md += line + '\n'
      continue
    }
    const after = body.slice(end + close.length).trim()
    flush()
    pieces.push({ kind: 'math', tex: body.slice(0, end).trim() })
    if (after) md += after + '\n'
    n = m
  }
  flush()
  return pieces
}

// ── Rendering display math to PNGs, outside the render hook ──

function hash(s: string): string {
  let h = 0x811c9dc5
  for (let n = 0; n < s.length; n++) {
    h ^= s.charCodeAt(n)
    h = Math.imul(h, 0x01000193)
  }
  return (h >>> 0).toString(16).padStart(8, '0')
}

const pending = new Set<string>()
let fg = { hex: 'c0c0c0', at: -Infinity }

export const register: Register = on => {
  on('ui.render', { component: 'AssistantMessage' }, async ($, e, next) => {
    if (e.surface !== 'terminal') return next(e)
    const text = e.props.text
    if (!/\$|\\\(|\\\[/.test(text)) return next(e)

    const pieces = split(text)
    if (!pieces.some(p => p.kind === 'math')) {
      const md = pieces.map(p => (p.kind === 'md' ? p.text : '')).join('\n')
      return next({ ...e, props: { ...e.props, text: md } })
    }

    const script = `${$.plugin.root}/bin/render.sh`
    const now = Date.now()
    if (now - fg.at > 5000) {
      fg.at = now
      const r = await $.process.run([script, '--fg'], { timeoutMs: 5000 }).catch(() => undefined)
      const hex = r?.stdout.trim()
      if (hex && /^[0-9a-fA-F]{6}$/.test(hex)) fg = { hex, at: now }
    }

    const cache = await read($, images)
    const keyOf = (tex: string) => hash(`v3-arev|${fg.hex}|${SCALE}|${CELL_W}x${CELL_H}|${ZOOM}|${tex}`)

    for (const p of pieces) {
      if (p.kind !== 'math') continue
      const key = keyOf(p.tex)
      if (key in cache || pending.has(key)) continue
      pending.add(key)
      void (async () => {
        let result: Rendered = { ok: false }
        try {
          const r = await $.process.run(
            [script, key, fg.hex, String(SCALE), String(CELL_W), String(CELL_H), String(ZOOM)],
            { stdin: p.tex, timeoutMs: 20000 },
          )
          const [cols, rows, path] = r.stdout.trim().split(' ')
          if (r.exitCode === 0 && path) {
            const { base64 } = await $.fs.read(path, { as: 'bytes' })
            result = { ok: true, png: base64, columns: Number(cols), rows: Number(rows) }
          }
        } catch {
          // Leave result as a failure: the Unicode version is drawn.
        }
        pending.delete(key)
        await update($, images, all => ({ ...all, [key]: result }))
      })()
    }

    const { Box, Markdown, Image, Text } = $.ui.resolve(e)
    const room = Math.max(10, (e.viewport?.columns ?? 80) - 4)

    const drawMath = (tex: string, n: number) => {
      const alt = toUnicode(tex)
      const img = cache[keyOf(tex)]
      if (img?.ok && img.columns <= room) {
        return (
          <Box key={`m${n}`} marginLeft={2} marginTop={1}>
            <Image source={{ png: img.png }} columns={img.columns} rows={img.rows} alt={alt} />
          </Box>
        )
      }
      return (
        <Box key={`m${n}`} marginLeft={2} marginTop={1}>
          <Text>{alt}</Text>
        </Box>
      )
    }

    // The first markdown piece goes through the engine's own row, so the
    // reply keeps its bullet; everything after is drawn below it.
    const p0 = pieces[0]
    const first = p0?.kind === 'md' ? p0.text : ''
    const rest = p0?.kind === 'md' ? pieces.slice(1) : pieces
    const head = await next({ ...e, props: { ...e.props, text: first } })

    return (
      <Box flexDirection="column">
        {head}
        {rest.map((p, n) =>
          p.kind === 'md' ? (
            <Box key={`t${n}`} marginLeft={2} marginTop={1}>
              <Markdown text={p.text} />
            </Box>
          ) : (
            drawMath(p.tex, n)
          ),
        )}
      </Box>
    )
  })
}
