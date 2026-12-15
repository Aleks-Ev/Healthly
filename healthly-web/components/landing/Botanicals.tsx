// Декоративная графика лендинга: оливковые веточки (как в мобильном макете Figma).
// Чистый SVG — без картинок, чётко на любом экране.

interface BranchProps {
  className?: string;
  // Зеркально — для пары веточек
  flip?: boolean;
  leaves?: number;
  colors?: [string, string];
}

// Точка и направление на квадратичной кривой Безье (стебель)
function pointOnCurve(t: number, p0: [number, number], c: [number, number], p1: [number, number]) {
  const x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * c[0] + t ** 2 * p1[0];
  const y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * c[1] + t ** 2 * p1[1];
  const dx = 2 * (1 - t) * (c[0] - p0[0]) + 2 * t * (p1[0] - c[0]);
  const dy = 2 * (1 - t) * (c[1] - p0[1]) + 2 * t * (p1[1] - c[1]);
  return { x, y, angle: (Math.atan2(dy, dx) * 180) / Math.PI };
}

export function OliveBranch({ className = '', flip = false, leaves = 9, colors = ['#8c9d87', '#566b59'] }: BranchProps) {
  const p0: [number, number] = [20, 190];
  const c: [number, number] = [40, 90];
  const p1: [number, number] = [120, 14];

  const leafShapes = Array.from({ length: leaves }, (_, index) => {
    const t = 0.14 + (index / (leaves - 1)) * 0.82;
    const { x, y, angle } = pointOnCurve(t, p0, c, p1);
    const side = index % 2 === 0 ? 1 : -1;
    // Листья к верхушке мельче
    const scale = 1.15 - t * 0.45;
    return { x, y, rotate: angle + side * 48, scale, fill: colors[index % 3 === 0 ? 1 : 0], key: index };
  });

  return (
    <svg viewBox="0 0 140 200" className={className} style={flip ? { transform: 'scaleX(-1)' } : undefined} aria-hidden>
      <path d={`M${p0[0]} ${p0[1]} Q ${c[0]} ${c[1]} ${p1[0]} ${p1[1]}`} stroke="#5a6d5c" strokeWidth="2" fill="none" strokeLinecap="round" />
      {leafShapes.map(({ x, y, rotate, scale, fill, key }) => (
        <path
          key={key}
          d="M0 0 C 8 -9, 26 -9, 36 0 C 26 9, 8 9, 0 0 Z"
          fill={fill}
          transform={`translate(${x.toFixed(1)} ${y.toFixed(1)}) rotate(${rotate.toFixed(1)}) scale(${scale.toFixed(2)})`}
        />
      ))}
    </svg>
  );
}

// Пара веточек с «ягодками» — мобильный первый экран и финальный блок
export function BranchPair({ className = '' }: { className?: string }) {
  return (
    <div className={`relative flex items-end justify-center gap-6 ${className}`} aria-hidden>
      <OliveBranch className="h-36 w-auto -rotate-12" />
      <span className="absolute left-[38%] top-[62%] h-1.5 w-1.5 rounded-full bg-[#b39b7a]" />
      <span className="absolute left-[44%] top-[70%] h-1 w-1 rounded-full bg-[#b39b7a]" />
      <span className="absolute right-[30%] top-[38%] h-1.5 w-1.5 rounded-full bg-[#b39b7a]" />
      <OliveBranch className="h-36 w-auto rotate-12" flip colors={['#7f9279', '#4c604f']} />
    </div>
  );
}
