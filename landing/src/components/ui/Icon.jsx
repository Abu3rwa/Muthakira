const icons = {
  star: (
    <>
      <path d="M12 2l2.2 7.8L22 12l-7.8 2.2L12 22l-2.2-7.8L2 12l7.8-2.2z" fill="currentColor" stroke="none" />
      <path
        d="M12 5l1.5 5.5L19 12l-5.5 1.5L12 19l-1.5-5.5L5 12l5.5-1.5z"
        fill="currentColor"
        stroke="none"
        opacity="0.5"
        transform="rotate(45 12 12)"
      />
    </>
  ),
  exam: (
    <>
      <path d="M7 3.5h7l4 4V20a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V4.5a1 1 0 0 1 1-1z" />
      <path d="M14 3.5v4h4" />
      <path d="M9.5 12h5M9.5 15.5h5" />
    </>
  ),
  key: (
    <>
      <circle cx="8" cy="8" r="3.6" />
      <path d="M10.6 10.6 20 20M16.5 16.5l1.8-1.8M18.5 18.5l1.8-1.8" />
    </>
  ),
  practice: (
    <>
      <path d="M4.5 19.5 9 18.5 18.5 9a2.1 2.1 0 0 0-3-3L6 15.5z" />
      <path d="M14 7.5l2.5 2.5M4.5 19.5 6 15.5" />
    </>
  ),
  mock: (
    <>
      <circle cx="12" cy="12" r="8.5" />
      <path d="M12 7.5V12l3 2" />
    </>
  ),
  adaptive: <path d="M5 19v-3M10 19v-7M15 19v-11M20 19V5" />,
  ai: (
    <>
      <path d="M12 3.5l1.6 4.3 4.4 1.2-4.4 1.2L12 14.5l-1.6-4.3L6 9l4.4-1.2z" />
      <path d="M18.5 15l.8 2.2 2.2.8-2.2.8-.8 2.2-.8-2.2-2.2-.8 2.2-.8z" />
    </>
  ),
  teacher: (
    <>
      <circle cx="9" cy="8" r="2.8" />
      <path d="M4 19.5c0-2.8 2.2-4.5 5-4.5s5 1.7 5 4.5" />
      <path d="M16 5h4v6.5h-4zM16.8 8.2h2.4" />
    </>
  ),
  library: (
    <>
      <path d="M5 4.5h3.5V20H5zM10 4.5h3.5V20H10z" />
      <path d="M15.2 5.6l3.2-.9 3.4 13.6-3.2.9z" />
    </>
  ),
  cards: (
    <>
      <rect x="3.5" y="7" width="12" height="13" rx="2" />
      <path d="M8 7V5.5a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-1.5" />
    </>
  ),
  tutor: (
    <>
      <path d="M4 5.5h16v10.5H9.5L4.5 20z" />
      <path d="M10 8.7a2 2 0 1 1 3.1 1.7c-.7.4-1.1.8-1.1 1.4M12 13.8h.01" />
    </>
  ),
  notes: (
    <>
      <path d="M5 4.5h14v15H5z" />
      <path d="M8 8.5h8M8 12h8M8 15.5h5" />
    </>
  ),
  activity: (
    <>
      <path d="M3.5 6.5l5.5-2 6 2 5.5-2v13l-5.5 2-6-2-5.5 2z" />
      <path d="M9 4.5v13M15 6.5v13" />
    </>
  ),
  topics: (
    <>
      <path d="M12 3.5a8.5 8.5 0 1 0 8.5 8.5H12z" />
      <path d="M12 3.5V12h8.5A8.5 8.5 0 0 0 12 3.5z" fill="currentColor" fillOpacity="0.15" />
    </>
  ),
  offline: (
    <>
      <path d="M7 17.5a4 4 0 0 1-.4-7.98A5 5 0 0 1 16 9a3.5 3.5 0 0 1 1 6.9" />
      <path d="M4 4l16 16" />
    </>
  ),
  language: (
    <>
      <circle cx="12" cy="12" r="8.5" />
      <path d="M3.5 12h17" />
      <path d="M12 3.5c2.4 2.3 3.6 5.2 3.6 8.5s-1.2 6.2-3.6 8.5c-2.4-2.3-3.6-5.2-3.6-8.5S9.6 5.8 12 3.5z" />
    </>
  ),
  wallet: (
    <>
      <rect x="3.5" y="6" width="17" height="13" rx="2.5" />
      <path d="M3.5 10.5h17" />
      <circle cx="16.5" cy="15" r="1.2" />
    </>
  ),
  shield: (
    <>
      <path d="M12 3.5l7 2.5v6c0 4-3 7-7 8.5-4-1.5-7-4.5-7-8.5v-6z" />
      <path d="M9 12l2 2 4-4" />
    </>
  ),
  alert: (
    <>
      <path d="M12 4 21 19.5H3z" />
      <path d="M12 10v4M12 17h.01" />
    </>
  ),
  download: (
    <>
      <path d="M12 4v10M12 14l4-4M12 14l-4-4" />
      <path d="M5 19.5h14" />
    </>
  ),
  check: <path d="M5 12.5l4.2 4L19 7" />,
  moon: <path d="M20 14.8A8.3 8.3 0 0 1 9.2 4a8.3 8.3 0 1 0 10.8 10.8z" />,
  sun: (
    <>
      <circle cx="12" cy="12" r="4" />
      <path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6l1.4 1.4M17 17l1.4 1.4M18.4 5.6 17 7M7 17l-1.4 1.4" />
    </>
  ),
  menu: <path d="M4 7h16M4 12h16M4 17h16" />,
  close: <path d="M6 6l12 12M18 6L6 18" />,
  search: (
    <>
      <circle cx="10.5" cy="10.5" r="6.5" />
      <path d="M15.5 15.5 21 21" />
    </>
  ),
  globe: (
    <>
      <circle cx="12" cy="12" r="8.5" />
      <path d="M3.5 12h17" />
      <path d="M12 3.5c2.4 2.3 3.6 5.2 3.6 8.5s-1.2 6.2-3.6 8.5c-2.4-2.3-3.6-5.2-3.6-8.5S9.6 5.8 12 3.5z" />
    </>
  ),
  flask: (
    <>
      <path d="M9.5 3.5h5" />
      <path d="M10.5 3.5v5.2L6 17.4a1.8 1.8 0 0 0 1.6 2.6h8.8a1.8 1.8 0 0 0 1.6-2.6l-4.5-8.7V3.5" />
      <path d="M8 14.5h8" />
    </>
  ),
  chevron: <path d="M6 9.5l6 6 6-6" />,
  whatsapp: (
    <>
      <path d="M20 11.8a8 8 0 0 1-11.9 7L4 20l1.3-4A8 8 0 1 1 20 11.8z" />
      <path d="M9.2 8.8c.3 2.5 2.3 4.4 4.8 4.7l1-1.6-2-1-.9.6c-.8-.2-1.4-.8-1.7-1.6l.7-.8-1-2z" />
    </>
  ),
  mail: (
    <>
      <rect x="3.5" y="5.5" width="17" height="13" rx="2" />
      <path d="M4.5 7l7.5 6 7.5-6" />
    </>
  ),
  qr: (
    <>
      <path d="M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4z" />
      <path d="M14 14h2v2h-2zM18 14h2v2h-2zM14 18h2v2h-2zM18 18h2v2h-2z" />
    </>
  ),
  replay: (
    <>
      <path d="M4.5 5.5v5h5" />
      <path d="M4.9 10.4a7.6 7.6 0 1 1 1.9 7.7" />
    </>
  ),
  arrow: <path d="M19 12H5M10 7l-5 5 5 5" />,
};

export function Icon({ name, size = 20, className = '', ...rest }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.7"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
      className={className}
      {...rest}
    >
      {icons[name] ?? icons.star}
    </svg>
  );
}
