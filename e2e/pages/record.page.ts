import { Locator, Page } from '@playwright/test';
import { AccessLogContainerComponent } from '../components';
import { orgInfo } from '../helpers/sf';

// A Lightning record page, opened by URL. Used for record pages that host RFLIB components,
// such as the access log container of the RFLIB-GOV extension.
export class RecordPage {
    constructor(readonly page: Page) {}

    async goto(objectApiName: string, recordId: string): Promise<void> {
        await this.page.goto(`${orgInfo().instanceUrl}/lightning/r/${objectApiName}/${recordId}/view`, {
            waitUntil: 'domcontentloaded'
        });
        await this.recordHome.waitFor({ state: 'visible', timeout: 90_000 });
    }

    async reload(): Promise<void> {
        await this.page.reload({ waitUntil: 'domcontentloaded' });
        await this.recordHome.waitFor({ state: 'visible', timeout: 90_000 });
    }

    get recordHome(): Locator {
        return this.page.locator('one-record-home-flexipage2, records-lwc-highlights-panel').first();
    }

    get accessLogContainer(): AccessLogContainerComponent {
        return AccessLogContainerComponent.on(this.page);
    }
}
