import { useInView } from '../../hooks/useInView';

export function Reveal({ children, className = '' }) {
  const [ref, inView] = useInView();
  return (
    <div ref={ref} className={`reveal ${inView ? 'is-visible' : ''} ${className}`.trim()}>
      {children}
    </div>
  );
}
