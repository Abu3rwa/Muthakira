/// Development-only page for proving that a pasted HTML activity stays inside
/// its frame. It is served by the Vite dev server at /activity-spike.html and
/// is not an input to `vite build`, so it cannot ship.
///
/// The probe log below listens for messages from the page so a tester can read
/// what the document was and was not allowed to do. That listener exists only
/// here: ActivityFrame itself adds no channel, and the real host in a later
/// phase must check the message source before trusting anything.
import { useEffect, useState } from 'react';
import { createRoot } from 'react-dom/client';
import ActivityFrame from '../components/ActivityFrame.jsx';
import probeHtml from './fixtures/isolation-probe.html?raw';
import busyHtml from './fixtures/busy.html?raw';
import selfNavigateHtml from './fixtures/self-navigate.html?raw';

const FIXTURES = [
  { id: 'probe', label: 'Isolation probe', html: probeHtml },
  { id: 'busy', label: 'Busy document', html: busyHtml },
  { id: 'escape', label: 'Self-navigating document', html: selfNavigateHtml },
];

const WIDTHS = [
  { label: '320', value: 320 },
  { label: '360', value: 360 },
  { label: '390', value: 390 },
  { label: '430', value: 430 },
  { label: 'full', value: 0 },
];

function Spike() {
  const [html, setHtml] = useState(FIXTURES[0].html);
  const [width, setWidth] = useState(390);
  const [direction, setDirection] = useState('ltr');
  const [log, setLog] = useState([]);
  const [blocked, setBlocked] = useState(0);
  const [ticks, setTicks] = useState(0);

  useEffect(() => {
    const onMessage = (event) => {
      const data = event.data;
      if (!data || typeof data !== 'object' || data.type !== 'probe') return;
      const entry = {
        name: String(data.name ?? '').slice(0, 120),
        detail: String(data.detail ?? '').slice(0, 160),
        outcome: data.outcome === 'blocked' ? 'blocked' : 'works',
      };
      setLog((current) => [...current.slice(-80), entry]);
    };
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, []);

  const frameStyle = {
    width: width === 0 ? '100%' : `${width}px`,
    height: '620px',
    border: '1px solid #8894a3',
    margin: '12px 0',
  };

  return (
    <main style={{ fontFamily: 'system-ui, sans-serif', margin: '16px', maxWidth: '1100px' }}>
      <h1 style={{ fontSize: '20px' }}>Activity isolation spike (development only)</h1>
      <p style={{ fontSize: '14px' }}>
        Loads a document into the same isolated frame the editor will use. The host stays usable even
        when the document is stuck, and every attempt to leave the frame is stopped.
      </p>

      <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px', marginBottom: '8px' }}>
        {FIXTURES.map((fixture) => (
          <button
            key={fixture.id}
            type="button"
            onClick={() => {
              setLog([]);
              setHtml(fixture.html);
            }}
          >
            {fixture.label}
          </button>
        ))}
        <button type="button" onClick={() => setHtml('')}>
          Clear
        </button>
      </div>

      <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px', marginBottom: '8px' }}>
        {WIDTHS.map((option) => (
          <button
            key={option.label}
            type="button"
            onClick={() => setWidth(option.value)}
            aria-pressed={width === option.value}
          >
            {option.label}
          </button>
        ))}
        <button type="button" onClick={() => setDirection(direction === 'ltr' ? 'rtl' : 'ltr')}>
          direction: {direction}
        </button>
        <button type="button" onClick={() => setTicks((value) => value + 1)}>
          host still responsive: {ticks}
        </button>
      </div>

      <label htmlFor="paste" style={{ display: 'block', fontSize: '14px' }}>
        Paste a complete HTML document
      </label>
      <textarea
        id="paste"
        value={html}
        onChange={(event) => setHtml(event.target.value)}
        rows={6}
        style={{ width: '100%', fontFamily: 'ui-monospace, monospace', fontSize: '12px' }}
      />

      <div style={frameStyle} dir={direction}>
        <ActivityFrame
          html={html}
          title="Spike preview"
          onBlocked={() => setBlocked((value) => value + 1)}
        />
      </div>

      <p style={{ fontSize: '14px' }}>
        Frame escapes stopped: <strong>{blocked}</strong>
      </p>

      <h2 style={{ fontSize: '16px' }}>Probe log</h2>
      <ul style={{ fontSize: '13px', paddingInlineStart: '18px' }}>
        {log.map((entry, index) => (
          <li
            key={`${entry.name}-${index}`}
            style={{ color: entry.outcome === 'blocked' ? '#a1231b' : '#0b6b3a' }}
          >
            {entry.outcome === 'blocked' ? 'BLOCKED' : 'WORKS'} — {entry.name}
            {entry.detail ? ` (${entry.detail})` : ''}
          </li>
        ))}
      </ul>
    </main>
  );
}

createRoot(document.getElementById('root')).render(<Spike />);
