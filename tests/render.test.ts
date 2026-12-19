import assert from 'node:assert/strict'
import { mdToHtml } from '../src/lib/render'
const h = (s: string) => mdToHtml(s)
assert.ok(!/<script/i.test(h('oi <script>alert(1)</script>')), 'script removido')
assert.ok(!/onerror/i.test(h('<img src=x onerror=alert(1)>')), 'html cru removido')
assert.ok(!/javascript:/i.test(h('[x](javascript:alert(1))')), 'link javascript: neutralizado')
assert.ok(!/<img/.test(h('![a](https://evil.com/x.png)')), 'imagem externa bloqueada')
assert.ok(/<img src="storage:\/\/lesson-files\/lessons\/a\/b.png"/.test(h('![a](storage://lesson-files/lessons/a/b.png)')), 'imagem do armazenamento ok')
assert.ok(/class="katex/.test(h('A fórmula $x^2 + 1$ aparece.')), 'formula inline')
assert.ok(/class="katex-display/.test(h('$$\n\\frac{a}{b}\n$$')), 'formula em bloco')
assert.ok(/<h2>/.test(h('## Titulo')) && /<h3>/.test(h('### Sub')), 'titulos')
assert.ok(/<table>/.test(h('|a|b|\n|-|-|\n|1|2|')), 'tabela')
assert.ok(/<ul>/.test(h('- a\n- b')) && /<ol>/.test(h('1. a\n2. b')), 'listas')
console.log('TESTES DO RENDERIZADOR PASSARAM')
