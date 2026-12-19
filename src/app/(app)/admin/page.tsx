import Link from 'next/link'
import { adminCtx } from '@/lib/ctx'
import { addDiscipline, addModule, addLesson, setStatus, setModuleGrade } from './actions'
const ST = ['rascunho', 'em_revisao', 'publicado']
const Status = ({ table, id, v }: any) => (<form className="stack" action={setStatus.bind(null, table, id)}><select name="status" defaultValue={v} aria-label="Situação">{ST.map((s) => <option key={s}>{s}</option>)}</select><button className="btn ghost">Salvar</button></form>)
const Grades = ({ stages, v }: any) => (<select name="grade" defaultValue={v ?? ''} aria-label="Ano escolar"><option value="">Todos os anos</option>{stages.map((st: any) => <optgroup key={st.id} label={st.name}>{st.grades.sort((a: any, b: any) => a.sort - b.sort).map((g: any) => <option key={g.id} value={g.id}>{g.name}</option>)}</optgroup>)}</select>)
export default async function Page() {
  const { s } = await adminCtx()
  const [{ data: ds }, { data: stages }] = await Promise.all([
    s.from('disciplines').select('id,name,status,sort,modules(id,title,status,sort,grade_id,lessons(id,title,status,sort,level))').order('sort'),
    s.from('stages').select('id,name,sort,grades(id,name,sort)').order('sort')])
  const mods = (ds ?? []).flatMap((d: any) => d.modules.map((m: any) => ({ ...m, d: d.name })))
  return (<><h1>Administração</h1><p className="mu" style={{ margin: 0 }}><Link href="/admin/alunos"><u>Alunos</u></Link> · <Link href="/admin/eventos"><u>Eventos da Cakto</u></Link></p>
    <h2>Criar</h2><div className="box">
      <form className="stack" action={addDiscipline}><input name="name" placeholder="Nova disciplina" required /><button className="btn">Adicionar disciplina</button></form>
      <form className="stack" action={addModule}><select name="discipline" aria-label="Disciplina">{(ds ?? []).map((d: any) => <option key={d.id} value={d.id}>{d.name}</option>)}</select><Grades stages={stages ?? []} /><input name="title" placeholder="Novo módulo" required /><button className="btn">Adicionar módulo</button></form>
      <form className="stack" action={addLesson}><select name="module" aria-label="Módulo">{mods.map((m: any) => <option key={m.id} value={m.id}>{m.d} · {m.title}</option>)}</select><input name="title" placeholder="Nova aula" required /><button className="btn">Criar aula</button></form></div>
    {(ds ?? []).map((d: any) => (<div key={d.id}><h2>{d.name}</h2><div className="box"><Status table="disciplines" id={d.id} v={d.status} />
      {d.modules.sort((a: any, b: any) => a.sort - b.sort).map((m: any) => (<div key={m.id} style={{ borderTop: '1px solid var(--ln)', padding: '10px 0' }}><b>{m.title}</b><Status table="modules" id={m.id} v={m.status} />
        <form className="stack" action={setModuleGrade.bind(null, m.id)}><Grades stages={stages ?? []} v={m.grade_id} /><button className="btn ghost">Definir ano</button></form>
        {m.lessons.sort((a: any, b: any) => a.sort - b.sort).map((l: any) => <div className="stack" key={l.id}><Link className="btn ghost" href={`/admin/aula/${l.id}`}>Editar</Link>{l.title} <span className="tag">{l.level}</span><span className="tag">{l.status}</span></div>)}</div>))}</div></div>))}</>)
}
