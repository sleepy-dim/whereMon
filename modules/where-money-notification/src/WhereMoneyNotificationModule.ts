import { NativeModule, requireNativeModule } from 'expo';

import { WhereMoneyNotificationModuleEvents } from './WhereMoneyNotification.types';

declare class WhereMoneyNotificationModule extends NativeModule<WhereMoneyNotificationModuleEvents> {
  showPersistentNotification(): void;
  clearPersistentNotification(): void;
}

// This call loads the native module object from the JSI.
export default requireNativeModule<WhereMoneyNotificationModule>('WhereMoneyNotification');
