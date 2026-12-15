'use client';

// Кнопка «луна / солнце»: переключает светлую и тёмную тему (lib/theme.ts)
import { Moon, Sun } from 'lucide-react';
import { useTheme } from '@/lib/theme';
import { useI18n } from '@/lib/i18n';

export default function ThemeToggle({ className = '' }: { className?: string }) {
  const { theme, toggleTheme } = useTheme();
  const { t } = useI18n();
  const isDark = theme === 'dark';
  const label = isDark ? t.theme.toLight : t.theme.toDark;

  return (
    <button
      type="button"
      onClick={toggleTheme}
      aria-label={label}
      title={label}
      data-testid="theme-toggle"
      className={`inline-flex h-8 w-8 items-center justify-center rounded-full border border-[#e3e6dd] bg-white/70 text-[#6c736c] transition hover:text-[#2a302b] ${className}`}
    >
      {isDark ? <Sun className="h-4 w-4" /> : <Moon className="h-4 w-4" />}
    </button>
  );
}
