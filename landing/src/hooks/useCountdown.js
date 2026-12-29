import { useCallback, useEffect, useState } from 'react';

export function useCountdown(initialSeconds, running = true) {
  const [remaining, setRemaining] = useState(initialSeconds);

  useEffect(() => {
    setRemaining(initialSeconds);
  }, [initialSeconds]);

  useEffect(() => {
    if (!running) return undefined;
    const id = window.setInterval(() => {
      if (document.hidden) return;
      setRemaining((value) => (value > 0 ? value - 1 : 0));
    }, 1000);
    return () => window.clearInterval(id);
  }, [running]);

  const reset = useCallback(() => setRemaining(initialSeconds), [initialSeconds]);

  return { remaining, reset };
}
