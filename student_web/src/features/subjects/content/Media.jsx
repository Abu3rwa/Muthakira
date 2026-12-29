import { useEffect, useRef, useState } from 'react';
import { useApp } from '../../../core/l10n.js';
import { ContentText, Icon, IconButton, Spinner } from '../../../ui/index.jsx';
import { fileText, openFile, useFile } from '../assets.js';
import { Rich } from './Rich.jsx';
import { hasWords, maps, textOf, words } from './text.js';

const clock = (seconds) => `${Math.floor(seconds / 60)}:${String(Math.floor(seconds % 60)).padStart(2, '0')}`;
const Label = ({ children }) => <h4 className="t-label-small muted strong figure-label">{children}</h4>;

/** Subtitles as the browser's own format writes them. */
export function readCaptions(source) {
  const time = '(?:(\\d+):)?(\\d{1,2}):(\\d{2})[.,](\\d{3})';
  const seconds = ([h, m, s, ms]) => Number(h ?? 0) * 3600 + Number(m) * 60 + Number(s) + Number(ms) / 1000;
  return String(source).replace(/\r\n?/g, '\n').split(/\n\s*\n/).flatMap((block) => {
    const lines = block.split('\n');
    const at = lines.findIndex((line) => line.includes('-->'));
    const match = at >= 0 && new RegExp(`^\\s*${time}\\s*-->\\s*${time}`).exec(lines[at]);
    const text = match && lines.slice(at + 1).join(' ').replace(/<[^>]*>/g, '').trim();
    return text ? [{ from: seconds(match.slice(1, 5)), to: seconds(match.slice(5, 9)), text }] : [];
  });
}

/** Loads the file only when the student asks to hear or see it. */
function useMedia(id) {
  const player = useRef(null);
  const [state, setState] = useState({ url: null, loading: false, failed: false, playing: false, at: 0, length: 0 });
  const patch = (next) => setState((old) => ({ ...old, ...next }));
  useEffect(() => { if (state.url) player.current?.play()?.catch(() => patch({ playing: false })); }, [state.url]);
  const toggle = async () => {
    if (state.url) { if (player.current.paused) player.current.play()?.catch(() => patch({ failed: true })); else player.current.pause(); return; }
    patch({ loading: true, failed: false });
    try { patch({ url: await openFile(id), loading: false }); } catch { patch({ loading: false, failed: true }); }
  };
  const seek = (to) => { if (player.current) player.current.currentTime = to; };
  const events = {
    ref: player, src: state.url ?? undefined, preload: 'metadata',
    onPlay: () => patch({ playing: true }), onPause: () => patch({ playing: false }), onError: () => state.url && patch({ failed: true, playing: false }),
    onTimeUpdate: (event) => patch({ at: event.currentTarget.currentTime }), onLoadedMetadata: (event) => patch({ length: Number.isFinite(event.currentTarget.duration) ? event.currentTarget.duration : 0 }),
  };
  return { ...state, toggle, seek, events };
}

const Cues = ({ cues, media }) => cues.map((cue, at) => (
  <button key={at} type="button" className="cue t-body-small muted" disabled={!media.url} aria-current={media.playing && media.at >= cue.from && media.at < cue.to ? 'true' : undefined} onClick={() => media.seek(cue.from)}><strong dir="ltr">{clock(cue.from)}</strong><span dir="auto">{cue.text}</span></button>
));

function Frame({ icon, kind, data, children, extra }) {
  const { t } = useApp();
  return (
    <section className="block-panel figure-panel">
      <p className="block-label t-label-small"><Icon name={icon} size={18} /><span>{t(kind)}</span></p>
      {hasWords(data.title) && <ContentText as="p" className="t-title-small">{textOf(data.title)}</ContentText>}
      {children}
      {hasWords(data.transcript) && <><Label>{t('blockMediaTranscript')}</Label><Rich value={data.transcript} className="t-body-small muted" /></>}
      {extra}
      {words(data.attribution).length > 0 && <p className="t-body-small muted">{t('blockMediaAttribution', { attribution: data.attribution })}</p>}
    </section>
  );
}
const Unheard = () => { const { t } = useApp(); return <p className="t-body-small muted" role="status">{t('blockMediaOfflineHint')}</p>; };

export function AudioBlock({ data }) {
  const { t } = useApp();
  const media = useMedia(data.asset_id);
  const length = media.length || (data.duration_ms ?? 0) / 1000;
  const cues = maps(data.cues).map((cue) => ({ from: (cue.start_ms ?? 0) / 1000, to: (cue.end_ms ?? 0) / 1000, text: textOf(cue.text).trim() })).filter((cue) => cue.text);
  return (
    <Frame icon="graphic_eq_rounded" kind="blockAudioTitle" data={data} extra={cues.length > 0 && <><Label>{t('blockMediaCues')}</Label><Cues cues={cues} media={media} /></>}>
      <div className="row audio">
        <IconButton tonal icon={media.playing ? 'pause_rounded' : 'play_arrow_rounded'} label={t(media.playing ? 'blockMediaPause' : 'blockMediaPlay')} disabled={!data.asset_id || media.loading} onClick={media.toggle} />
        <input type="range" className="grow" dir="ltr" min="0" max={length || 1} step="0.1" value={Math.min(media.at, length || 1)} disabled={!media.url} aria-label={textOf(data.title) || t('blockAudioTitle')} aria-valuetext={clock(media.at)} onChange={(event) => media.seek(Number(event.target.value))} />
        <span className="t-body-small muted" dir="ltr">{clock(media.at)} / {clock(length)}</span>
        {media.loading && <Spinner />}
      </div>
      {media.url && <audio {...media.events} />}
      {(media.failed || !data.asset_id) && <Unheard />}
    </Frame>
  );
}

export function VideoBlock({ data }) {
  const { t } = useApp();
  const media = useMedia(data.asset_id);
  const poster = useFile(data.poster_asset_id);
  const [captions, setCaptions] = useState(null);
  useEffect(() => {
    if (!media.url || !data.captions_asset_id) return;
    fileText(data.captions_asset_id).then((text) => setCaptions(readCaptions(text)), () => setCaptions([]));
  }, [media.url, data.captions_asset_id]);
  const now = captions?.find((cue) => media.at >= cue.from && media.at < cue.to);
  return (
    <Frame icon="ondemand_video_outlined" kind="blockVideoTitle" data={data} extra={data.captions_asset_id && <><Label>{t('blockMediaCaptions')}</Label>{captions?.length ? <Cues cues={captions} media={media} /> : captions && <p className="t-body-small muted">{t('blockMediaCaptionsMissing')}</p>}</>}>
      {media.url ? <video {...media.events} controls playsInline poster={poster.url ?? undefined} aria-label={textOf(data.title) || t('blockVideoTitle')} /> : (
        <button type="button" className="video-cover" aria-label={t('blockMediaPlay')} disabled={!data.asset_id || media.loading} onClick={media.toggle} style={poster.url ? { backgroundImage: `url("${poster.url}")` } : undefined}><span>{media.loading ? <Spinner /> : <Icon name="play_arrow_rounded" />}</span></button>
      )}
      {now && <p className="t-title-small center" dir="auto">{now.text}</p>}
      {(media.failed || !data.asset_id) && <Unheard />}
    </Frame>
  );
}
