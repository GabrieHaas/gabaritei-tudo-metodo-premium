import 'server-only'
import { createClient } from '@supabase/supabase-js'
// Chave privada: só roda no servidor.
export const adminClient = () =>
  createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.SUPABASE_SERVICE_ROLE_KEY!, { auth: { persistSession: false } })
