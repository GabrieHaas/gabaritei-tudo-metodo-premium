import { login } from '@/app/actions'
export default async function Page({ searchParams }: { searchParams: Promise<any> }) {
  const q = await searchParams
  return (<form className="form" action={login}><img src="/img/logo.png" alt="Gabaritei Tudo" /><h1 style={{ margin: 0 }}>Entrar</h1>
  {q.e && <p className="msg">E-mail ou senha incorretos.</p>}
  <input name="email" type="email" placeholder="E-mail" required autoComplete="email" /><input name="password" type="password" placeholder="Senha" required autoComplete="current-password" />
  <button className="btn">Entrar</button><a className="mu" href="/esqueci-senha">Esqueci minha senha</a><p className="mu" style={{ fontSize: 13 }}><a href="/privacidade">Privacidade</a> · <a href="/termos">Termos</a></p></form>)
}
