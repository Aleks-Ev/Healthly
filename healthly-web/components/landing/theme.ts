// Палитра лендинга (сверена с макетами Figma). Её можно менять «вживую» через ThemeCustomizer,
// поэтому секции получают theme пропсом.

export const DEFAULT_THEME = {
  bgPrimary: '#f7f7f2',      // тёплый кремовый фон страницы
  bgCard: '#ffffff',         // белые карточки и кнопки «второго плана»
  bgSecondary: '#eef0e9',    // приглушённый шалфей (секция философии)
  bgMint: '#e4ece5',         // светло-мятный фон секции с карточками и финального блока
  bgPanel: '#f1f4ef',        // карточка-виджет на мятном фоне
  bgDark: '#465a4a',         // глубокий зелёный: главная кнопка на телефоне, акцентный столбец
  textPrimary: '#2a302b',    // почти чёрный зелёный
  textSecondary: '#6c736c',  // приглушённый текст
  textMuted: '#9aa19a',      // подписи осей и мелкие метки
  accentGreen: '#737f69',    // оливковая кнопка
  accentGreenHover: '#5f6b57',
  accentSoft: '#b9c4b5',     // столбцы и полосы второго плана
  accentMint: '#dce7d8',     // фон бейджей «Within range»
  accentMintText: '#3d5340', // текст на мятном бейдже
  borderLight: '#e3e6dd',    // тонкие границы
};

export type LandingTheme = typeof DEFAULT_THEME;

// Тёмная палитра лендинга (кнопка с луной): тот же шалфей, глубокий зелёно-графитовый фон
export const DARK_THEME: LandingTheme = {
  bgPrimary: '#141815',
  bgCard: '#1e231f',
  bgSecondary: '#1b211c',
  bgMint: '#182019',
  bgPanel: '#222a23',
  bgDark: '#5d7661',
  textPrimary: '#e4e8e2',
  textSecondary: '#a9b1a9',
  textMuted: '#7d867e',
  accentGreen: '#7f8f73',
  accentGreenHover: '#93a386',
  accentSoft: '#4c5a4a',
  accentMint: '#263a29',
  accentMintText: '#b5d0b0',
  borderLight: '#2c332d',
};
export type ThemeColor = keyof LandingTheme;

// Пропсы любой секции лендинга
export interface SectionProps {
  theme: LandingTheme;
}
