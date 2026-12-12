import * as React from 'react';

import { WhereMoneyNotificationViewProps } from './WhereMoneyNotification.types';

export default function WhereMoneyNotificationView(props: WhereMoneyNotificationViewProps) {
  return (
    <div>
      <iframe
        style={{ flex: 1 }}
        src={props.url}
        onLoad={() => props.onLoad({ nativeEvent: { url: props.url } })}
      />
    </div>
  );
}
