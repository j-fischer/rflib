import { Page } from '@playwright/test';
import { AccessLogExplorerComponent } from '../components';
import { orgInfo } from '../helpers/sf';

/**
 * The Access Log Explorer tab of the RFLIB-GOV extension. The tab is not part of the RFLIB Ops Center app, so
 * it is opened by its URL; the rflib_View_Access_Logs permission set makes it visible.
 */
export class AccessLogExplorerPage {
    readonly explorer: AccessLogExplorerComponent;

    constructor(readonly page: Page) {
        this.explorer = AccessLogExplorerComponent.on(page);
    }

    async goto(): Promise<void> {
        await this.page.goto(`${orgInfo().instanceUrl}/lightning/n/rflib_Access_Log_Explorer`, {
            waitUntil: 'domcontentloaded'
        });
        await this.explorer.summary.waitFor({ state: 'visible', timeout: 90_000 });
    }
}
