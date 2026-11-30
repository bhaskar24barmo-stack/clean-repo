import { supabase } from '@/lib/supabase';

export interface CoupleInfo {
  conversationId: string;
  memberCount: number;
  status: string;
  userId: string;
  partnerUserId: string | null;
}

function ensureClient() {
  if (!supabase) throw new Error('Couple setup is unavailable right now.');
  return supabase;
}

export async function getCurrentCouple(): Promise<CoupleInfo | null> {
  const { data, error } = await ensureClient().rpc('get_current_couple');
  if (error) throw new Error('Could not check your couple status. Please try again.');
  const row = Array.isArray(data) ? data[0] : data;
  if (!row) return null;
  const value = row as Record<string, unknown>;
  const conversationId = String(value.conversation_id ?? value.conversationId ?? '');
  if (!conversationId) return null;
  return {
    conversationId,
    memberCount: Number(value.member_count ?? value.memberCount ?? 0),
    status: String(value.status ?? 'pending'),
    userId: String(value.user_id ?? value.userId ?? ''),
    partnerUserId: (value.partner_user_id ?? value.partnerUserId)
      ? String(value.partner_user_id ?? value.partnerUserId)
      : null,
  };
}

export async function createCoupleInvite(): Promise<{ conversationId: string; inviteCode: string; expiresAt: string }> {
  const { data, error } = await ensureClient().rpc('create_couple_invite');
  if (error) throw new Error('Could not create an invite. Please try again.');
  const row = Array.isArray(data) ? data[0] : data;
  const value = (row ?? {}) as Record<string, unknown>;
  const conversationId = String(value.conversation_id ?? value.conversationId ?? '');
  const inviteCode = String(value.invite_code ?? value.inviteCode ?? '');
  const expiresAt = String(value.expires_at ?? value.expiresAt ?? '');
  if (!conversationId || !inviteCode) throw new Error('The invite could not be created. Please try again.');
  return { conversationId, inviteCode, expiresAt };
}

export async function joinCouple(inviteCode: string): Promise<string> {
  const { data, error } = await ensureClient().rpc('join_couple', { p_invite_code: inviteCode.trim() });
  if (error) throw new Error('Could not join with that code. Check it and try again.');
  const result = Array.isArray(data) ? data[0] : data;
  if (typeof result === 'string' && result) return result;
  if (result && typeof result === 'object') {
    const value = result as Record<string, unknown>;
    const conversationId = value.conversation_id ?? value.conversationId;
    if (typeof conversationId === 'string' && conversationId) return conversationId;
  }
  if (typeof data === 'string' && data) return data;
  throw new Error('Could not confirm the couple connection. Please refresh and check again.');
}
