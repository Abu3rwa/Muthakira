import { useCallback, useEffect, useRef, useState } from 'react';
import { toFailure } from '../core/errors.js';

/** Loads something for a screen, drops late answers, and can try again. */
export function useLoad(load, deps) {
  const [state, setState] = useState({ status: 'loading', data: null, failure: null });
  const [round, setRound] = useState(0);
  const latest = useRef(load);
  latest.current = load;
  useEffect(() => {
    const controller = new AbortController();
    setState((old) => ({ ...old, status: 'loading', failure: null }));
    latest.current(controller.signal).then(
      (data) => { if (!controller.signal.aborted) setState({ status: 'ready', data, failure: null }); },
      (error) => { if (!controller.signal.aborted) setState({ status: 'failed', data: null, failure: toFailure(error) }); },
    );
    return () => controller.abort();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [...deps, round]);
  const reload = useCallback(() => setRound((value) => value + 1), []);
  const setData = useCallback((change) => setState((old) => ({ ...old, data: typeof change === 'function' ? change(old.data) : change })), []);
  return { ...state, reload, setData };
}
