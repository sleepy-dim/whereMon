import { registerWebModule, NativeModule } from 'expo';

import { ChangeEventPayload } from './WhereMoneyNotification.types';

type WhereMoneyNotificationModuleEvents = {
  onChange: (params: ChangeEventPayload) => void;
}

class WhereMoneyNotificationModule extends NativeModule<WhereMoneyNotificationModuleEvents> {
  PI = Math.PI;
  async setValueAsync(value: string): Promise<void> {
    this.emit('onChange', { value });
  }
  hello() {
    return 'Hello world! 👋';
  }
};

export default registerWebModule(WhereMoneyNotificationModule, 'WhereMoneyNotificationModule');
