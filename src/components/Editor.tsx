'use client'
import { useEffect, useRef, useState } from 'react'
import { previewMd, uploadImage } from '@/app/(app)/admin/actions'
const TABLE = '\n| Coluna A | Coluna B |\n|---|---|\n| item | item |\n'
export function Editor({ lessonId, initial }: { lessonId: string; initial: string }) {
  const [v, setV] = useState(initial), [html, setHtml] = useState(''), [msg, setMsg] = useState(''), ta = useRef<HTMLTextAreaElement>(null)
  useEffect(() => { const t = setTimeout(async () => setHtml(await previewMd(v)), 500); return () => clearTimeout(t) }, [v])
  function ins(a: string, b = '', ph = 'texto') {
    const e = ta.current!, s = e.selectionStart, f = e.selectionEnd, sel = v.slice(s, f) || ph
    setV(v.slice(0, s) + a + sel + b + v.slice(f)); setTimeout(() => { e.focus(); e.setSelectionRange(s + a.length, s + a.length + sel.length) }, 0)
  }
  async function img(e: React.ChangeEvent<HTMLInputElement>) {
    const f = e.target.files?.[0]; if (!f) return; const fd = new FormData(); fd.set('file', f); setMsg('Enviando imagem…')
    const r = await uploadImage(lessonId, fd); setMsg(r.error ?? ''); if (r.path) ins(`\n![descrição da imagem](storage://lesson-files/${r.path})\n`, '', ''); e.target.value = ''
  }
  const B = (t: string, f: () => void) => <button type="button" onClick={f}>{t}</button>
  return (<><div className="tb">{B('Título', () => ins('\n## ', '\n', 'Título'))}{B('Subtítulo', () => ins('\n### ', '\n', 'Subtítulo'))}{B('Negrito', () => ins('**', '**'))}{B('Itálico', () => ins('*', '*'))}
    {B('Lista', () => ins('\n- ', '\n', 'item'))}{B('Lista numerada', () => ins('\n1. ', '\n', 'item'))}{B('Tabela', () => ins(TABLE, '', ''))}{B('Fórmula', () => ins('$', '$', 'x^2 + 1'))}{B('Fórmula em bloco', () => ins('\n$$\n', '\n$$\n', '\\frac{a}{b}'))}
    {B('Citação', () => ins('\n> ', '\n', 'citação'))}{B('Link', () => ins('[', '](https://)', 'texto'))}<label className="btn ghost" style={{ padding: '4px 10px', fontSize: 13 }}>Imagem<input type="file" accept="image/png,image/jpeg,image/webp" hidden onChange={img} /></label></div>
    {msg && <p className="msg">{msg}</p>}
    <div className="editor"><div><textarea ref={ta} name="body" value={v} onChange={(e) => setV(e.target.value)} aria-label="Conteúdo da aula" /></div>
      <div><div className="prev lesson" dangerouslySetInnerHTML={{ __html: html || '<p class="mu">A pré-visualização aparece aqui.</p>' }} /></div></div></>)
}
