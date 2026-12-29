import { useCallback, useEffect, useRef, useState } from 'react';
import { toFailure } from '../core/errors.js';
import { keep, recall } from '../core/kept.js';

const start = (name) => {
  const data = recall(name);
  return data === undefined ? { status: 'loading', data: null, failure: null } : { status: 'ready', data, failure: null };
};

/**
 * Loads something for a screen, drops late answers, and can try again.
 * With a `name`, coming back to the screen shows what it held before.
 */
export function useLoad(load, deps, name) {
  const [state, setState] = useState(() => start(name));
  const [round, setRound] = useState(0);
  const latest = useRef(load);
  latest.current = load;
  const asked = useRef(false);
  useEffect(() => {
    const remembered = asked.current ? undefined : recall(name);
    asked.current = false;
    if (remembered !== undefined) {
      setState({ status: 'ready', data: remembered, failure: null });
      return undefined;
    }
    const controller = new AbortController();
    setState((old) => ({ ...old, status: 'loading', data: name ? null : old.data, failure: null }));
    latest.current(controller.signal).then(
      (data) => { if (!controller.signal.aborted) { keep(name, data); setState({ status: 'ready', data, failure: null }); } },
      (error) => { if (!controller.signal.aborted) setState({ status: 'failed', data: null, failure: toFailure(error) }); },
    );
    return () => controller.abort();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [...deps, name, round]);
  const reload = useCallback(() => {
    asked.current = true;
    setRound((value) => value + 1);
  }, []);
  const setData = useCallback((change) => setState((old) => {
    const data = typeof change === 'function' ? change(old.data) : change;
    keep(name, data);
    return { ...old, data };
  }), [name]);
  return { ...state, reload, setData };
}
