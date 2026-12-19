import Link from 'next/link'
import { notFound } from 'next/navigation'
import { ctx } from '@/lib/ctx'
import { moduleItems } from '@/lib/data'
import { Rows } from '@/components/ItemList'
export default async function Page({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params; const { s, user } = await ctx()
  const { data: d } = await s.from('disciplines').select('name,cover_path').eq('slug', slug).maybeSingle()
  if (!d) notFound()
  const items = (await moduleItems(s, user.id)).filter((i: any) => i.discSlug === slug)
  return (<><p className="crumb"><Link href="/">Início</Link> / {d.name}</p>
    <div className="hero"><div className="cv"><img src={d.cover_path} alt="" /></div><div><h1 style={{ marginTop: 0 }}>{d.name}</h1><p className="mu" style={{ margin: 0 }}>{items.length} módulos</p></div></div>
    <h2>Módulos</h2><div className="box"><Rows items={items} /></div></>)
}
