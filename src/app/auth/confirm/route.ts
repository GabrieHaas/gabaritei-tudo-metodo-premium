import { NextResponse, type NextRequest } from 'next/server'
import { sb } from '@/lib/supabase/server'
// Recebe o link dos e-mails (convite e recuperação) e abre a sessão.
export async function GET(req: NextRequest) {
  const u = req.nextUrl, hash = u.searchParams.get('token_hash'), type = u.searchParams.get('type') as any
  const next = u.searchParams.get('next') ?? '/definir-senha'
  if (hash && type) {
    const { error } = await (await sb()).auth.verifyOtp({ type, token_hash: hash })
    if (!error) return NextResponse.redirect(new URL(next.startsWith('/') ? next : '/definir-senha', u))
  }
  return NextResponse.redirect(new URL('/login?e=1', u))
}
