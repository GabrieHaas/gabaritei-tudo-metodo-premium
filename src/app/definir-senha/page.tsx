import { setPassword } from '@/app/actions'
import { redirect } from 'next/navigation'
import { sb } from '@/lib/supabase/server'
export default async function Page({ searchParams }: { searchParams: Promise<any> }) {
  const q = await searchParams
  const { data: { user } } = await (await sb()).auth.getUser(); if (!user) redirect('/login')
  return (<form className="form" action={setPassword}><img src="/img/logo.png" alt="Gabaritei Tudo" /><h1 style={{ margin: 0 }}>Defina sua senha</h1>
  {q.e && <p className="msg">{q.e === "1" ? "Use ao menos 8 caracteres e repita a mesma senha." : "Link expirado. Peça um novo em Esqueci minha senha."}</p>}
  <input name="password" type="password" placeholder="Nova senha (mín. 8 caracteres)" minLength={8} required autoComplete="new-password" /><input name="confirm" type="password" placeholder="Repita a senha" minLength={8} required autoComplete="new-password" />
  <button className="btn">Salvar senha</button></form>)
}
