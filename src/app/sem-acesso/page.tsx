import { signOut } from '@/app/actions'
export default function Page() {
  return (<div className="form"><img src="/img/logo.png" alt="Gabaritei Tudo" /><h1 style={{ margin: 0 }}>Acesso não liberado</h1>
    <p className="mu">Esta conta ainda não tem acesso ativo. Se você acabou de comprar, aguarde alguns minutos e entre de novo. Se persistir, fale com o suporte.</p>
    <form action={signOut}><button className="btn ghost">Sair</button></form></div>)
}
