export function Badge({ variant = 'verified', className = '', children }) {
  return <span className={`badge badge--${variant} ${className}`.trim()}>{children}</span>;
}
