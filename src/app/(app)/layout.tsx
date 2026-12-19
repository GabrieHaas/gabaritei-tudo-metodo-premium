import Link from 'next/link'
import { redirect } from 'next/navigation'
import { ctx } from '@/lib/ctx'
import { Nav, ThemeBtn } from '@/components/Shell'
export default async function Layout({ children }: { children: React.ReactNode }) {
  const { isAdmin, hasAccess } = await ctx()
  if (!hasAccess) redirect('/sem-acesso')
  return (<div className="app"><aside><Link className="brand" href="/"><img src="/img/logo.png" alt="Gabaritei Tudo" /><span><b>Gabaritei</b> <span>Tudo</span></span></Link>
    <Nav admin={isAdmin} /><div className="side-foot">Seu universo de estudos em um só lugar.<br /><ThemeBtn /></div></aside><main><section>{children}</section></main></div>)
}
