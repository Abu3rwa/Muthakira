import { useMemo, useRef, useState } from 'react';
import {
  ACTIVITY_ALLOW,
  ACTIVITY_BLOCKED_DOCUMENT,
  ACTIVITY_SANDBOX,
  isActivityHtmlTooLarge,
  isUnexpectedFrameLoad,
  prepareActivityHtml,
} from '../lib/activityHtml.js';

/// A cheap identity for the document, used to remount the frame when the
/// author pastes different HTML. Comparing a multi-megabyte string on every
/// render would be wasteful, and a hash keeps the remount deterministic.
function hashOf(text) {
  let hash = 0x811c9dc5;
  for (let index = 0; index < text.length; index += 1) {
    hash ^= text.charCodeAt(index);
    hash = Math.imul(hash, 0x01000193);
  }
  return `${text.length}:${(hash >>> 0).toString(16)}`;
}

/// Plays one pasted HTML activity inside an isolated frame.
///
/// The document is treated as untrusted: it runs in an opaque origin with no
/// network, no forms, no popups and no access to the dashboard. The host never
/// reads from the frame and adds no message channel — a page has no way to
/// reach the application at all in this phase.
export default function ActivityFrame({ html, title, onBlocked }) {
  const [blockedIdentity, setBlockedIdentity] = useState(null);
  const loads = useRef({ identity: null, count: 0 });
  const tooLarge = isActivityHtmlTooLarge(html);
  const prepared = useMemo(() => prepareActivityHtml(html), [html]);
  const identity = useMemo(() => hashOf(prepared.html), [prepared.html]);
  const blocked = blockedIdentity === identity;

  if (tooLarge) {
    return <p className="activity-frame__notice">This activity is too large to preview.</p>;
  }
  if (!prepared.html) {
    return <p className="activity-frame__notice">Paste an HTML document to preview it.</p>;
  }

  const handleLoad = (event) => {
    if (loads.current.identity !== identity) {
      loads.current = { identity, count: 0 };
    }
    loads.current.count += 1;
    if (blocked || !isUnexpectedFrameLoad(loads.current.count)) return;
    // The frame navigated itself away from the document we supplied. Replace
    // what it shows with a script-free page and report once, so the escape
    // cannot repeat.
    setBlockedIdentity(identity);
    event.currentTarget.srcdoc = ACTIVITY_BLOCKED_DOCUMENT;
    if (onBlocked) onBlocked();
  };

  return (
    <iframe
      key={identity}
      className="activity-frame"
      title={title || 'Activity preview'}
      sandbox={ACTIVITY_SANDBOX}
      allow={ACTIVITY_ALLOW}
      referrerPolicy="no-referrer"
      srcDoc={blocked ? ACTIVITY_BLOCKED_DOCUMENT : prepared.html}
      onLoad={handleLoad}
      // An iframe without a size falls back to 300x150, which hides most of an
      // activity. The host owns the box; the document only fills it.
      style={{ display: 'block', width: '100%', height: '100%', border: 0 }}
    />
  );
}
