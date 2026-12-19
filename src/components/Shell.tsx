'use client'
import Link from 'next/link'
import { usePathname } from 'next/navigation'
import { signOut } from '@/app/actions'
export function Nav({ admin }: { admin: boolean }) {
  const p = usePathname()
  const l = [['/', 'Início'], ['/biblioteca', 'Biblioteca'], ['/favoritos', 'Favoritos'], ...(admin ? [['/admin', 'Administração']] : [])]
  return (<nav>{l.map(([h, t]) => <Link key={h} href={h} className={(h === '/' ? p === '/' : p.startsWith(h)) ? 'on' : ''}>{t}</Link>)}
    <form action={signOut}><button className="navbtn">Sair</button></form></nav>)
}
export function ThemeBtn() {
  return <button className="theme" onClick={() => { const r = document.documentElement; r.dataset.theme = r.dataset.theme === 'light' || (!r.dataset.theme && matchMedia('(prefers-color-scheme: light)').matches) ? 'dark' : 'light' }}>Alternar tema</button>
}
