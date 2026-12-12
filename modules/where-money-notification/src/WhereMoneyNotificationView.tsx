import { requireNativeView } from 'expo';
import * as React from 'react';

import { WhereMoneyNotificationViewProps } from './WhereMoneyNotification.types';

const NativeView: React.ComponentType<WhereMoneyNotificationViewProps> =
  requireNativeView('WhereMoneyNotification');

export default function WhereMoneyNotificationView(props: WhereMoneyNotificationViewProps) {
  return <NativeView {...props} />;
}
