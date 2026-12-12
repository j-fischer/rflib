import { Locator, Page } from '@playwright/test';
import { LightningCombobox } from './base';
import { BigObjectRecordListComponent } from './big-object-record-list.component';
import { BigObjectRecordViewerComponent } from './big-object-record-viewer.component';

/**
 * Wraps `c-rflib-access-log-explorer` of the RFLIB-GOV extension. The controls carry their own class names in
 * rflibAccessLogExplorer.html, which are used as hooks; the list and the viewer are the RFLIB Big Object
 * components the explorer reuses.
 */
export class AccessLogExplorerComponent {
    readonly recordList: BigObjectRecordListComponent;
    readonly viewer: BigObjectRecordViewerComponent;
    readonly userOptions: LightningCombobox;

    constructor(readonly root: Locator) {
        this.recordList = BigObjectRecordListComponent.within(root);
        this.viewer = BigObjectRecordViewerComponent.within(root);
        this.userOptions = new LightningCombobox(root.locator('lightning-combobox.user-options'));
    }

    static on(page: Page): AccessLogExplorerComponent {
        return new AccessLogExplorerComponent(page.locator('c-rflib-access-log-explorer').first());
    }

    // "<n> access events loaded" or "Showing <n> of <m> access events".
    get summary(): Locator {
        return this.root.locator('.summary');
    }

    get loadingOverlay(): Locator {
        return this.root.locator('.loading-overlay');
    }

    timeRangeButton(label: string): Locator {
        return this.root.locator('.time-ranges').getByRole('button', { name: label, exact: true });
    }

    get recordIdSearch(): Locator {
        return this.root.locator('lightning-input.record-id-search input');
    }

    get clearFiltersButton(): Locator {
        return this.root.locator('lightning-button.clear-filters button');
    }

    async loadTimeRange(label: string): Promise<void> {
        await this.timeRangeButton(label).click();
        await this.summary.getByText(/access events loaded/).waitFor({ timeout: 120_000 });
    }

    async searchRecordId(recordId: string): Promise<void> {
        await this.recordIdSearch.fill(recordId);
    }
}
