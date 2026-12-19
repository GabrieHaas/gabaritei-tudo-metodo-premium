import Link from 'next/link'
import { notFound } from 'next/navigation'
import { adminCtx } from '@/lib/ctx'
import { LessonView } from '@/components/LessonView'
export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params; const { s } = await adminCtx()
  const { data: l } = await s.from('lessons').select('*').eq('id', id).maybeSingle(); if (!l) notFound()
  return (<><p className="crumb"><Link href={`/admin/aula/${id}`}>Voltar ao editor</Link> · prévia, como o aluno verá ({l.status})</p><LessonView l={l} s={s} /></>)
}
