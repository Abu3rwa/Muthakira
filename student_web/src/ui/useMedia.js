import { useCallback, useSyncExternalStore } from 'react';

/** Follows a media query, such as a wide screen or a dark system theme. */
export function useMedia(query) {
  const subscribe = useCallback((listener) => {
    const media = window.matchMedia?.(query);
    media?.addEventListener?.('change', listener);
    return () => media?.removeEventListener?.('change', listener);
  }, [query]);
  return useSyncExternalStore(subscribe, () => Boolean(window.matchMedia?.(query)?.matches), () => false);
}
