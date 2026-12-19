import Link from 'next/link'
import { notFound } from 'next/navigation'
import { adminCtx } from '@/lib/ctx'
import { Editor } from '@/components/Editor'
import { saveLesson, deleteLesson, addPdf, deleteMaterial, addExercise, deleteExercise } from '../../actions'
const OKMSG: any = { rascunho: 'Rascunho salvo.', em_revisao: 'Enviada para revisão.', publicado: 'Aula aprovada e publicada.' }
export default async function Page({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<any> }) {
  const { id } = await params; const q = await searchParams; const { s } = await adminCtx()
  const { data: l } = await s.from('lessons').select('*').eq('id', id).maybeSingle(); if (!l) notFound()
  const [{ data: mats }, { data: ex }] = await Promise.all([s.from('materials').select('*').eq('lesson_id', id), s.from('exercises').select('*').eq('lesson_id', id).order('sort')])
  const md = l.format === 'markdown'
  return (<><p className="crumb"><Link href="/admin">Administração</Link> / Aula</p><h1>Editar aula</h1>
    {q.ok && <p className="msg">{OKMSG[q.ok]}</p>}{q.e && <p className="msg">{q.e === '1' ? 'Não foi possível salvar.' : q.e}</p>}
    <p className="mu">Situação: <span className="tag">{l.status}</span> <Link className="btn ghost" href={`/admin/aula/${id}/previa`}>Ver como aluno</Link></p>
    <form action={saveLesson.bind(null, id)}>
      <div className="stack"><input name="title" defaultValue={l.title} required aria-label="Título" style={{ flex: 2 }} />
        <select name="level" defaultValue={l.level} aria-label="Nível de aprendizagem"><option value="basico">Básico</option><option value="intermediario">Intermediário</option><option value="avancado">Avançado</option></select>
        <input name="reading_min" type="number" defaultValue={l.reading_min ?? ''} placeholder="Min. de leitura" style={{ minWidth: 0, flex: '0 0 140px' }} /><input name="sort" type="number" defaultValue={l.sort} placeholder="Ordem" style={{ minWidth: 0, flex: '0 0 90px' }} /></div>
      {md ? <Editor lessonId={id} initial={l.body_md} /> : <p className="msg">Esta aula foi aprovada em formato HTML e o texto fica protegido contra alterações. Você pode mudar nível, ordem e situação.</p>}
      <h2>Referências bibliográficas</h2><textarea name="references" defaultValue={l.references_md} style={{ minHeight: 110 }} aria-label="Referências" placeholder="Uma por linha. Ex.: BRASIL. Ministério da Educação. Base Nacional Comum Curricular. Brasília, 2018." />
      <div className="stack" style={{ marginTop: 14 }}><button className="btn ghost" name="intent" value="rascunho">Salvar rascunho</button><button className="btn ghost" name="intent" value="em_revisao">Enviar para revisão</button><button className="btn" name="intent" value="publicado">Aprovar e publicar</button></div></form>
    <h2>PDFs</h2><div className="box">{(mats ?? []).map((m: any) => <div className="stack" key={m.id}>{m.title}<form action={deleteMaterial.bind(null, m.id, m.storage_path)}><button className="btn ghost">Remover</button></form></div>)}
      <form className="stack" action={addPdf.bind(null, id)}><input name="title" placeholder="Nome do material" /><input type="file" name="file" accept="application/pdf" required style={{ minWidth: 0 }} /><button className="btn">Enviar PDF</button></form></div>
    {md && <><h2>Exercícios</h2><div className="box">{(ex ?? []).map((e: any, n: number) => <div className="stack" key={e.id}><span><b>{n + 1}.</b> {e.prompt} <span className="tag">{e.level}</span></span><form action={deleteExercise.bind(null, e.id)}><button className="btn ghost">Remover</button></form></div>)}
      <form className="form" style={{ margin: '12px 0 0', maxWidth: 'none', padding: 0 }} action={addExercise.bind(null, id)}><b>Novo exercício</b>
        <textarea name="prompt" style={{ minHeight: 70 }} placeholder="Enunciado" required /><textarea name="options" style={{ minHeight: 100 }} placeholder={'Alternativas, uma por linha (2 a 6)'} required />
        <div className="stack"><input name="answer" type="number" min="1" max="6" placeholder="Nº da alternativa correta" required style={{ flex: '0 0 220px', minWidth: 0 }} /><select name="level" aria-label="Nível"><option value="basico">Básico</option><option value="intermediario">Intermediário</option><option value="avancado">Avançado</option></select></div>
        <textarea name="explanation" style={{ minHeight: 90 }} placeholder="Gabarito comentado: explique o raciocínio" required /><button className="btn">Adicionar exercício</button></form></div></>}
    <h2>Excluir</h2><form action={deleteLesson.bind(null, id)}><button className="btn ghost">Excluir aula</button></form></>)
}
