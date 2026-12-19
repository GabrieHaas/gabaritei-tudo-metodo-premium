import Link from 'next/link'
import { adminCtx } from '@/lib/ctx'
import { adminClient } from '@/lib/supabase/admin'
import { setAccess, deleteUser } from '../actions'
export default async function Page() {
  await adminCtx(); const a = adminClient()
  const [{ data: u }, { data: e }] = await Promise.all([a.auth.admin.listUsers({ perPage: 200 }), a.from('entitlements').select('user_id,status')])
  const st = new Map((e ?? []).map((x: any) => [x.user_id, x.status]))
  return (<><p className="crumb"><Link href="/admin">Administração</Link> / Alunos</p><h1>Alunos</h1>
    <div className="box" style={{ overflowX: 'auto' }}><table><thead><tr><th>E-mail</th><th>Acesso</th><th></th></tr></thead><tbody>
      {(u?.users ?? []).map((x: any) => { const on = st.get(x.id) === 'active'; return (<tr key={x.id}><td>{x.email}</td><td>{on ? 'ativo' : st.get(x.id) ?? 'sem acesso'}</td>
        <td><form action={setAccess.bind(null, x.id, on ? 'revoked' : 'active')}><button className="btn ghost">{on ? 'Revogar' : 'Liberar'}</button></form><form action={deleteUser.bind(null, x.id)} className="stack"><label style={{ fontSize: 12 }}><input type="checkbox" name="confirm" value="sim" /> confirmo</label><button className="btn ghost">Excluir conta e dados</button></form></td></tr>) })}</tbody></table></div></>)
}
