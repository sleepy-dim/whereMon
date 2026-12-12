// Reexport the native module. On web, it will be resolved to WhereMoneyNotificationModule.web.ts
// and on native platforms to WhereMoneyNotificationModule.ts
export { default } from './src/WhereMoneyNotificationModule';
export { default as WhereMoneyNotificationView } from './src/WhereMoneyNotificationView';
export * from  './src/WhereMoneyNotification.types';
