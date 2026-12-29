import { useEffect, useMemo, useRef, useState } from 'react';
import { Button } from '../components/ui/Button';
import { Icon } from '../components/ui/Icon';
import { activityRequest } from './api.js';
import { FRAME_SANDBOX, isPlayerMessage, preparePlayerHtml } from './frame.js';

const ARABIC_DIGITS = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
const clock = (seconds) => `${String(Math.floor(seconds / 60)).padStart(2, '0')}:${String(seconds % 60).padStart(2, '0')}`
  .replace(/\d/g, (digit) => ARABIC_DIGITS[Number(digit)]);

export function ActivityPlayer({ activity, session, token, onEnd }) {
  const frame = useRef(null);
  const ended = useRef(false);
  const ready = useRef(false);
  const activating = useRef(false);
  const loads = useRef(0);
  const [nonce] = useState(() => crypto.randomUUID());
  const [active, setActive] = useState(false);
  const [remaining, setRemaining] = useState(() => Math.max(0, Math.ceil((Date.parse(session.trial.expires_at) - Date.now()) / 1000)));
  const endRef = useRef(null);
  const prepared = useMemo(() => {
    try {
      return preparePlayerHtml(session.html, nonce, activity.language);
    } catch {
      return null;
    }
  }, [session.html, nonce, activity.language]);

  useEffect(() => {
    const previous = document.title;
    document.title = `${activity.title} | باكر`;
    return () => { document.title = previous; };
  }, [activity.title]);

  useEffect(() => {
    let disposed = false;
    let checking = false;
    const body = { play_id: session.trial.play_id };
    const end = (reason, close = true) => {
      if (ended.current || disposed) return;
      ended.current = true;
      if (frame.current) frame.current.srcdoc = '';
      onEnd(reason);
      if (close) void activityRequest('/trial/complete', { token, body, keepalive: true }).catch(() => {});
    };
    endRef.current = end;
    if (!prepared) {
      end('invalid');
      return undefined;
    }
    const onMessage = async (event) => {
      if (ended.current || !isPlayerMessage(event, frame.current?.contentWindow, nonce)) return;
      if (event.data.type === 'complete') {
        end('complete');
        return;
      }
      if (ready.current || activating.current) return;
      activating.current = true;
      try {
        await activityRequest('/trial/ready', { token, body });
        if (!disposed && !ended.current) {
          ready.current = true;
          setActive(true);
        }
      } catch {
        end('connection');
      } finally {
        activating.current = false;
      }
    };
    const check = async () => {
      if (checking || ended.current || disposed) return;
      checking = true;
      try {
        const result = await activityRequest('/trial', { token });
        if (disposed || ended.current) return;
        const trial = result.trial;
        if (!trial || trial.play_id !== body.play_id || !['loading', 'active'].includes(trial.status)) end('expired', false);
      } catch (error) {
        end(error.code === 'WEB_ACTIVITIES_DISABLED' ? 'disabled' : 'connection');
      } finally {
        checking = false;
      }
    };
    const checkVisible = () => { if (!document.hidden) void check(); };
    const leave = () => end('left');
    const expiry = Date.parse(session.trial.expires_at);
    const tick = () => {
      const seconds = Math.max(0, Math.ceil((expiry - Date.now()) / 1000));
      setRemaining(seconds);
      if (!Number.isFinite(seconds) || seconds === 0) end('expired');
    };
    tick();
    const clockTimer = setInterval(tick, 1000);
    const statusTimer = setInterval(check, 30000);
    const loadingTimer = setTimeout(() => { if (!ready.current) end('load'); }, 25000);
    window.addEventListener('message', onMessage);
    frame.current?.contentWindow?.postMessage({ channel: 'bakir-web-host-ready', nonce }, '*');
    window.addEventListener('pagehide', leave);
    document.addEventListener('visibilitychange', checkVisible);
    window.addEventListener('online', checkVisible);
    return () => {
      disposed = true;
      clearInterval(clockTimer);
      clearInterval(statusTimer);
      clearTimeout(loadingTimer);
      window.removeEventListener('message', onMessage);
      window.removeEventListener('pagehide', leave);
      document.removeEventListener('visibilitychange', checkVisible);
      window.removeEventListener('online', checkVisible);
    };
  }, [nonce, onEnd, prepared, session.trial, token]);

  const onLoad = () => {
    loads.current += 1;
    if (loads.current > 1 && !ended.current) endRef.current?.('navigation');
    else frame.current?.contentWindow?.postMessage({ channel: 'bakir-web-host-ready', nonce }, '*');
  };

  return (
    <section className="focus-player" aria-label="تجربة النشاط">
      <header className="focus-bar">
        <div className="focus-bar__brand">
          <img src="/logo.png" alt="" width="32" height="32" />
          <span className="focus-bar__names">
            <span className="focus-bar__app">باكر</span>
            <strong dir="auto">{activity.title}</strong>
          </span>
        </div>
        <div className="focus-bar__actions">
          <span
            className={`focus-timer${remaining > 0 && remaining <= 300 ? ' is-low' : ''}`}
            role="timer"
            aria-label={`الوقت المتبقي ${clock(remaining)}`}
          >
            <Icon name="mock" size={15} />
            {clock(remaining)}
          </span>
          <Button variant="ghost" size="sm" onClick={() => endRef.current?.('complete')}>
            <Icon name="close" size={16} /> إنهاء التجربة
          </Button>
        </div>
      </header>
      <div className="focus-frame">
        {prepared && <iframe ref={frame} title={activity.title} srcDoc={prepared} sandbox={FRAME_SANDBOX}
          allow="geolocation 'none'; camera 'none'; microphone 'none'; payment 'none'; clipboard-read 'none'; clipboard-write 'none'"
          referrerPolicy="no-referrer" onLoad={onLoad} />}
        {!active && <div className="focus-loading" role="status"><span className="web-spinner" />جارٍ تجهيز تجربتك…</div>}
      </div>
    </section>
  );
}
