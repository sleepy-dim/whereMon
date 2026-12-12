import { MoreHorizontal } from 'lucide-react-native';
import React from 'react';
import { ICONS } from '../constants';

export const Icon = ({ name, size = 20, color = 'white' }: { name: string, size?: number, color?: string }) => {
  const LucideIcon = ICONS[name] || MoreHorizontal;
  return <LucideIcon size={size} color={color} />;
};
