import { ctx } from '@/lib/ctx'
import { moduleItems } from '@/lib/data'
import { Library } from '@/components/ItemList'
export default async function Page() {
  const { s, user } = await ctx(); const items = await moduleItems(s, user.id)
  const discs = [...new Map(items.map((i: any) => [i.discSlug, { slug: i.discSlug, name: i.disc }])).values()]
  return (<><h1>Biblioteca</h1><p className="mu" style={{ margin: 0 }}>Todos os módulos, organizados por disciplina.</p><Library items={items} discs={discs as any} /></>)
}
