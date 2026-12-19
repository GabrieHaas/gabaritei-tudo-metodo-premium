import { renderMd } from '@/lib/render'
import { Quiz } from './Quiz'
export async function LessonView({ l, s }: { l: any; s: any }) {
  const [{ data: ex }, { data: mats }] = await Promise.all([
    s.from('exercises').select('*').eq('lesson_id', l.id).order('sort').order('id'), s.from('materials').select('*').eq('lesson_id', l.id)])
  const body = l.format === 'html' ? l.body_html : await renderMd(l.body_md, s)
  const refs = l.references_md ? await renderMd(l.references_md, s) : ''
  const files = await Promise.all((mats ?? []).map(async (m: any) => ({ ...m, url: (await s.storage.from('lesson-files').createSignedUrl(m.storage_path, 3600)).data?.signedUrl })))
  return (<article className="lesson"><div dangerouslySetInnerHTML={{ __html: body }} />
    {l.format === 'markdown' && <Quiz items={ex ?? []} />}
    {files.length > 0 && <div className="obj"><b>Materiais para baixar</b><ul>{files.map((f: any) => <li key={f.id}>{f.url ? <a href={f.url}><u>{f.title}</u></a> : f.title}</li>)}</ul></div>}
    {refs && <div className="refs"><b>Referências</b><div dangerouslySetInnerHTML={{ __html: refs }} /></div>}</article>)
}
