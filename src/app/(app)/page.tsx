import Link from 'next/link'
import { ctx } from '@/lib/ctx'
import { moduleItems } from '@/lib/data'
import { Rows } from '@/components/ItemList'
const Cover = ({ d }: { d: any }) => (<Link className="cv" href={`/disciplina/${d.slug}`}><img src={d.cover_path} alt="" loading="lazy" /><div>{d.name}<small>{d.modules.length} módulos</small></div></Link>)
export default async function Home() {
  const { s, user } = await ctx()
  const h = Number(new Date().toLocaleString('en-US', { hour: 'numeric', hour12: false, timeZone: 'America/Sao_Paulo' }))
  const g = h < 12 ? 'Bom dia' : h < 18 ? 'Boa tarde' : 'Boa noite'
  const [{ data: ds }, { count: total }, { count: done }, { data: last }, items] = await Promise.all([
    s.from('disciplines').select('slug,name,cover_path,sort,modules(id)').order('sort'),
    s.from('lessons').select('id', { count: 'exact', head: true }),
    s.from('progress').select('lesson_id', { count: 'exact', head: true }).eq('user_id', user.id),
    s.from('lesson_views').select('lesson_id,lessons(id,title,module:modules(title,discipline:disciplines(name)))').eq('user_id', user.id).order('viewed_at', { ascending: false }).limit(1),
    moduleItems(s, user.id)])
  let cont = last?.[0]?.lessons as any
  if (!cont) { const { data } = await s.from('lessons').select('id,title,module:modules(title,discipline:disciplines(name))').order('sort').limit(1); cont = data?.[0] }
  const p = total ? Math.round(((done ?? 0) / total) * 100) : 0, fav = items.filter((i: any) => i.fav)
  return (<><img className="banner" src="/img/banner.jpg" alt="Gabaritei Tudo. Seu universo de estudos em um só lugar." />
    <h1>{g}, estudante.</h1><p className="mu" style={{ margin: 0 }}>Retome de onde parou ou escolha uma disciplina.</p>
    <div className="row"><div className="box"><span className="mu">Continuar estudando</span>
      {cont ? <><h2 style={{ margin: '6px 0 4px' }}>{cont.title}</h2><p className="mu" style={{ margin: '0 0 16px' }}>{cont.module?.discipline?.name} · {cont.module?.title}</p><Link className="btn" href={`/aula/${cont.id}`}>Continuar aula</Link></> : <p className="mu">Nenhuma aula publicada ainda.</p>}</div>
      <div className="box"><span className="mu">Seu progresso</span><h2 style={{ margin: '6px 0 0' }}>{p}%</h2><div className="bar"><i style={{ width: p + '%' }} /></div><p className="mu" style={{ margin: '10px 0 0', fontSize: 13 }}>{done ?? 0} de {total ?? 0} aula(s) concluída(s)</p></div></div>
    <h2>Disciplinas</h2><div className="covers">{(ds ?? []).map((d: any) => <Cover key={d.slug} d={d} />)}</div>
    <h2>Favoritos</h2><div className="box">{fav.length ? <Rows items={fav} /> : <span className="mu">Toque na estrela de qualquer módulo para guardá-lo aqui.</span>}</div></>)
}
