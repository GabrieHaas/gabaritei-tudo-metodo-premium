import { ctx } from '@/lib/ctx'
import { moduleItems } from '@/lib/data'
import { Rows } from '@/components/ItemList'
export default async function Page() {
  const { s, user } = await ctx(); const fav = (await moduleItems(s, user.id)).filter((i: any) => i.fav)
  return (<><h1>Favoritos</h1><div className="box" style={{ marginTop: 18 }}>{fav.length ? <Rows items={fav} /> : <span className="mu">Nenhum favorito ainda. Use a estrela na biblioteca.</span>}</div></>)
}
