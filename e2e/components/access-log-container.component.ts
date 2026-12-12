import { Locator, Page } from '@playwright/test';

/** Wraps `c-rflib-access-log-container`, which logs record page views and renders nothing visible. */
export class AccessLogContainerComponent {
    constructor(readonly root: Locator) {}

    static on(page: Page): AccessLogContainerComponent {
        return new AccessLogContainerComponent(page.locator('c-rflib-access-log-container'));
    }

    static within(scope: Locator): AccessLogContainerComponent {
        return new AccessLogContainerComponent(scope.locator('c-rflib-access-log-container'));
    }

    // The component has an empty template, so "attached" is the only state to wait for.
    async waitUntilMounted(timeout = 60_000): Promise<void> {
        await this.root.first().waitFor({ state: 'attached', timeout });
    }
}
