'use client';

// Светлая / тёмная тема. Источник правды — класс .dark на <html>:
//   • до гидрации его ставит маленький скрипт THEME_INIT_SCRIPT в app/layout.tsx (без «вспышки» светлой темы);
//   • useTheme() читает его через useSyncExternalStore, toggleTheme() меняет и запоминает в localStorage.
// По умолчанию — светлая (как макеты Figma); тёмная включается кнопкой с луной (ThemeToggle).
// Цвета тёмной темы: app/dark-theme.css (генерируется scripts/generate-dark-theme.mjs) + переменные в globals.css.

import { useSyncExternalStore } from 'react';

export type Theme = 'light' | 'dark';
const STORAGE_KEY = 'healthly.theme';
const listeners = new Set<() => void>();

// Выполняется в <head> до отрисовки страницы
export const THEME_INIT_SCRIPT = `try{if(localStorage.getItem('${STORAGE_KEY}')==='dark'){document.documentElement.classList.add('dark')}}catch(e){}`;

function readTheme(): Theme {
  return document.documentElement.classList.contains('dark') ? 'dark' : 'light';
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  // Переключили в другой вкладке
  const onStorage = (event: StorageEvent) => {
    if (event.key === STORAGE_KEY) {
      applyTheme(event.newValue === 'dark' ? 'dark' : 'light', false);
    }
  };
  window.addEventListener('storage', onStorage);
  return () => {
    listeners.delete(listener);
    window.removeEventListener('storage', onStorage);
  };
}

function applyTheme(theme: Theme, persist = true) {
  document.documentElement.classList.toggle('dark', theme === 'dark');
  if (persist) {
    try {
      window.localStorage.setItem(STORAGE_KEY, theme);
    } catch {
      // Не сохранилось — тема всё равно переключится до перезагрузки
    }
  }
  listeners.forEach((listener) => listener());
}

export function useTheme(): { theme: Theme; toggleTheme: () => void } {
  const theme = useSyncExternalStore(subscribe, readTheme, () => 'light' as Theme);
  return { theme, toggleTheme: () => applyTheme(theme === 'dark' ? 'light' : 'dark') };
}
