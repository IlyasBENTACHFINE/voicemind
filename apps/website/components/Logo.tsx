export function Logo({ size = 32 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 1024 1024" aria-hidden="true">
      <defs>
        <linearGradient id="vm-g" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stopColor="#635BFF" />
          <stop offset="1" stopColor="#8B5CF6" />
        </linearGradient>
      </defs>
      <rect width="1024" height="1024" rx="232" fill="url(#vm-g)" />
      <g fill="#fff">
        <rect x="322" y="402" width="88" height="220" rx="44" />
        <rect x="468" y="282" width="88" height="460" rx="44" />
        <rect x="614" y="362" width="88" height="300" rx="44" />
      </g>
      <circle cx="744" cy="282" r="54" fill="#22C7A9" />
    </svg>
  );
}
