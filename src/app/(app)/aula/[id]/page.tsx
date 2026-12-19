import Link from 'next/link'
import { notFound } from 'next/navigation'
import { ctx } from '@/lib/ctx'
import { markDone } from '@/app/actions'
import { LessonView } from '@/components/LessonView'
export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params; const { s, user } = await ctx()
  const { data: l } = await s.from('lessons').select('*,module:modules(title,discipline:disciplines(name,slug))').eq('id', id).maybeSingle()
  if (!l) notFound()
  await s.from('lesson_views').insert({ user_id: user.id, lesson_id: id })
  const { data: dn } = await s.from('progress').select('lesson_id').eq('user_id', user.id).eq('lesson_id', id).maybeSingle()
  const m: any = l.module
  return (<><p className="crumb"><Link href="/">Início</Link> / <Link href={`/disciplina/${m.discipline.slug}`}>{m.discipline.name}</Link> / {m.title}</p>
    <LessonView l={l} s={s} />
    <div style={{ maxWidth: 680, margin: '20px auto' }}><form action={markDone.bind(null, id)}><button className="btn">{dn ? 'Aula concluída ✓' : 'Marcar como concluída'}</button></form></div></>)
}
