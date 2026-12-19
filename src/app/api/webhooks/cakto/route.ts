import { NextResponse } from 'next/server'
import { handleCakto } from '@/lib/cakto-handler'
import { caktoConfig, caktoEvents, caktoStore } from '@/lib/cakto-supabase'
export const runtime = 'nodejs'
export async function POST(req: Request) {
  const raw = Buffer.from(await req.arrayBuffer())   // bytes exatos: a assinatura é calculada sobre eles
  const r = await handleCakto(raw, { timestamp: req.headers.get('x-cakto-timestamp'), signature: req.headers.get('x-cakto-signature') },
    { ...caktoConfig(), events: caktoEvents(), store: caktoStore() })
  return NextResponse.json(r.body, { status: r.status })
}
