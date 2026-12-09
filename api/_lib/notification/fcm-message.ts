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
 * Messages sent through the API never appear in the Firebase console's
 * Campaigns list; with an analytics label they are counted in its Messaging →
 * Reports tab, filtered by that label. FCM reports at most 100 unique labels a
 * day, so every test send shares one.
 */
export const TEST_ANALYTICS_LABEL = 'kitch-notify-test';

/** A campaign's label: `kitch-notify-` and the first 8 characters of its id. */
export function campaignAnalyticsLabel(campaignId: string): string {
  return `kitch-notify-${campaignId.replace(/[^a-zA-Z0-9-_.~%]/g, '').slice(0, 8)}`;
}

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
  analyticsLabel,
}: {
  target: FcmTarget;
  content: PushContent;
  data: NotificationData;
  campaignId?: string;
  analyticsLabel?: string;
}): Message {
  const image = content.imageUrl ? { imageUrl: content.imageUrl } : {};
  return {
    ...target,
    notification: { title: content.title, body: content.body, ...image },
    data: { ...data, ...(campaignId ? { campaignId } : {}) },
    ...(analyticsLabel ? { fcmOptions: { analyticsLabel } } : {}),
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
