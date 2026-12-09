import type { Message } from 'firebase-admin/messaging';

import type { NotificationData } from './tap-target.js';

/**
 * Who receives a push, as the Kitch app subscribes devices (docs/PLAN.md,
 * Kitch-App lib/services/app_init_service.dart).
 */
export const KITCH_AUDIENCES = {
  /**
   * Every production user (kitch-app-30fd7): prod builds subscribe to their
   * platform's topic. TestFlight builds of the prod flavor are included.
   */
  production: { condition: "'all_ios_users' in topics || 'all_android_users' in topics" },
  /**
   * Staging-flavor builds (com.app.kitch.staging). They register with
   * kitch-staging-f359e, so only that project's key reaches them; sent with
   * the prod key, this topic has no devices.
   */
  staging: { topic: 'kitch-staging' },
  /** Debug builds of either flavor, in that flavor's own project. */
  testing: { topic: 'kitch-testing' },
} as const;

export type FcmTarget = { topic: string } | { condition: string } | { token: string };

/** What people see. Validated by the route that accepts it. */
export type PushContent = {
  title: string;
  body: string;
  /** https only; shown on Android (the iOS app has no service extension). */
  imageUrl?: string;
};

/**
 * The one place that turns a notification into an FCM message. Android uses
 * the channel and icon the Kitch app registers
 * (Kitch-App lib/notifications/notifications_services.dart).
 */
export function buildFcmMessage({
  target,
  content,
  data,
  campaignId,
}: {
  target: FcmTarget;
  content: PushContent;
  data: NotificationData;
  campaignId?: string;
}): Message {
  const image = content.imageUrl ? { imageUrl: content.imageUrl } : {};
  return {
    ...target,
    notification: { title: content.title, body: content.body, ...image },
    data: { ...data, ...(campaignId ? { campaignId } : {}) },
    android: {
      priority: 'high',
      notification: {
        channelId: 'high_importance_channel',
        icon: 'ic_stat_ic_notification',
        ...image,
      },
    },
    apns: { payload: { aps: { sound: 'default' } } },
  };
}
