import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { Copy, RefreshCw, Share2 } from 'lucide-react';
import { btnCls, inputCls } from '@/features/auth/AuthShell';
import { createCoupleInvite, getCurrentCouple, joinCouple, type CoupleInfo } from './coupleService';

export default function CoupleSetupPage({ couple, onConnected }: { couple: CoupleInfo | null; onConnected: (conversationId: string) => void }) {
  const [current, setCurrent] = useState<CoupleInfo | null>(couple);
  const [invite, setInvite] = useState<{ conversationId: string; inviteCode: string; expiresAt: string } | null>(null);
  const [code, setCode] = useState(() => new URLSearchParams(window.location.search).get('invite') ?? window.sessionStorage.getItem('onlyus.pendingInvite') ?? '');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [linkAction, setLinkAction] = useState<'copy' | 'share' | null>(null);

  const refresh = useCallback(async () => {
    try {
      const latest = await getCurrentCouple();
      setCurrent(latest);
      if (latest && latest.memberCount >= 2) onConnected(latest.conversationId);
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Could not refresh couple status.');
    }
  }, [onConnected]);

  useEffect(() => {
    const timer = window.setTimeout(() => { void refresh(); }, 0);
    return () => window.clearTimeout(timer);
  }, [refresh]);
  useEffect(() => {
    if (!current || current.memberCount >= 2) return;
    const timer = window.setInterval(() => { void refresh(); }, 5000);
    return () => window.clearInterval(timer);
  }, [current, refresh]);

  async function createInvite() {
    setBusy(true); setError(''); setMessage('');
    try {
      const created = await createCoupleInvite();
      setInvite(created);
      setCurrent({ conversationId: created.conversationId, memberCount: 1, status: 'pending', userId: '', partnerUserId: null });
      setMessage('Invite created. Share the code or link with your partner.');
    } catch (e) { setError(e instanceof Error ? e.message : 'Could not create an invite.'); }
    finally { setBusy(false); }
  }

  async function handleJoin(e: FormEvent) {
    e.preventDefault(); setBusy(true); setError(''); setMessage('');
    try {
      const id = await joinCouple(code);
      window.sessionStorage.removeItem('onlyus.pendingInvite');
      onConnected(id);
    }
    catch (e) { setError(e instanceof Error ? e.message : 'Could not join with that code.'); }
    finally { setBusy(false); }
  }

  const inviteLink = invite ? `${window.location.origin}${window.location.pathname}?invite=${encodeURIComponent(invite.inviteCode)}` : '';
  async function performInviteAction(action: 'copy' | 'share') {
    setLinkAction(action); setError(''); setMessage('');
    try {
      if (action === 'copy') {
        if (!navigator.clipboard?.writeText) throw new Error('Clipboard access is unavailable in this browser.');
        await navigator.clipboard.writeText(inviteLink);
        setMessage('Invite link copied.');
      } else {
        if (!navigator.share) throw new Error('Sharing is unavailable in this browser. You can copy the invite link instead.');
        await navigator.share({ title: 'Join my ONLYUS couple space', text: `Use invite code ${invite?.inviteCode} to join me.`, url: inviteLink });
        setMessage('Invite shared.');
      }
    } catch (e) {
      if (e instanceof Error && e.name === 'AbortError') return;
      setError(e instanceof Error ? e.message : 'Could not share the invite.');
    } finally { setLinkAction(null); }
  }

  if (current && current.memberCount >= 2) return null;

  return (
    <main className="min-h-full grid place-items-center px-5 py-8 bg-[radial-gradient(ellipse_at_top,#2a1050,#0b0614_60%)]">
      <section className="glass w-full max-w-sm rounded-3xl p-7 text-white space-y-5" aria-labelledby="couple-title">
        <header className="text-center"><div className="text-4xl" aria-hidden="true">❤️</div><h1 id="couple-title" className="mt-2 text-2xl font-semibold">Connect your couple</h1><p className="mt-1 text-sm text-white/60">Create a private space for two, or join your partner’s with their code.</p></header>
        {error && <p role="alert" className="p-3 rounded-xl bg-rose-500/20 border border-rose-500/30 text-sm text-rose-200">{error}</p>}
        {message && <p role="status" className="p-3 rounded-xl bg-emerald-500/20 border border-emerald-500/30 text-sm text-emerald-200">{message}</p>}
        {current && current.memberCount < 2 ? (
          <div className="space-y-3">
            <div className="rounded-2xl border border-white/10 bg-white/5 p-4 text-center"><p className="text-sm text-white/70">Waiting for your partner to join…</p>
              {invite ? <><p className="mt-3 font-mono text-2xl tracking-widest" aria-label={`Invite code ${invite.inviteCode}`}>{invite.inviteCode}</p>{invite.expiresAt && <p className="mt-1 text-xs text-white/50">Expires {new Date(invite.expiresAt).toLocaleString()}</p>}
                <div className="mt-4 grid grid-cols-2 gap-2"><button type="button" onClick={() => void performInviteAction('copy')} disabled={Boolean(linkAction)} className="rounded-xl border border-white/15 py-2 text-sm disabled:opacity-50"><Copy className="mr-1 inline h-4 w-4" />{linkAction === 'copy' ? 'Copying…' : 'Copy link'}</button><button type="button" onClick={() => void performInviteAction('share')} disabled={Boolean(linkAction)} className="rounded-xl border border-white/15 py-2 text-sm disabled:opacity-50"><Share2 className="mr-1 inline h-4 w-4" />{linkAction === 'share' ? 'Sharing…' : 'Share'}</button></div>
              </> : <button type="button" onClick={() => void createInvite()} disabled={busy} className={btnCls}>{busy ? 'Creating invite…' : 'Create invite'}</button>}
            </div>
            <button type="button" onClick={() => void refresh()} disabled={busy} className="w-full rounded-xl border border-white/10 py-2 text-sm text-white/70 disabled:opacity-50"><RefreshCw className="mr-1 inline h-4 w-4" />Refresh status</button>
            <button type="button" onClick={() => void createInvite()} disabled={busy} className="w-full text-sm text-white/60 underline disabled:opacity-50">{busy ? 'Creating…' : 'Issue a replacement invite'}</button>
          </div>
        ) : (
          <><button type="button" onClick={() => void createInvite()} disabled={busy} className={btnCls}>{busy ? 'Creating…' : 'Create Couple'}</button><div className="flex items-center gap-3 text-xs text-white/40"><span className="h-px flex-1 bg-white/10" />OR<span className="h-px flex-1 bg-white/10" /></div>
            <form onSubmit={handleJoin} className="space-y-3"><label htmlFor="invite-code" className="block text-sm text-white/70">Join with invite code</label><input id="invite-code" className={inputCls} autoComplete="off" placeholder="Enter invite code" value={code} onChange={e => setCode(e.target.value)} required /><button className={btnCls} disabled={busy || !code.trim()}>{busy ? 'Joining…' : 'Join with code'}</button></form></>
        )}
        <p className="text-center text-xs text-white/45">Status checks automatically while you wait.</p>
      </section>
    </main>
  );
}
