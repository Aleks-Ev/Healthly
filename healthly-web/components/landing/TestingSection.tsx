'use client';

// Секция «A little insight. A world of possibility.» (Figma): фото врача в «арке» слева,
// справа — список направлений анализов и кнопка.

import Image from 'next/image';
import Link from 'next/link';
import { ArrowUpRight, FlaskConical } from 'lucide-react';
import { useI18n } from '@/lib/i18n';
import type { SectionProps } from './theme';

export default function TestingSection({ theme }: SectionProps) {
  const { t } = useI18n();
  const s = t.testing;

  return (
    <section id="testing" className="mx-auto max-w-7xl px-4 py-16 sm:px-8 sm:py-24 lg:px-12">
      <div className="grid grid-cols-1 items-center gap-10 lg:grid-cols-12 lg:gap-16">

        <div className="lg:col-span-5">
          <div className="relative mx-auto aspect-[5/4] w-full max-w-md overflow-hidden rounded-[28px] rounded-t-[90px] shadow-[0_30px_60px_-34px_rgba(42,48,43,0.45)] lg:aspect-[16/15] lg:max-w-none lg:rounded-t-[120px]">
            {/* Фото: врач показывает пациенту снимки на планшете (public/landing) */}
            <Image
              src="/landing/insight-doctor.webp"
              alt={s.photoAlt}
              fill
              sizes="(min-width: 1024px) 40vw, 448px"
              className="object-cover object-[70%_center]"
            />
            <div className="absolute inset-x-4 bottom-4 flex items-center gap-3 rounded-2xl border border-white/60 bg-white/55 px-4 py-3 backdrop-blur-md sm:inset-x-6 sm:bottom-6">
              <FlaskConical className="h-4 w-4 shrink-0" style={{ color: theme.accentGreen }} />
              <div className="min-w-0">
                <div className="text-xs font-medium" style={{ color: theme.textPrimary }}>{s.badgeTitle}</div>
                <div className="text-[11px]" style={{ color: theme.textSecondary }}>{s.badgeText}</div>
              </div>
            </div>
          </div>
        </div>

        <div className="lg:col-span-7">
          <div className="text-[11px] font-semibold uppercase tracking-[0.18em]" style={{ color: theme.textSecondary }}>{s.eyebrow}</div>
          <h2 className="mt-4 font-serif-aesthetic text-[40px] leading-[1.05] sm:text-6xl" style={{ color: theme.textPrimary }}>
            {s.titleLine1}
            <br />
            {s.titleLine2}
          </h2>
          <p className="mt-6 max-w-xl text-base leading-relaxed" style={{ color: theme.textSecondary }}>{s.text}</p>

          <ul className="mt-8 border-t" style={{ borderColor: theme.borderLight }}>
            {s.categories.map(({ name, description }) => (
              <li key={name} className="flex flex-wrap items-center justify-between gap-x-4 gap-y-1 border-b py-4 text-sm" style={{ borderColor: theme.borderLight }}>
                <span className="font-medium" style={{ color: theme.textPrimary }}>{name}</span>
                <span className="text-xs" style={{ color: theme.textSecondary }}>{description}</span>
              </li>
            ))}
          </ul>

          <div className="mt-8 flex flex-col items-start gap-4 sm:flex-row sm:items-center">
            <Link
              href="/register"
              className="inline-flex items-center gap-2 rounded-full px-6 py-3.5 text-sm font-medium text-white shadow-[0_8px_20px_-10px_rgba(95,107,87,0.9)] transition hover:brightness-95 active:scale-[0.98]"
              style={{ backgroundColor: theme.accentGreen }}
            >
              {s.cta}
              <ArrowUpRight className="h-4 w-4" />
            </Link>
            <span className="text-xs" style={{ color: theme.textSecondary }}>{s.note}</span>
          </div>
        </div>

      </div>
    </section>
  );
}
