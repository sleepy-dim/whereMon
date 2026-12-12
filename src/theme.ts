import { createContext, useContext } from 'react';

export const Colors = {
    dark: {
        background: '#121212',
        card: '#1e1e1e', // Settings modal, cards
        text: '#ffffff',
        textSecondary: '#a0a0a0',
        border: '#333333',
        primary: '#ffd700', // Yellow accent
        success: '#4ecdc4',
        danger: '#ff6b6b',
        chartBg: '#121212',
    },
    light: {
        background: '#f2f2f7',
        card: '#ffffff',
        text: '#000000',
        textSecondary: '#666666',
        border: '#e5e5e5',
        primary: '#f5b041', // Darker yellow/orange for better contrast in light mode
        success: '#38b2ac', // Slightly darker for light mode visibility
        danger: '#e53e3e',
        chartBg: '#ffffff',
    }
};

export type ThemeType = 'dark' | 'light';

export const ThemeContext = createContext<ThemeType>('dark');
export const useTheme = () => useContext(ThemeContext);
