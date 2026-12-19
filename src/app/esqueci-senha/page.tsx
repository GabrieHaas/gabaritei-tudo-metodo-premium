import { forgot } from '@/app/actions'
export default async function Page({ searchParams }: { searchParams: Promise<any> }) {
  const q = await searchParams
  return (<form className="form" action={forgot}><img src="/img/logo.png" alt="Gabaritei Tudo" /><h1 style={{ margin: 0 }}>Recuperar senha</h1>
  {q.ok ? <p className="msg">Se este e-mail tiver acesso, enviamos um link para criar uma nova senha.</p> : null}
  <input name="email" type="email" placeholder="E-mail da compra" required autoComplete="email" />
  <button className="btn">Enviar link</button><a className="mu" href="/login">Voltar</a></form>)
}
